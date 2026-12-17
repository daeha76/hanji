// 에디터가 넘겨 준 쪽 SVG를 화면 밖 WebView에서 한 쪽씩 PDF로 그려 한 문서로 묶는다.
// 비유: 원고(쪽 SVG)를 사진관 암실(화면 밖 WebView)에 한 장씩 넣어 인화(PDF)한 뒤 앨범(PDFDocument)으로 엮는 일.
//
// 구조(쪽마다 새로 불러오기, 첫 불러오기만 허용, 쪽 시간 제한, 웹 프로세스 종료 감지, 쪽 수 대조)는
// 알한글(alhangeul-macos, MIT, Copyright (c) 2025-2026 Taegyu Lee)의 RhwpStudioPagePDFRenderer에서 가져와
// OpenHWP에 맞게 줄였다. 출처와 라이선스 전문: NOTICE.md
//
// OpenHWP에서 바꾼 점
//  - 글꼴: 에디터 화면이 지금 쓰는 앱 내장 웹폰트를 그대로 선언해 화면과 같은 글꼴로 그린다(rhwp-studio:// 에서 읽음).
//  - 쪽 크기: 쪽 정보의 px(96dpi)을 pt로 바꿔(×0.75) PDF 쪽이 실제 용지 크기(A4 = 595×842pt)가 되게 한다.
//  - 굵은 글씨: WebKit이 두 번 쓴 글자를 PDFBoldTextMerge로 한 번으로 합쳐 복사·검색이 겹치지 않게 한다.
import AppKit
import PDFKit
import WebKit

/// 에디터가 넘겨 준 인쇄용 쪽 묶음
struct PrintPages {
    struct Page { let svg: String; let width: CGFloat; let height: CGFloat }
    struct FontFace { let family: String; let file: String; let format: String; let unicodeRange: String? }

    let fileName: String
    let pages: [Page]
    let fontFaces: [FontFace]
    /// 문서의 메모 수(답글 포함). 0이면 메모를 함께 인쇄할지 묻지 않는다.
    let memoCount: Int

    /// 브리지 응답을 검증해 만든다. 빈 쪽·크기 이상은 받지 않는다.
    init(_ value: [String: Any]) throws {
        guard let rawPages = value["pages"] as? [[String: Any]], !rawPages.isEmpty else { throw PagePDFError.noPages }
        pages = try rawPages.enumerated().map { index, raw in
            guard let svg = raw["svg"] as? String, !svg.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                  let w = (raw["width"] as? NSNumber)?.doubleValue, let h = (raw["height"] as? NSNumber)?.doubleValue,
                  w.isFinite, h.isFinite, w > 0, h > 0, w < 20_000, h < 20_000
            else { throw PagePDFError.invalidPage(index + 1) }
            return Page(svg: svg, width: w, height: h)
        }
        fileName = value["fileName"] as? String ?? "문서"
        memoCount = max(0, (value["memoCount"] as? NSNumber)?.intValue ?? 0)
        fontFaces = (value["fontFaces"] as? [[String: Any]] ?? []).compactMap { raw in
            guard let family = raw["family"] as? String, let file = raw["file"] as? String,
                  PagePDFHTML.isBundledFontPath(file) else { return nil }
            return FontFace(family: family, file: file, format: raw["format"] as? String ?? "woff2",
                            unicodeRange: raw["unicodeRange"] as? String)
        }
    }
}

enum PagePDFError: LocalizedError {
    case busy, noPages, invalidPage(Int), timedOut(Int), processTerminated, encodingFailed(Int), pageCountMismatch(Int, Int), cancelled

    var errorDescription: String? {
        switch self {
        case .busy: return "PDF 만들기가 이미 진행 중이에요."
        case .noPages: return "인쇄할 쪽이 없어요."
        case .invalidPage(let page): return "\(page)쪽 데이터가 올바르지 않아요."
        case .timedOut(let page): return "\(page)쪽을 PDF로 바꾸는 데 시간이 너무 걸려 멈췄어요."
        case .processTerminated: return "PDF를 만들던 중 웹 프로세스가 멈췄어요. 다시 시도해 주세요."
        case .encodingFailed(let page): return "\(page)쪽을 PDF로 바꾸지 못했어요."
        case .pageCountMismatch(let expected, let actual): return "PDF 쪽 수가 맞지 않아요(문서 \(expected)쪽, PDF \(actual)쪽)."
        case .cancelled: return "PDF 만들기가 취소됐어요."
        }
    }
}

