// PDF 내보내기·인쇄: 에디터에서 쪽을 받아(print.pages) → PDF로 묶고(PagePDFRenderer) → 저장하거나 인쇄 창을 연다.
//
// 저장 대화상자 설정, %PDF 확인 뒤 원자적 쓰기, 인쇄 용지 방향 판단, PDFKit 인쇄 작업 설정은
// 알한글(alhangeul-macos, MIT, Copyright (c) 2025-2026 Taegyu Lee)의 DocumentPDFExportPanel,
// RhwpStudioPDFExportController, RhwpStudioPrintController, RhwpStudioPrintOrientationPolicy에서
// 가져와 OpenHWP에 맞게 고쳤다. 출처와 라이선스 전문: NOTICE.md
//  - 인쇄 창은 앱 전체를 멈추는 모달 대신 문서 창의 시트로 연다(메인 스레드를 막으면 저장이 멈춘다).
//  - 샌드박스: 저장 위치는 사용자가 저장 대화상자에서 고른 곳만, 인쇄는 com.apple.security.print 권한.
import AppKit
import PDFKit
import UniformTypeIdentifiers

@MainActor
enum PDFOutput {
    /// 문서 하나에 PDF·인쇄 작업은 한 번에 하나만
    private static var busyDocuments = Set<ObjectIdentifier>()

    static func exportPDF(bridge: StudioBridge, window: NSWindow?, owner: AnyObject) async {
        await run(owner: owner, window: window) {
            var input = try await fetchPages(bridge)
            guard let choice = await chooseDestination(suggestedName: input.fileName, memoCount: input.memoCount,
                                                       window: window) else { return }
            if choice.includeMemos { input = try await fetchPages(bridge, includeMemos: true) }
            let pdf = try await PagePDFRenderer().render(input)
            try write(pdf, to: choice.url)
        }
    }

    static func print(bridge: StudioBridge, window: NSWindow?, owner: AnyObject) async {
        await run(owner: owner, window: window) {
            var input = try await fetchPages(bridge)
            if input.memoCount > 0 {
                switch await askPrintMemos(count: input.memoCount, window: window) {
                case .cancel: return
                case .bodyOnly: break
                case .withMemos: input = try await fetchPages(bridge, includeMemos: true)
                }
            }
            let pdf = try await PagePDFRenderer().render(input)
            guard let operation = printOperation(for: pdf, title: baseName(input.fileName)) else {
                throw OutputError.printUnavailable
            }
            if let window { operation.runModal(for: window, delegate: nil, didRun: nil, contextInfo: nil) }
            else { operation.run() }
        }
    }

    // MARK: 공통

    private static func run(owner: AnyObject, window: NSWindow?, _ job: () async throws -> Void) async {
        let key = ObjectIdentifier(owner)
        guard !busyDocuments.contains(key) else { return } // 메뉴·에디터 단축키가 겹쳐 두 번 와도 한 번만
        busyDocuments.insert(key)
        defer { busyDocuments.remove(key) }
        do { try await job() } catch { present(error, window: window) }
    }

    /// includeMemos면 메모를 쪽 옆에 붙이고 끝에 메모 목록을 더한 쪽을 받는다(에디터의 브라우저 인쇄 "메모 인쇄"와 같다).
    private static func fetchPages(_ bridge: StudioBridge, includeMemos: Bool = false) async throws -> PrintPages {
        let params: [String: Any] = includeMemos ? ["memos": ["include": true, "list": true]] : [:]
        return try PrintPages(try await bridge.request("print.pages", params))
    }

    enum MemoChoice { case withMemos, bodyOnly, cancel }

    /// 메모가 있는 문서를 인쇄할 때 메모도 함께 인쇄할지 묻는다(기본: 함께).
    private static func askPrintMemos(count: Int, window: NSWindow?) async -> MemoChoice {
        let alert = NSAlert()
        alert.messageText = "메모도 함께 인쇄할까요?"
        alert.informativeText = "이 문서에 메모가 \(count)개 있어요. 함께 인쇄하면 쪽 옆에 메모를 붙이고, 끝에 메모 목록을 더해요."
        alert.addButton(withTitle: "메모와 함께 인쇄")
        alert.addButton(withTitle: "본문만 인쇄")
        alert.addButton(withTitle: "취소")
        let response: NSApplication.ModalResponse
        if let window {
            response = await withCheckedContinuation { continuation in
                alert.beginSheetModal(for: window) { continuation.resume(returning: $0) }
            }
        } else {
            response = alert.runModal()
        }
        switch response {
        case .alertFirstButtonReturn: return .withMemos
        case .alertSecondButtonReturn: return .bodyOnly
        default: return .cancel
        }
    }

