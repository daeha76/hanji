// 화면 조작 없이 실제 앱 경로(에디터 로딩 → 문서 불러오기 → 저장 바이트 받기 → 코어 검증 → 쓰기)를
// 끝까지 돌려 보는 자동 점검 모드.
//   OpenHWP --selftest <입력.hwp|hwpx> <출력 경로>
// 결과는 표준 출력에 한 줄씩 남기고, 성공 0 / 실패 1로 종료한다.
import AppKit
import HwpKit

@MainActor
enum SelfTest {
    static var arguments: (input: URL, output: URL)? {
        let args = CommandLine.arguments
        guard let i = args.firstIndex(of: "--selftest"), args.count > i + 2 else { return nil }
        return (URL(fileURLWithPath: args[i + 1]), URL(fileURLWithPath: args[i + 2]))
    }

    private static var controller: EditorWindowController?

    static func run(input: URL, output: URL) {
        Task { @MainActor in
            let start = Date()
            func log(_ message: String) {
                print(String(format: "[selftest %.2fs] ", Date().timeIntervalSince(start)) + message)
                fflush(stdout)
            }
            do {
                let data = try Data(contentsOf: input)
                guard let type = DocType.sniff(data) else { throw SaveIssue.notHwp }
                let controller = EditorWindowController()
                Self.controller = controller
                controller.window?.isRestorable = false // 점검 창이 다음 실행 때 되살아나지 않게
                controller.window?.orderFront(nil)
                try await withTimeout(30) { await controller.bridge.waitUntilReady() }
                log("에디터 준비 완료")
                guard NetworkBlock.isActive else { throw BlockInactive() }
                log("네트워크 차단 규칙 적용됨")
                try await controller.bridge.loadDocument(data, fileName: input.lastPathComponent)
                log("문서 불러오기 완료 (\(data.count) bytes)")
                if ProcessInfo.processInfo.environment["OPENHWP_SELFTEST_SECOND"] != nil {
                    try await secondWindow(data, fileName: input.lastPathComponent, log: log)
                }
                if CommandLine.arguments.contains("--keytest") {
                    try await keyTest(controller, log: log)
                }
                let exported = try await controller.bridge.exportDocument(format: DocType.studioFormat(type))
                log("저장 바이트 수신 (\(exported.data.count) bytes)")
                try HwpCheck.verify(exported.data, as: DocType.kitFormat(type))
                log("코어 검증 통과")
                try exported.data.write(to: output, options: .atomic)
                try await controller.bridge.markSaved(fileName: output.lastPathComponent, exported)
                let original = try HwpDocument(data: data).pageCount
                let saved = try HwpDocument(data: exported.data).pageCount
                log("쪽수 원본 \(original) / 저장본 \(saved)")
                log(original == saved ? "PASS" : "FAIL 쪽수 불일치")
                exit(original == saved ? 0 : 1)
            } catch {
                log("FAIL \(error.localizedDescription)")
                exit(1)
            }
        }
    }

    /// 같은 프로세스에서 두 번째 창을 열어 준비·불러오기 시간을 잰다(창을 더 열 때의 속도 확인용).
    private static func secondWindow(_ data: Data, fileName: String, log: (String) -> Void) async throws {
        let t = Date()
        let second = EditorWindowController()
        second.window?.isRestorable = false
        second.window?.orderFront(nil)
        try await withTimeout(30) { await second.bridge.waitUntilReady() }
        log(String(format: "두 번째 창 준비 완료 (+%.2fs)", Date().timeIntervalSince(t)))
        try await second.bridge.loadDocument(data, fileName: fileName)
        log(String(format: "두 번째 창 불러오기 완료 (+%.2fs)", Date().timeIntervalSince(t)))
        second.close()
    }

