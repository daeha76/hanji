// 앱 번들 안의 에디터 묶음(studio/)을 `rhwp-studio://app/...` 주소로 제공한다.
// 비유: 웹 에디터에게 "인터넷 대신 앱 안의 서랍에서만 꺼내 쓰라"고 정해 주는 전용 창구.
// file:// 로 직접 열면 ES 모듈·WASM 로딩이 막히므로 사용자 정의 스킴을 쓴다.
import Foundation
import UniformTypeIdentifiers
import WebKit

final class StudioSchemeHandler: NSObject, WKURLSchemeHandler {
    static let scheme = "rhwp-studio"
    static let entryURL = URL(string: "\(scheme)://app/index.html")!

    private let root: URL = Bundle.main.resourceURL!
        .appendingPathComponent("studio", isDirectory: true)
        .standardizedFileURL

    func webView(_ webView: WKWebView, start task: WKURLSchemeTask) {
        guard let url = task.request.url, let file = resolve(url),
              let data = try? Data(contentsOf: file)
        else {
            task.didFailWithError(URLError(.fileDoesNotExist))
            return
        }
        let headers = [
            "Content-Type": Self.mimeType(for: file.pathExtension),
            "Content-Length": String(data.count),
            "Cache-Control": "no-store",
        ]
        let response = HTTPURLResponse(url: url, statusCode: 200, httpVersion: "HTTP/1.1", headerFields: headers)!
        task.didReceive(response)
        task.didReceive(data)
        task.didFinish()
    }

    func webView(_ webView: WKWebView, stop task: WKURLSchemeTask) {}

    /// 요청 경로를 묶음 폴더 안의 파일로 바꾼다. 폴더 밖(../)으로 나가면 nil.
    private func resolve(_ url: URL) -> URL? {
        let path = url.path.isEmpty || url.path == "/" ? "index.html" : String(url.path.dropFirst())
        let file = root.appendingPathComponent(path).standardizedFileURL
        return file.path.hasPrefix(root.path + "/") ? file : nil
    }

    static func mimeType(for ext: String) -> String {
        switch ext.lowercased() {
        case "html": return "text/html; charset=utf-8"
        case "js", "mjs": return "text/javascript; charset=utf-8"
        case "css": return "text/css; charset=utf-8"
        case "wasm": return "application/wasm"
        case "json", "webmanifest": return "application/json"
        case "svg": return "image/svg+xml"
        case "woff2": return "font/woff2"
        default: return UTType(filenameExtension: ext)?.preferredMIMEType ?? "application/octet-stream"
        }
    }
}

/// 외부 네트워크 접속을 전부 막는 콘텐츠 규칙 (문서는 앱 밖으로 나가지 않는다)
enum NetworkBlock {
    // WebKit 콘텐츠 규칙의 url-filter는 `|`(선택)를 지원하지 않으므로 스킴마다 규칙을 나눈다.
    private static let rules = #"""
    [{"trigger":{"url-filter":"^https?://"},"action":{"type":"block"}},
     {"trigger":{"url-filter":"^wss?://"},"action":{"type":"block"}},
     {"trigger":{"url-filter":"^ftp://"},"action":{"type":"block"}}]
    """#

    /// 규칙이 실제로 적용됐는지(자동 점검에서 확인)
    @MainActor private(set) static var isActive = false

    static func ruleList() async throws -> WKContentRuleList? {
        try await WKContentRuleListStore.default()
            .compileContentRuleList(forIdentifier: "openhwp-block-network-v2", encodedContentRuleList: rules)
    }

    @MainActor static func markActive() { isActive = true }
}
