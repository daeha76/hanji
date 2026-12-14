// 문서 창 하나 = WKWebView 하나(에디터) + 브리지 하나.
import AppKit
import WebKit

@MainActor
final class EditorWindowController: NSWindowController, WKNavigationDelegate, WKUIDelegate {
    let bridge = StudioBridge()
    private let webView: WKWebView

    init() {
        let config = WKWebViewConfiguration()
        // 복구본(IndexedDB)은 문서마다 섞이지 않게 비영속 저장소를 쓴다. 복구는 NSDocument 자동저장이 담당.
        config.websiteDataStore = .nonPersistent()
        config.setURLSchemeHandler(StudioSchemeHandler(), forURLScheme: StudioSchemeHandler.scheme)
        let content = config.userContentController
        content.addUserScript(WKUserScript(source: StudioBridge.userScript, injectionTime: .atDocumentStart, forMainFrameOnly: true))
        content.add(WeakScriptHandler(bridge), name: StudioBridge.handlerName)
        webView = WKWebView(frame: .zero, configuration: config)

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
        Task { await loadStudio() }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("코드로만 생성") }

    private func loadStudio() async {
        if let rules = try? await NetworkBlock.ruleList() {
            webView.configuration.userContentController.add(rules)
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