    /// PDF 점검: 실제 문서 열기(샌드박스가 허락한 파일)로 연 뒤 PDF 내보내기 경로(print.pages → PagePDFRenderer → 쓰기)를
    /// 끝까지 돌린다. 저장 대화상자는 건너뛰고 앱 임시 폴더(샌드박스 안)에 쓴다. 인쇄 작업도 만들어 보되 인쇄 창은 띄우지 않는다.
    ///   open -g -j -n --stdout <로그> --env OPENHWP_PDFTEST=<이름.pdf> -a <개발용 OpenHWP.app> <문서 복사본>
    static var pdfCheckName: String? { ProcessInfo.processInfo.environment["OPENHWP_PDFTEST"] }

    static func pdfCheck(_ controller: EditorWindowController, data: Data, name: String) async {
        let start = Date()
        func log(_ message: String) {
            print(String(format: "[pdfcheck %.2fs] ", Date().timeIntervalSince(start)) + message)
            fflush(stdout)
        }
        do {
            try await pdfTest(controller, data: data, name: name, log: log)
            log("PASS")
            exit(0)
        } catch {
            log("FAIL \(error.localizedDescription)")
            exit(1)
        }
    }

    private static func pdfTest(_ controller: EditorWindowController, data: Data, name: String,
                                log: (String) -> Void) async throws {
        let t = Date()
        // OPENHWP_PDFTEST_MEMOS=1 이면 메모를 함께 인쇄하는 경로(쪽 옆 메모·끝 목록)로 만든다
        let withMemos = ProcessInfo.processInfo.environment["OPENHWP_PDFTEST_MEMOS"] == "1"
        let params: [String: Any] = withMemos ? ["memos": ["include": true, "list": true]] : [:]
        let input = try PrintPages(try await controller.bridge.request("print.pages", params))
        log("PDF: 메모 \(input.memoCount)개, 메모 함께 인쇄 \(withMemos ? "켬" : "끔")")
        log(String(format: "PDF: 쪽 %d개·글꼴 %d개 받음 (+%.2fs)", input.pages.count, input.fontFaces.count, Date().timeIntervalSince(t)))
        let pdf = try await PagePDFRenderer().render(input)
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(name)
        try PDFOutput.write(pdf, to: url)
        let expected = try HwpDocument(data: data).pageCount
        let first = pdf.page(at: 0)?.bounds(for: .mediaBox) ?? .zero
        log(String(format: "PDF: %d쪽 (문서 %d쪽), 첫 쪽 %.1f×%.1fpt, 글자 %d자 (+%.2fs) → %@",
                   pdf.pageCount, expected, first.width, first.height, pdf.string?.count ?? 0,
                   Date().timeIntervalSince(t), url.path))
        guard PDFOutput.printOperation(for: pdf, title: "점검") != nil else { throw PDFOutput.OutputError.printUnavailable }
        log("PDF: 인쇄 작업 생성 확인")
        // 샌드박스 밖에서 결과를 열어 볼 수 있게 PDF를 로그로도 내보낸다(점검용, 작은 파일만)
        if let bytes = try? Data(contentsOf: url), bytes.count < 8_000_000 {
            print("[pdfcheck-data] " + bytes.base64EncodedString()); fflush(stdout)
        }
        // 메모를 함께 넣으면 끝에 메모 목록 쪽이 붙으므로 문서 쪽 수보다 많을 수 있다
        guard withMemos ? pdf.pageCount >= expected : pdf.pageCount == expected else {
            throw PagePDFError.pageCountMismatch(expected, pdf.pageCount)
        }
    }

