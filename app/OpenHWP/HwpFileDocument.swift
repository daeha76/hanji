// NSDocument: 파일 열기·저장·버전 기록을 macOS 방식으로 처리하고, 편집은 웹 에디터에 맡긴다.
// 저장 순서: 에디터에서 바이트 받기 → 코어로 검증 → (첫 저장이면) .orig 백업 → 원자적 쓰기 → 에디터에 saved 통보
import AppKit
import HwpKit

enum DocType {
    static let hwp = "com.hancom.hwp"
    static let hwpx = "com.hancom.hwpx"

    static func studioFormat(_ type: String) -> String { type == hwp ? "hwp" : "hwpx" }
    static func kitFormat(_ type: String) -> HwpFormat { type == hwp ? .hwp : .hwpx }

    /// 확장자가 아니라 내용(매직 바이트)으로 형식을 판별
    static func sniff(_ data: Data) -> String? {
        if data.starts(with: [0xD0, 0xCF, 0x11, 0xE0, 0xA1, 0xB1, 0x1A, 0xE1]) { return hwp }
        if data.starts(with: [0x50, 0x4B, 0x03, 0x04]) { return hwpx }
        return nil
    }
}

enum SaveIssue: LocalizedError {
    case editorNotReady
    case nothingToWrite
    case verificationFailed(SaveFailure)
    case notHwp

    var errorDescription: String? {
        switch self {
        case .editorNotReady: return "편집기가 아직 준비되지 않았어요."
        case .nothingToWrite: return "저장할 내용을 받지 못했어요."
        case .verificationFailed: return "저장본 검증에 실패해서 저장하지 않았어요."
        case .notHwp: return "HWP/HWPX 문서가 아니에요."
        }
    }

    var recoverySuggestion: String? {
        guard case .verificationFailed(let reason) = self else { return nil }
        let detail: String = switch reason {
        case .reopen: "만든 파일을 다시 열 수 없었어요(손상 의심)."
        case .mismatch: "다시 연 내용이 편집 중 문서와 달랐어요."
        case .serialize: "파일을 만들지 못했어요."
        case .argument, .internalError: "내부 오류가 있었어요."
        }
        return "\(detail) 디스크의 파일은 바뀌지 않았어요. 다른 형식으로 저장해 보거나 편집 내용을 확인해 주세요."
    }
}

final class HwpFileDocument: NSDocument {
    /// 열 때 읽은 바이트 (에디터에 넘긴 뒤 비운다)
    private var dataToLoad: Data?
    /// super.save 가 data(ofType:)로 가져갈, 검증을 통과한 바이트
    private var verifiedBytes: Data?

    private var editor: EditorWindowController? { windowControllers.first as? EditorWindowController }

    override class var autosavesInPlace: Bool { true }

    // MARK: 닫기·끄기 멈춤 방지
    // 저장은 편집기(WebView)에서 내용을 받아 와야 해서 메인 스레드가 돌아야 끝난다.
    // 그런데 AppKit 의 닫기 판정은 진행 중인 저장을 메인 스레드를 세운 채 기다린다 → 서로 기다리며 멈췄다.
    // 그래서 저장이 도는 동안엔 닫기 판정을 미뤘다가, 저장이 끝나면 그때 한다.
    private var busyActivities = 0
    private var whenIdleQueue: [() -> Void] = []
    var isBusySaving: Bool { busyActivities > 0 }

    /// 진행 중인 저장·파일 작업이 모두 끝나면 부른다(없으면 바로)
    func whenIdle(_ action: @escaping () -> Void) {
        if busyActivities == 0 { action() } else { whenIdleQueue.append(action) }
    }

    private func activityEnded() {
        busyActivities -= 1
        guard busyActivities == 0 else { return }
        let queued = whenIdleQueue
        whenIdleQueue = []
        queued.forEach { $0() }
    }

    override func performActivity(withSynchronousWaiting waitSynchronously: Bool,
                                  using block: @escaping (@escaping () -> Void) -> Void) {
        busyActivities += 1
        super.performActivity(withSynchronousWaiting: waitSynchronously) { done in
            block { done(); DispatchQueue.main.async { self.activityEnded() } }
        }
    }