@MainActor
final class PagePDFRenderer: NSObject, WKNavigationDelegate {
    private let webView: WKWebView
    private let pageTimeout: Duration
    private var pending: CheckedContinuation<Void, Error>?
    private var allowInitialLoad = false
    private var isRendering = false

    init(pageTimeout: Duration = .seconds(30)) {
        self.pageTimeout = pageTimeout
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .nonPersistent()          // 쪽 그리기용, 아무것도 남기지 않는다
        config.preferences.javaScriptCanOpenWindowsAutomatically = false
        config.defaultWebpagePreferences.allowsContentJavaScript = false // 쪽 SVG 안의 스크립트는 돌리지 않는다
        config.setURLSchemeHandler(StudioSchemeHandler(), forURLScheme: StudioSchemeHandler.scheme) // 내장 글꼴 읽기
        webView = WKWebView(frame: NSRect(x: 0, y: 0, width: 595, height: 842), configuration: config)
        super.init()
        webView.navigationDelegate = self
    }

    /// 모든 쪽을 PDF 한 권으로 만든다. 한 번에 하나만.
    func render(_ input: PrintPages) async throws -> PDFDocument {
        guard !isRendering else { throw PagePDFError.busy }
        isRendering = true
        defer { isRendering = false; webView.stopLoading() }
        let css = PagePDFHTML.fontFaceCSS(input.fontFaces)
        let output = PDFDocument()
        for (index, page) in input.pages.enumerated() {
            try Task.checkCancellation()
            let pdfPage = try await renderPage(page, number: index + 1, css: css)
            output.insert(pdfPage, at: output.pageCount)
        }
        guard output.pageCount == input.pages.count else {
            throw PagePDFError.pageCountMismatch(input.pages.count, output.pageCount)
        }
        return output
    }

    private func renderPage(_ page: PrintPages.Page, number: Int, css: String) async throws -> PDFPage {
        let size = NSSize(width: page.width * 0.75, height: page.height * 0.75) // px(96dpi) → pt
        webView.frame = NSRect(origin: .zero, size: size)
        // 쪽 시간 제한: 불러오기가 끝나지 않으면 기다리던 곳에 실패를 돌려준다
        let timer = Task { @MainActor [weak self, pageTimeout] in
            try? await Task.sleep(for: pageTimeout)
            guard !Task.isCancelled else { return }
            self?.finishLoad(.failure(PagePDFError.timedOut(number)))
            self?.webView.stopLoading()
        }
        defer { timer.cancel() }
        try await load(PagePDFHTML.page(svg: page.svg, size: size, fontCSS: css))
        // 쓰인 글꼴이 모두 내려올 때까지 기다린다(못 내려오면 시스템 글꼴로 그려진다)
        _ = try await webView.callAsyncJavaScript(PagePDFHTML.waitForFonts, arguments: [:], in: nil, contentWorld: .defaultClient)
        let config = WKPDFConfiguration()
        config.rect = NSRect(origin: .zero, size: size)
        let raw = try await webView.pdf(configuration: config)
        // 굵은 글씨를 두 번 쓴 짝을 한 번으로 합친다(복사하면 글자가 겹쳐 나오던 문제). 읽지 못하면 원래 PDF를 쓴다.
        let merged = PDFBoldTextMerge.apply(to: raw)
        let data = PDFDocument(data: merged)?.pageCount == 1 ? merged : raw
        guard let single = PDFDocument(data: data), single.pageCount == 1, let pdfPage = single.page(at: 0) else {
            throw PagePDFError.encodingFailed(number)
        }
        let bounds = pdfPage.bounds(for: .mediaBox)
        guard bounds.width.isFinite, bounds.height.isFinite, bounds.width > 0, bounds.height > 0 else {
            throw PagePDFError.encodingFailed(number)
        }
        return pdfPage
    }

