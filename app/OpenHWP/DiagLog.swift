// 개발용 빌드 전용 진단 기록. 멈춤 원인을 실제 앱에서 잡기 위해
// ~/Library/Logs/OpenHWP/diag.log 에 에디터 상태·콘솔 오류·저장 흐름을 남긴다.
// 배포용(Release) 빌드에는 들어가지 않는다.
#if DEBUG
import AppKit
import WebKit

enum DiagLog {
    private static let url: URL = {
        let dir = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Logs/OpenHWP")
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("diag.log")
    }()
    private static let queue = DispatchQueue(label: "openhwp.diag")
    private static let formatter: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return f
    }()

    /// 점검 모드에서는 표준 출력에도 낸다 (샌드박스 앱의 diag.log는 앱 컨테이너 안이라 점검 스크립트가 못 읽음)
    private static let echo = ProcessInfo.processInfo.environment["OPENHWP_FREEZETEST"] == "1"

    static func write(_ line: String) {
        let text = "\(formatter.string(from: Date())) \(line)\n"
        if echo, !line.hasPrefix("[freeze"), !line.hasPrefix("watchdog") { print("[diag] " + line); fflush(stdout) }
        queue.async {
            if let h = try? FileHandle(forWritingTo: url) {
                h.seekToEndOfFile(); h.write(Data(text.utf8)); try? h.close()
            } else {
                try? Data(text.utf8).write(to: url)
            }
        }
    }

    /// 콘솔 오류·경고와 창 포커스 변화를 앱으로 보내는 스크립트
    static let userScript = """
    (() => {
      const post = (kind, msg) => { try { window.webkit.messageHandlers.openhwpDiag.postMessage({ kind, msg: String(msg).slice(0, 2000) }); } catch {} };
      for (const level of ['error', 'warn']) {
        const orig = console[level].bind(console);
        console[level] = (...a) => { post(level, a.map(x => x && x.stack ? x.stack : (typeof x === 'object' ? JSON.stringify(x) : x)).join(' ')); orig(...a); };
      }
      window.addEventListener('error', e => post('onerror', (e.error && e.error.stack) || e.message));
      window.addEventListener('unhandledrejection', e => post('rejection', (e.reason && e.reason.stack) || e.reason));
      for (const t of ['focus', 'blur']) window.addEventListener(t, () => post('window', t));
      document.addEventListener('visibilitychange', () => post('visibility', document.visibilityState));
    })();
    """

    /// 에디터가 응답하는지, 잠겨 있는지 매초 본다
    static let probe = """
    JSON.stringify({ inert: document.body.inert, vis: document.visibilityState, focus: document.hasFocus(),
      ae: (document.activeElement && (document.activeElement.tagName + '#' + document.activeElement.id + '.' + document.activeElement.className)) || null,
      modal: Array.from(document.querySelectorAll('.modal-overlay')).map(o => (o.querySelector('.dialog-title')||{}).textContent || '?'),
      undo: window.__inputHandler && window.__inputHandler.history ? window.__inputHandler.history.undoStack.length : null })
    """
}

/// 웹 콘솔 메시지 받는 곳
final class DiagScriptHandler: NSObject, WKScriptMessageHandler {
    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        guard let body = message.body as? [String: Any] else { return }
        DiagLog.write("js.\(body["kind"] ?? "?"): \(body["msg"] ?? "")")
    }
}

/// 창마다 붙는 상태 감시. 응답이 2초 넘게 없으면 "응답 없음"을 남긴다
@MainActor
final class DiagWatch {
    private weak var webView: WKWebView?
    private var timer: Timer?
    private var last = ""
    private var waiting = false
    private var waitStart = Date()

    init(webView: WKWebView) {
        self.webView = webView
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.tick() }
        }
        for name in [NSWindow.didBecomeKeyNotification, NSWindow.didResignKeyNotification,
                     NSApplication.didBecomeActiveNotification, NSApplication.didResignActiveNotification] {
            NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { n in
                DiagLog.write("app.\(n.name.rawValue)")
            }
        }
    }

    private func tick() {
        guard let webView else { timer?.invalidate(); return }
        if waiting {
            let s = Date().timeIntervalSince(waitStart)
            if s > 2 { DiagLog.write(String(format: "web.응답없음 %.0fs", s)) }
            return
        }
        waiting = true; waitStart = Date()
        webView.evaluateJavaScript(DiagLog.probe) { [weak self] result, error in
            guard let self else { return }
            self.waiting = false
            let line = (result as? String) ?? "error: \(error?.localizedDescription ?? "?")"
            let first = webView.window?.firstResponder.map { String(describing: type(of: $0)) } ?? "nil"
            let full = "\(line) firstResponder=\(first) key=\(webView.window?.isKeyWindow ?? false)"
            if full != self.last { DiagLog.write("web.상태 \(full)"); self.last = full }
        }
    }
}
#endif

#if DEBUG
import AppKit