    override func performAsynchronousFileAccess(_ block: @escaping (@escaping () -> Void) -> Void) {
        busyActivities += 1
        super.performAsynchronousFileAccess { done in
            block { done(); DispatchQueue.main.async { self.activityEnded() } }
        }
    }

    override func canClose(withDelegate delegate: Any, shouldClose shouldCloseSelector: Selector?,
                           contextInfo: UnsafeMutableRawPointer?) {
        guard !isBusySaving else {
            #if DEBUG
            DiagLog.write("닫기 판정 미룸: 저장 진행 중")
            #endif
            whenIdleQueue.append { [weak self] in
                self?.canClose(withDelegate: delegate, shouldClose: shouldCloseSelector, contextInfo: contextInfo)
            }
            return
        }
        super.canClose(withDelegate: delegate, shouldClose: shouldCloseSelector, contextInfo: contextInfo)
    }

    override func makeWindowControllers() {
        let controller = EditorWindowController()
        addWindowController(controller)
        controller.bridge.onStateChange = { [weak self] state in self?.apply(state) }
        controller.bridge.onCommand = { [weak self] command in await self?.perform(command) ?? "failed" }
        controller.bridge.onFailed = { [weak self] in self?.presentLoadFailure(BridgeError.studio("편집기를 시작하지 못했어요.")) }
        Task { await loadIntoEditor() }
    }

    override func writableTypes(for saveOperation: NSDocument.SaveOperationType) -> [String] {
        [DocType.hwpx, DocType.hwp]
    }

    // MARK: 열기

    override func read(from data: Data, ofType typeName: String) throws {
        guard let actual = DocType.sniff(data) else { throw SaveIssue.notHwp }
        if actual != typeName { fileType = actual } // 확장자와 내용이 다르면 내용 기준
        dataToLoad = data
        if !windowControllers.isEmpty { Task { await loadIntoEditor() } } // "저장된 상태로 복귀"
    }

    private func loadIntoEditor() async {
        guard let bridge = editor?.bridge else { return }
        await bridge.waitUntilReady()
        await editor?.syncTheme()
        guard let data = dataToLoad else { return } // 새 문서는 에디터 기본 빈 문서
        do {
            try await bridge.loadDocument(data, fileName: fileURL?.lastPathComponent ?? displayName)
            dataToLoad = nil
            updateChangeCount(.changeCleared)
            #if DEBUG
            if let name = SelfTest.pdfCheckName, let editor { await SelfTest.pdfCheck(editor, data: data, name: name) }
            #endif
            #if DEBUG
            if FreezeTest.enabled, let editor, let window = editor.window {
                FreezeTest.run(doc: self, webView: editor.webView, window: window)
            }
            #endif
        } catch {
            presentLoadFailure(error)
        }
    }

    func editorDidRestart() {
        // 에디터가 다시 뜨면 디스크 기준으로 다시 연다
        if let url = fileURL, let data = try? Data(contentsOf: url) { dataToLoad = data }
        Task { await loadIntoEditor() }
    }

    private func presentLoadFailure(_ error: Error) {
        let alert = NSAlert(error: error)
        alert.messageText = "문서를 열지 못했어요"
        if let window = windowForSheet { alert.beginSheetModal(for: window) } else { alert.runModal() }
    }

    // MARK: 상태 동기화

    private func apply(_ state: StudioState) {
        if state.dirty, !isDocumentEdited { updateChangeCount(.changeDone) }
        if !state.dirty, isDocumentEdited { updateChangeCount(.changeCleared) }
    }

    private func perform(_ command: String) async -> String {
        switch command {
        case "open": NSDocumentController.shared.openDocument(nil)
        case "save": save(nil)
        case "saveAs": saveAs(nil)
        case "print": printDocument(nil)
        case "exportPdf": exportPDF(nil)
        default: return "failed"
        }
        return "completed"
    }

    // MARK: PDF 내보내기·인쇄 (PDFOutput.swift)

    override func printDocument(_ sender: Any?) {
        guard let editor else { return }
        Task { await PDFOutput.print(bridge: editor.bridge, window: windowForSheet, owner: self) }
    }

    @objc func exportPDF(_ sender: Any?) {
        guard let editor else { return }
        Task { await PDFOutput.exportPDF(bridge: editor.bridge, window: windowForSheet, owner: self) }
    }

    // MARK: 저장