    private static func present(_ error: Error, window: NSWindow?) {
        let alert = NSAlert()
        alert.messageText = "PDF를 만들지 못했어요"
        alert.informativeText = error.localizedDescription
        alert.alertStyle = .warning
        if let window { alert.beginSheetModal(for: window) } else { alert.runModal() }
    }

    // MARK: 내보내기

    static func baseName(_ fileName: String) -> String {
        let trimmed = fileName.trimmingCharacters(in: .whitespacesAndNewlines)
        let base = URL(fileURLWithPath: trimmed.isEmpty ? "문서" : trimmed).deletingPathExtension().lastPathComponent
        return base.isEmpty ? "문서" : base
    }

    /// 저장 위치를 고른다. 메모가 있으면 대화상자 아래에 "메모 함께 넣기"(기본 켬)를 단다.
    private static func chooseDestination(suggestedName: String, memoCount: Int,
                                          window: NSWindow?) async -> (url: URL, includeMemos: Bool)? {
        let panel = NSSavePanel()
        panel.canCreateDirectories = true
        panel.title = "PDF로 내보내기"
        panel.message = "PDF를 저장할 위치를 고르세요."
        panel.nameFieldStringValue = baseName(suggestedName) + ".pdf"
        panel.allowedContentTypes = [.pdf]
        var memoBox: NSButton?
        if memoCount > 0 {
            let box = NSButton(checkboxWithTitle: "메모 \(memoCount)개 함께 넣기 (쪽 옆과 끝 목록)", target: nil, action: nil)
            box.state = .on
            box.sizeToFit()
            let accessory = NSView(frame: NSRect(x: 0, y: 0, width: box.frame.width + 40, height: box.frame.height + 16))
            box.setFrameOrigin(NSPoint(x: 20, y: 8))
            accessory.addSubview(box)
            panel.accessoryView = accessory
            memoBox = box
        }
        let response: NSApplication.ModalResponse
        if let window {
            response = await withCheckedContinuation { continuation in
                panel.beginSheetModal(for: window) { continuation.resume(returning: $0) }
            }
        } else {
            response = panel.runModal()
        }
        guard response == .OK, let url = panel.url else { return nil }
        return (url, memoBox?.state == .on)
    }

    static func write(_ pdf: PDFDocument, to url: URL) throws {
        guard let data = pdf.dataRepresentation(), data.starts(with: Data("%PDF".utf8)) else {
            throw OutputError.encodingFailed
        }
        try data.write(to: url, options: .atomic)
    }

    // MARK: 인쇄

    static func printOperation(for pdf: PDFDocument, title: String) -> NSPrintOperation? {
        let info = NSPrintInfo.shared.copy() as? NSPrintInfo ?? NSPrintInfo()
        info.jobDisposition = .spool
        info.horizontalPagination = .fit
        info.verticalPagination = .fit
        if let orientation = orientation(for: pdf) { info.orientation = orientation }
        guard let operation = pdf.printOperation(for: info, scalingMode: .pageScaleDownToFit, autoRotate: true) else {
            return nil
        }
        operation.jobTitle = title
        operation.showsPrintPanel = true
        operation.showsProgressPanel = true
        return operation
    }

    /// 모든 쪽이 같은 방향이면 그 방향, 섞여 있으면 nil(자동 회전에 맡김)
    static func orientation(for pdf: PDFDocument) -> NSPrintInfo.PaperOrientation? {
        var resolved: NSPrintInfo.PaperOrientation?
        for index in 0..<pdf.pageCount {
            guard let bounds = pdf.page(at: index)?.bounds(for: .mediaBox),
                  bounds.width.isFinite, bounds.height.isFinite, bounds.width > 0, bounds.height > 0,
                  bounds.width != bounds.height else { continue }
            let page: NSPrintInfo.PaperOrientation = bounds.width > bounds.height ? .landscape : .portrait
            if let resolved, resolved != page { return nil }
            resolved = page
        }
        return resolved
    }

    enum OutputError: LocalizedError {
        case encodingFailed, printUnavailable
        var errorDescription: String? {
            switch self {
            case .encodingFailed: return "PDF 데이터를 만들지 못했어요."
            case .printUnavailable: return "인쇄 작업을 만들지 못했어요."
            }
        }
    }
}
