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

    /// 앱 전체(모든 창)가 함께 쓰는 파일 캐시. 비유: 창마다 서랍을 새로 뒤지지 않게 책상 위에 꺼내 둔 사본.
    /// 파일은 메모리 매핑(.mappedIfSafe)으로 읽으므로 28MB WASM도 실제 메모리를 거의 먹지 않는다.
    private static let cache: NSCache<NSString, NSData> = {
        let cache = NSCache<NSString, NSData>()
        cache.totalCostLimit = 256 * 1024 * 1024
        return cache
    }()

    /// 파일 읽기는 이 줄에서(메인 스레드를 막지 않게)
    private static let readQueue = DispatchQueue(label: "openhwp.studio-scheme", qos: .userInitiated, attributes: .concurrent)

    /// WebKit이 stop(task)으로 취소한 요청. 취소된 task에 응답을 보내면 앱이 죽으므로 기록해 두고 건너뛴다.
    /// 메인 스레드에서만 읽고 쓴다.
    private var stopped = Set<ObjectIdentifier>()

    func webView(_ webView: WKWebView, start task: WKURLSchemeTask) {
        guard let url = task.request.url, let file = resolve(url) else {
            task.didFailWithError(URLError(.fileDoesNotExist))
            return
        }
        let id = ObjectIdentifier(task)
        stopped.remove(id)
        Self.readQueue.async { [weak self] in
            let data = Self.load(file)
            DispatchQueue.main.async {
                guard let self else { return }
                if self.stopped.remove(id) != nil { return }
                guard let data else {
                    task.didFailWithError(URLError(.fileDoesNotExist))
                    return
                }
                let response = HTTPURLResponse(url: url, statusCode: 200, httpVersion: "HTTP/1.1",
                                               headerFields: Self.headers(for: file, length: data.count))!
                task.didReceive(response)
                task.didReceive(data)
                task.didFinish()
            }
        }
    }

    func webView(_ webView: WKWebView, stop task: WKURLSchemeTask) {
        stopped.insert(ObjectIdentifier(task))
    }

    /// 캐시에 있으면 그대로, 없으면 메모리 매핑으로 읽어 캐시에 넣는다.
    private static func load(_ file: URL) -> Data? {
        let key = file.path as NSString
        if let hit = cache.object(forKey: key) { return hit as Data }
        guard let data = try? Data(contentsOf: file, options: .mappedIfSafe) else { return nil }
        cache.setObject(data as NSData, forKey: key, cost: data.count)
        return data
    }

    /// assets/ 의 파일은 이름에 내용 해시가 붙어 있어 바뀌지 않으므로 오래 캐시하게 한다.
    /// index.html 등 해시 없는 파일은 매번 확인(no-cache).
    static func headers(for file: URL, length: Int) -> [String: String] {
        let hashed = file.deletingLastPathComponent().lastPathComponent == "assets"
        return [
            "Content-Type": mimeType(for: file.pathExtension),
            "Content-Length": String(length),
            "Cache-Control": hashed ? "max-age=31536000, immutable" : "no-cache",
        ]
    }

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