    private func load(_ html: String) async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            pending?.resume(throwing: PagePDFError.cancelled)
            pending = continuation
            allowInitialLoad = true
            webView.loadHTMLString(html, baseURL: PagePDFHTML.baseURL)
        }
    }

    private func finishLoad(_ result: Result<Void, Error>) {
        guard let continuation = pending else { return }
        pending = nil
        continuation.resume(with: result)
    }

    // MARK: 탐색 — 쪽 문서를 처음 불러오는 것만 허용(쪽 안의 링크·리디렉션은 막는다)

    func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction) async -> WKNavigationActionPolicy {
        guard allowInitialLoad, action.targetFrame?.isMainFrame == true,
              action.request.url == PagePDFHTML.baseURL else { return .cancel }
        allowInitialLoad = false
        return .allow
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) { finishLoad(.success(())) }
    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) { finishLoad(.failure(error)) }
    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        finishLoad(.failure(error))
    }
    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) { finishLoad(.failure(PagePDFError.processTerminated)) }
}

/// 쪽 하나를 담는 HTML
enum PagePDFHTML {
    /// 내장 글꼴(fonts/…)을 상대 경로로 읽을 수 있게 에디터와 같은 출처에 둔다.
    static let baseURL = URL(string: "\(StudioSchemeHandler.scheme)://app/print-page.html")!

    /// 스크립트·외부 접속은 막고 내장 글꼴과 쪽 안의 data: 이미지만 허용한다.
    static let contentSecurityPolicy = [
        "default-src 'none'", "script-src 'none'", "connect-src 'none'", "frame-src 'none'", "object-src 'none'",
        "base-uri 'none'", "form-action 'none'", "style-src 'unsafe-inline'",
        "img-src data: blob:", "font-src \(StudioSchemeHandler.scheme):",
    ].joined(separator: "; ")

    /// 앱 묶음 안의 fonts/ 파일만 (외부 주소·상위 폴더 금지)
    static func isBundledFontPath(_ path: String) -> Bool {
        path.hasPrefix("fonts/") && !path.contains("..") && !path.contains(":")
            && path.range(of: #"^fonts/[A-Za-z0-9._\-/]+$"#, options: .regularExpression) != nil
    }

    static func fontFaceCSS(_ faces: [PrintPages.FontFace]) -> String {
        faces.map { face in
            let range = face.unicodeRange.map { " unicode-range: \(cssSafe($0));" } ?? ""
            return "@font-face { font-family: \"\(cssString(face.family))\"; src: url(\"\(face.file)\") format(\"\(cssSafe(face.format))\");"
                + " font-display: block;\(range) }"
        }.joined(separator: "\n")
    }

    static func page(svg: String, size: NSSize, fontCSS: String) -> String {
        """
        <!doctype html>
        <html lang="ko">
        <head>
        <meta charset="utf-8">
        <meta http-equiv="Content-Security-Policy" content="\(contentSecurityPolicy)">
        <style>
        \(fontCSS)
        html, body { margin: 0; padding: 0; background: #fff; overflow: hidden; }
        svg { display: block; width: \(size.width)px; height: \(size.height)px; }
        </style>
        </head>
        <body>
        \(svg)
        </body>
        </html>
        """
    }

    /// 배치를 한 번 계산시켜 쓰인 글꼴을 요청하게 한 뒤, 모두 내려올 때까지 기다린다(최대 10초).
    /// 화면 밖 WebView는 requestAnimationFrame이 돌지 않으므로 쓰지 않는다.
    static let waitForFonts = """
    void document.body.getBoundingClientRect();
    await Promise.race([document.fonts.ready, new Promise(r => setTimeout(r, 10000))]);
    void document.body.getBoundingClientRect();
    return document.fonts.status;
    """

    private static func cssString(_ s: String) -> String {
        s.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "\"", with: "\\\"")
            .replacingOccurrences(of: "<", with: "").replacingOccurrences(of: "\n", with: " ")
    }

    private static func cssSafe(_ s: String) -> String {
        s.filter { $0.isLetter || $0.isNumber || " +-,?".contains($0) }
    }
}
