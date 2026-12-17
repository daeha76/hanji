// 문서 창 하나 = WKWebView 하나(에디터) + 브리지 하나.
import AppKit
import WebKit

@MainActor
final class EditorWindowController: NSWindowController, WKNavigationDelegate, WKUIDelegate {
    /// 고정 식별자의 영속 저장소. 모든 창이 같은 저장소를 공유한다.
    private static let editorDataStore = WKWebsiteDataStore(
        forIdentifier: UUID(uuidString: "5E1F0A2B-7C3D-4E8F-9A6B-0D1C2E3F4A5B")!)

    /// 자동 점검 전용 저장소(평소 앱과 겹치지 않게)
    private static let selfTestDataStore = WKWebsiteDataStore(
        forIdentifier: UUID(uuidString: "5E1F0A2B-7C3D-4E8F-9A6B-0D1C2E3F4A5C")!)

    /// 점검 전용 저장소는 "로컬 글꼴 감지" 안내에 답한 기록이 없어 문서를 열 때마다 창이 떠 불러오기가 멈춘다.
    /// 자동 점검에서만 그 창을 바로 닫는다(웹 글꼴로 대체).
    private static let selfTestFontPromptDismiss = """
    new MutationObserver(() => document.querySelectorAll('.modal-overlay').forEach(o => {
      if (/글꼴/.test(o.querySelector('.dialog-title')?.textContent || '')) o.querySelector('.dialog-close')?.click();
    })).observe(document.body, { childList: true, subtree: true });
    """

    let bridge = StudioBridge()
    let webView: WKWebView
    #if DEBUG
    private var diagWatch: DiagWatch?
    #endif

    init() {
        let config = WKWebViewConfiguration()
        // DESKTOP_HOST.md: 복구본(IndexedDB)은 Studio가 관리하므로 영속 저장소가 전제다.
        // 에디터 전용 저장소(앱 전용, 다른 웹 데이터와 분리). 비영속으로 두면 글꼴 확인 결과 같은
        // 에디터 설정을 매번 잊어서 "rhwp 기본 지원 글꼴이 아닌 글꼴" 안내가 문서를 열 때마다 뜬다.
        // 자동 점검은 따로 둔 저장소를 쓴다. 고정 식별자 저장소는 한 프로세스만 쓸 수 있어서,
        // 평소 쓰는 OpenHWP가 켜져 있으면 점검 프로세스의 에디터가 아무 출력 없이 멈춘다.
        config.websiteDataStore = SelfTest.arguments == nil ? Self.editorDataStore : Self.selfTestDataStore
        #if DEBUG
        if FreezeTest.enabled || SelfTest.pdfCheckName != nil { config.websiteDataStore = FreezeTest.dataStore } // 점검은 평소 저장소를 안 건드린다
        #endif
        config.setURLSchemeHandler(StudioSchemeHandler(), forURLScheme: StudioSchemeHandler.scheme)
        let content = config.userContentController
        content.addUserScript(WKUserScript(source: StudioBridge.userScript, injectionTime: .atDocumentStart, forMainFrameOnly: true))
        content.add(WeakScriptHandler(bridge), name: StudioBridge.handlerName)
        #if DEBUG
        if FreezeTest.enabled || SelfTest.pdfCheckName != nil {
            content.addUserScript(WKUserScript(source: Self.selfTestFontPromptDismiss, injectionTime: .atDocumentEnd, forMainFrameOnly: true))
            // 앞선 점검이 강제 종료되며 남긴 복구본 안내도 바로 닫는다(점검 전용 저장소 안의 것)
            content.addUserScript(WKUserScript(source: Self.selfTestFontPromptDismiss.replacingOccurrences(of: "/글꼴/", with: "/복구/"), injectionTime: .atDocumentEnd, forMainFrameOnly: true))
        }
        #endif
        if SelfTest.arguments != nil {
            content.addUserScript(WKUserScript(source: Self.selfTestFontPromptDismiss, injectionTime: .atDocumentEnd, forMainFrameOnly: true))
        }
        #if DEBUG
        content.addUserScript(WKUserScript(source: DiagLog.userScript, injectionTime: .atDocumentStart, forMainFrameOnly: true))
        content.add(DiagScriptHandler(), name: "openhwpDiag")
        #endif
        webView = WKWebView(frame: .zero, configuration: config)
        #if DEBUG
        // 개발용 빌드에서만 Safari 웹 인스펙터로 에디터를 들여다볼 수 있게 한다(멈춤 원인 조사용).
        if #available(macOS 13.3, *) { webView.isInspectable = true }
        #endif

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 1280, height: 860),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered, defer: false
        )
        window.minSize = NSSize(width: 720, height: 480)
        window.contentView = webView
        super.init(window: window)
        shouldCascadeWindows = true
        window.center()

        webView.navigationDelegate = self
        webView.uiDelegate = self
        bridge.webView = webView
        #if DEBUG
        diagWatch = DiagWatch(webView: webView)
        DraftCleaner.run(webView: webView, bridge: bridge)
        ShotTest.attach(self)
        #endif
        Task { await loadStudio() }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("코드로만 생성") }

    private func loadStudio() async {
        do {
            if let rules = try await NetworkBlock.ruleList() {
                webView.configuration.userContentController.add(rules)
                NetworkBlock.markActive()
            }
        } catch {
            NSLog("OpenHWP: 네트워크 차단 규칙 적용 실패: %@", String(describing: error))
        }
        webView.load(URLRequest(url: StudioSchemeHandler.entryURL))
    }

    /// 에디터 화면 테마를 시스템 모양에 맞춘다
    func syncTheme() async {
        let dark = window?.effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
        _ = try? await bridge.request("theme", ["theme": dark ? "dark" : "light"])
    }

    // MARK: 탐색 제한 — 앱 내부 스킴만 허용, 외부 링크는 기본 브라우저로

    func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction) async -> WKNavigationActionPolicy {
        guard let url = action.request.url else { return .cancel }
        if url.scheme == StudioSchemeHandler.scheme || url.scheme == "about" || url.scheme == "blob" || url.scheme == "data" {
            return .allow
        }
        openExternally(url)
        return .cancel
    }

    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration,
                 for action: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        if let url = action.request.url { openExternally(url) }
        return nil
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        // 에디터 프로세스가 죽으면 다시 띄운다. 마지막 저장 이후 편집은 자동저장본에서 복구.
        (document as? HwpFileDocument)?.editorDidRestart()
        webView.load(URLRequest(url: StudioSchemeHandler.entryURL))
    }

    private func openExternally(_ url: URL) {
        guard ["http", "https", "mailto"].contains(url.scheme ?? "") else { return }
        NSWorkspace.shared.open(url)
    }
}