/// 개발용 멈춤 재현 점검: OPENHWP_FREEZETEST=1 로 문서 복사본을 열면
/// 글자 입력 → 앱 숨김(다른 화면으로 간 것처럼) + 자동 저장 → 저장 중 입력 → 돌아옴 → 입력 → 닫기까지 돈다.
/// 메인 스레드가 2초 넘게 막히면 기록한다. 결과는 표준 출력과 diag.log 에 남는다.
@MainActor
enum FreezeTest {
    static var enabled: Bool { ProcessInfo.processInfo.environment["OPENHWP_FREEZETEST"] == "1" }
    /// 점검 전용 저장소: 평소 앱의 복구본·설정과 섞이지 않게 한다
    static let dataStore = WKWebsiteDataStore(forIdentifier: UUID(uuidString: "5E1F0A2B-7C3D-4E8F-9A6B-0D1C2E3F4A5D")!)
    private static var started = false

    nonisolated static func startWatchdog() {
        let t = Thread {
            while true {
                let sent = Date()
                let sem = DispatchSemaphore(value: 0)
                DispatchQueue.main.async { sem.signal() }
                if sem.wait(timeout: .now() + 2) == .timedOut {
                    let line = "watchdog: 메인 스레드 2초 넘게 막힘"
                    print(line); fflush(stdout); DiagLog.write(line)
                    sem.wait()
                    let s = String(format: "watchdog: 풀림 (%.1fs)", Date().timeIntervalSince(sent))
                    print(s); fflush(stdout); DiagLog.write(s)
                }
                Thread.sleep(forTimeInterval: 0.3)
            }
        }
        t.start()
    }