    override func save(to url: URL, ofType typeName: String, for saveOperation: NSDocument.SaveOperationType,
                       completionHandler: @escaping (Error?) -> Void) {
        guard let bridge = editor?.bridge, bridge.isReady else {
            completionHandler(SaveIssue.editorNotReady)
            return
        }
        #if DEBUG
        DiagLog.write("save.시작 op=\(saveOperation.rawValue) 위치=\(url.path) 원본=\(fileURL?.path ?? "-")")
        let diagDone: (Error?) -> Void = { error in DiagLog.write("save.끝 error=\(String(describing: error))") ; completionHandler(error) }
        let completionHandler = diagDone
        #endif
        Task { @MainActor in
            do {
                let exported = try await bridge.exportDocument(format: DocType.studioFormat(typeName))
                #if DEBUG
                DiagLog.write("save.내보내기 받음")
                #endif
                do {
                    try await Self.verify(exported.data, typeName: typeName)
                    if let original = fileURL, original == url { try OrigBackup.ensure(for: original) }
                } catch {
                    await bridge.release()
                    throw error
                }
                #if DEBUG
                DiagLog.write("save.검사 통과")
                #endif
                verifiedBytes = exported.data
                writeVerified(to: url, ofType: typeName, for: saveOperation) { error in
                    self.verifiedBytes = nil
                    #if DEBUG
                    DiagLog.write("save.디스크 쓰기 끝 error=\(String(describing: error))")
                    #endif
                    Task { @MainActor in
                        if error == nil, saveOperation != .autosaveElsewhereOperation {
                            do {
                                try await bridge.markSaved(fileName: url.lastPathComponent, exported)
                            } catch {
                                #if DEBUG
                                DiagLog.write("save.확인거절 \(error)")
                                #endif
                                // 저장 중 문서가 바뀌면 확인이 거절된다. 잠금을 풀지 않으면 편집기가 멈춘다
                                await bridge.release()
                            }
                        } else {
                            await bridge.release()
                        }
                        completionHandler(error)
                    }
                }
            } catch {
                completionHandler(error)
            }
        }
    }

    /// 검사를 마친 바이트를 디스크에 쓴다 (임시 파일 → 원자적 교체).
    /// super.save(to:…)를 비동기로 다시 부르면 바깥 저장이 잡고 있는 파일 접근을 기다리느라
    /// 자동 저장이 영영 끝나지 않았다 → 편집기 잠금이 남고(키 안 먹음) 닫기가 앱 전체를 멈췄다.
    /// writeSafely 를 바로 부르면 앱 샌드박스에서 "이름.sb-…" 임시 파일이 원본 옆에 남아서,
    /// 교체용 임시 폴더(itemReplacementDirectory)에 쓴 뒤 replaceItemAt 으로 바꾼다.
    private func writeVerified(to url: URL, ofType typeName: String, for op: NSDocument.SaveOperationType,
                               completion: @escaping (Error?) -> Void) {
        let fm = FileManager.default
        do {
            let bytes = try data(ofType: typeName)
            if fm.fileExists(atPath: url.path) {
                let dir = try fm.url(for: .itemReplacementDirectory, in: .userDomainMask, appropriateFor: url, create: true)
                defer { try? fm.removeItem(at: dir) }
                let temp = dir.appendingPathComponent(url.lastPathComponent)
                try bytes.write(to: temp)
                _ = try fm.replaceItemAt(url, withItemAt: temp)
            } else {
                try bytes.write(to: url) // 새 파일: 덮어쓸 원본이 없다
            }
            completion(nil)
        } catch {
            #if DEBUG
            DiagLog.write("save.쓰기 실패 \(error)")
            #endif
            completion(error)
        }
    }

    override func data(ofType typeName: String) throws -> Data {
        guard let bytes = verifiedBytes else { throw SaveIssue.nothingToWrite }
        return bytes
    }

    /// 코어 검증은 큰 문서에서 수 초 걸릴 수 있어 메인 스레드 밖에서 돌린다
    private static func verify(_ data: Data, typeName: String) async throws {
        let format = DocType.kitFormat(typeName)
        do {
            try await Task.detached(priority: .userInitiated) { try HwpCheck.verify(data, as: format) }.value
        } catch HwpError.saveFailed(let reason) {
            throw SaveIssue.verificationFailed(reason)
        }
    }
}