    /// 실제 AppKit 경로(NSApp.sendEvent)로 ⌃N → T 를 보내 표 만들기 창이 뜨는지 본다.
    private static func keyTest(_ controller: EditorWindowController, log: (String) -> Void) async throws {
        guard let web = controller.bridge.webView, let window = web.window else { log("키 점검: 웹뷰 없음"); return }
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
        window.makeFirstResponder(web)
        try await Task.sleep(for: .milliseconds(800))
        _ = try await web.evaluateJavaScript("""
            window.__keylog = [];
            const rec = (phase) => (e) => window.__keylog.push([phase, e.key, e.code, e.ctrlKey, e.metaKey, e.isComposing, e.defaultPrevented, (e.target && e.target.tagName)].join('|'));
            document.addEventListener('keydown', rec('cap'), true);
            window.addEventListener('keydown', rec('bub'), false);
            window.__added = [];
            new MutationObserver(ms => ms.forEach(m => m.addedNodes.forEach(n => n.className && window.__added.push(String(n.className).slice(0,40)))))
              .observe(document.body, { childList: true, subtree: true });
            window.addEventListener('error', e => window.__keylog.push('ERR|' + e.message));
            window.addEventListener('unhandledrejection', e => window.__keylog.push('REJ|' + (e.reason && e.reason.message)));
            'ok'
            """)
        func send(_ chars: String, _ plain: String, _ code: UInt16, _ flags: NSEvent.ModifierFlags) {
            for type in [NSEvent.EventType.keyDown, .keyUp] {
                if let ev = NSEvent.keyEvent(with: type, location: .zero, modifierFlags: flags,
                                             timestamp: ProcessInfo.processInfo.systemUptime,
                                             windowNumber: window.windowNumber, context: nil,
                                             characters: chars, charactersIgnoringModifiers: plain,
                                             isARepeat: false, keyCode: code) {
                    NSApp.sendEvent(ev)
                }
            }
        }
        // 키 순서: 환경 변수 OPENHWP_KEYTEST (기본 ctrl-n,t). 항목: ctrl-<글자> / alt-<글자> / <글자>
        let plan = ProcessInfo.processInfo.environment["OPENHWP_KEYTEST"] ?? "ctrl-n,t"
        let codes: [Character: UInt16] = ["a": 0, "s": 1, "d": 2, "f": 3, "h": 4, "g": 5, "z": 6, "x": 7, "c": 8, "v": 9,
            "b": 11, "q": 12, "w": 13, "e": 14, "r": 15, "y": 16, "t": 17, "o": 31, "u": 32, "i": 34, "p": 35,
            "l": 37, "j": 38, "k": 40, "n": 45, "m": 46]
        for item in plan.split(separator: ",") {
            let parts = item.split(separator: "-")
            let letter = Character(String(parts.last!))
            let mods: NSEvent.ModifierFlags = item.hasPrefix("ctrl-") ? [.control] : item.hasPrefix("alt-") ? [.option] : []
            let chars = mods.contains(.control)
                ? String(UnicodeScalar(UInt8(letter.asciiValue! - 96)))
                : String(letter)
            send(chars, String(letter), codes[letter] ?? 0, mods)
            try await Task.sleep(for: .milliseconds(300))
        }
        try await Task.sleep(for: .milliseconds(1500))
        let result = try await web.evaluateJavaScript("""
            JSON.stringify({ toasts: Array.from(document.querySelectorAll("div")).filter(e => /다음 키 —/.test(e.textContent || "") && e.children.length < 4).map(e => e.textContent.slice(0, 50)).slice(0, 1), popups: Array.from(document.body.children).filter(e => e.style && e.style.zIndex === "9999").map(e => (e.innerText||"").slice(0,30)), host: typeof window.rhwpDesktopHost, added: window.__added, log: window.__keylog,
              active: document.activeElement && document.activeElement.tagName,
              overlay: Array.from(document.querySelectorAll('.modal-overlay, .dialog-overlay, [role=dialog]'))
                .map(e => (e.innerText || '').slice(0, 60)) })
            """)
        log("키 점검: \(result ?? "nil")")
    }

    private struct BlockInactive: LocalizedError {
        var errorDescription: String? { "네트워크 차단 규칙이 적용되지 않음" }
    }

    private struct TimedOut: LocalizedError {
        var errorDescription: String? { "시간 초과" }
    }

    private static func withTimeout(_ seconds: Double, _ work: @escaping @MainActor () async -> Void) async throws {
        try await withThrowingTaskGroup(of: Void.self) { group in
            group.addTask { await work() }
            group.addTask {
                try await Task.sleep(for: .seconds(seconds))
                throw TimedOut()
            }
            try await group.next()
            group.cancelAll()
        }
    }
}