    static func run(doc: HwpFileDocument, webView: WKWebView, window: NSWindow) {
        guard enabled, !started else { return }
        started = true
        startWatchdog()
        Task { @MainActor in
            let start = Date()
            func log(_ m: String) {
                let l = String(format: "[freeze %.2fs] ", Date().timeIntervalSince(start)) + m
                print(l); fflush(stdout); DiagLog.write(l)
            }
            func key(_ c: String) {
                for type in [NSEvent.EventType.keyDown, .keyUp] {
                    if let ev = NSEvent.keyEvent(with: type, location: .zero, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
                                                 windowNumber: window.windowNumber, context: nil, characters: c,
                                                 charactersIgnoringModifiers: c, isARepeat: false, keyCode: 0) { window.sendEvent(ev) }
                }
            }
            /// 특수 키(방향키·F5·Esc): 글자 대신 키 코드로 보낸다
            func special(_ code: UInt16, _ chars: String, _ mods: NSEvent.ModifierFlags = []) {
                for type in [NSEvent.EventType.keyDown, .keyUp] {
                    if let ev = NSEvent.keyEvent(with: type, location: .zero, modifierFlags: mods, timestamp: ProcessInfo.processInfo.systemUptime,
                                                 windowNumber: window.windowNumber, context: nil, characters: chars,
                                                 charactersIgnoringModifiers: chars, isARepeat: false, keyCode: code) { window.sendEvent(ev) }
                }
            }
            func web() async -> String {
                (try? await webView.evaluateJavaScript("JSON.stringify({inert: document.body.inert, ae: document.activeElement && document.activeElement.tagName})") as? String) ?? "응답 없음"
            }
            try? await Task.sleep(for: .seconds(3))
            _ = try? await webView.evaluateJavaScript("document.querySelectorAll('.modal-overlay .dialog-close').forEach(b => b.click()); 1")
            try? await Task.sleep(for: .milliseconds(500))
            let env = ProcessInfo.processInfo.environment
            // 끄기 점검: FT_MODE 가 있으면 그 경우만 해 보고 창이 닫히거나 앱이 끝나는지 본다
            if let mode = env["FT_MODE"] {
                if mode.contains("dirty") || mode.contains("race") { key("a"); try? await Task.sleep(for: .milliseconds(400)) }
                log("끄기 점검 \(mode) edited=\(doc.isDocumentEdited)")
                if mode.contains("race") { doc.autosave(withImplicitCancellability: false) { e in log("자동 저장 끝 error=\(String(describing: e))") } }
                let t0 = Date()
                if mode.hasPrefix("quit") {
                    NotificationCenter.default.addObserver(forName: NSApplication.willTerminateNotification, object: nil, queue: nil) { _ in
                        let l = String(format: "앱 종료 (%.2fs)", Date().timeIntervalSince(t0)); print(l); fflush(stdout); DiagLog.write("[freeze] " + l)
                    }
                    // 실제 ⌘Q 처럼 이벤트 처리 중에 부른다(이 Task 안에서 바로 부르면 메인 큐가 막혀 점검 자체가 멈춘다)
                    NSApp.perform(#selector(NSApplication.terminate(_:)), with: nil, afterDelay: 0)
                } else {
                    window.performClose(nil)
                    for _ in 0..<100 where window.isVisible || doc.windowControllers.isEmpty == false { try? await Task.sleep(for: .milliseconds(100)) }
                    log(String(format: "닫기 판정=%@ (%.2fs)", doc.windowControllers.isEmpty ? "닫음" : "안 닫힘", Date().timeIntervalSince(t0)))
                    exit(0)
                }
                return
            }
            let right = String(UnicodeScalar(UInt8(0x1D))) // NSRightArrowFunctionKey 대신 쓰는 자리 문자(키 코드가 본체)
            for round in 1...3 {
                key("a"); try? await Task.sleep(for: .milliseconds(300))
                // 표 수정 흉내: F5 셀 선택 → ⌥→ 두 번 → Esc (표 안이 아니면 그냥 지나감)
                special(96, "\u{F708}"); special(124, "\u{F703}", [.option]); special(124, "\u{F703}", [.option]); special(53, "\u{1B}")
                _ = right
                try? await Task.sleep(for: .milliseconds(300))
                log("[\(round)] 입력 후 edited=\(doc.isDocumentEdited) web=\(await web())")
                // 다른 화면으로 간 동안 자동 저장 + 그 사이 입력
                doc.autosave(withImplicitCancellability: false) { e in log("[\(round)] 자동 저장 끝 error=\(String(describing: e))") }
                if env["FT_TYPE"] != "0" { for c in ["b", "c", "d"] { key(c); try? await Task.sleep(for: .milliseconds(30)) } }
                try? await Task.sleep(for: .seconds(2))
                log("[\(round)] 돌아옴 web=\(await web())")
                key("e"); try? await Task.sleep(for: .milliseconds(500))
                log("[\(round)] 돌아와서 입력 web=\(await web()) edited=\(doc.isDocumentEdited)")
            }
            // 직접 저장(⌘S)과 다른 이름으로 내보내기도 끝나는지
            if let url = doc.fileURL, let type = doc.fileType {
                key("s")
                let e1: Error? = await withCheckedContinuation { c in doc.save(to: url, ofType: type, for: .saveOperation) { c.resume(returning: $0) } }
                let tilde = URL(fileURLWithPath: url.deletingPathExtension().path + "~." + url.pathExtension)
                log("직접 저장 error=\(String(describing: e1)) edited=\(doc.isDocumentEdited) "
                    + "물결백업남음=\(FileManager.default.fileExists(atPath: tilde.path)) "
                    + "원본백업=\(FileManager.default.fileExists(atPath: OrigBackup.backupURL(for: url).path))")
                // 샌드박스에서는 사용자가 고르지 않은 폴더에 못 쓰므로 사본은 앱 임시 폴더에 둔다
                let other = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("t1-copy." + url.pathExtension)
                let e2: Error? = await withCheckedContinuation { c in doc.save(to: other, ofType: type, for: .saveToOperation) { c.resume(returning: $0) } }
                log("사본 저장 error=\(String(describing: e2)) 파일=\(FileManager.default.fileExists(atPath: other.path))")
            }
            let t0 = Date()
            final class Probe: NSObject {
                let done: (Bool) -> Void
                init(_ d: @escaping (Bool) -> Void) { done = d }
                @objc func document(_ d: NSDocument, shouldClose: Bool, contextInfo: UnsafeMutableRawPointer?) { done(shouldClose) }
            }
            var keep: Probe?
            let closed: Bool = await withCheckedContinuation { cont in
                let p = Probe { cont.resume(returning: $0) }
                keep = p
                doc.canClose(withDelegate: p, shouldClose: #selector(Probe.document(_:shouldClose:contextInfo:)), contextInfo: nil)
            }
            _ = keep
            log(String(format: "닫기 판정=%@ (%.2fs)", closed ? "닫음" : "취소", Date().timeIntervalSince(t0)))
            exit(0)
        }
    }
}
#endif

#if DEBUG
/// 개발용: 점검 중 평소 저장소에 남은 복구본(파일 이름이 OPENHWP_CLEAN_DRAFTS 로 시작)을 지우고 끝낸다.
@MainActor
enum DraftCleaner {
    static var prefix: String? { ProcessInfo.processInfo.environment["OPENHWP_CLEAN_DRAFTS"] }
    static func run(webView: WKWebView, bridge: StudioBridge) {
        guard let prefix else { return }
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(5)) // 복구 안내가 떠 있으면 준비 신호가 오지 않으므로 기다리기만 한다
            let js = """
            return await new Promise((resolve) => {
              const req = indexedDB.open('rhwpStudioAutosave');
              req.onerror = () => resolve('열기 실패');
              req.onsuccess = () => {
                const db = req.result;
                const names = Array.from(db.objectStoreNames);
                if (!names.length) { resolve('저장소 없음'); return; }
                const tx = db.transaction(names, 'readwrite');
                let removed = 0;
                for (const n of names) {
                  const store = tx.objectStore(n);
                  store.openCursor().onsuccess = (e) => {
                    const c = e.target.result; if (!c) return;
                    const v = c.value || {};
                    const name = String(v.fileName || v.name || '');
                    if (name.startsWith(p)) { c.delete(); removed++; }
                    c.continue();
                  };
                }
                tx.oncomplete = () => resolve('지움 ' + removed + ' (' + names.join(',') + ')');
              };
            });
            """
            let r = try? await webView.callAsyncJavaScript(js, arguments: ["p": prefix], contentWorld: .page)
            let line = "draft-clean: \(String(describing: r))"
            print(line); fflush(stdout); DiagLog.write(line)
            exit(0)
        }
    }
}
#endif
