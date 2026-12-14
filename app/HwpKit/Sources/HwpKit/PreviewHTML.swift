// Quick Look(스페이스바) 미리보기용 HTML. 앞쪽 몇 쪽만 그려 빠르게 보여 준다.
// 쪽 SVG는 <img>의 data URI로 넣어서, 문서 안 내용이 스크립트로 실행될 여지를 없앤다.
import Foundation

public enum PreviewHTML {
    public static func make(from data: Data, maxPages: Int = 5) throws -> String {
        let doc = try HwpDocument(data: data)
        let total = doc.pageCount
        let shown = max(0, min(total, maxPages))
        var pages = ""
        for page in 0..<shown {
            let svg = try doc.pageSVG(UInt32(page))
            let b64 = Data(svg.utf8).base64EncodedString()
            pages += "<img class=\"page\" alt=\"\(page + 1)쪽\" src=\"data:image/svg+xml;base64,\(b64)\">\n"
        }
        let more = total > shown ? "<p class=\"more\">총 \(total)쪽 중 \(shown)쪽까지 미리보기</p>" : ""
        return """
        <!doctype html>
        <html lang="ko"><head><meta charset="utf-8">
        <meta http-equiv="Content-Security-Policy" content="default-src 'none'; img-src data:; style-src 'unsafe-inline'">
        <style>
          body { margin: 0; padding: 16px; background: #e9e9ec; font: 13px -apple-system, sans-serif; }
          .page { display: block; width: 100%; max-width: 820px; margin: 0 auto 16px; background: #fff;
                  box-shadow: 0 1px 4px rgba(0,0,0,.25); }
          .more { text-align: center; color: #555; }
          @media (prefers-color-scheme: dark) { body { background: #2a2a2d; } .more { color: #aaa; } }
        </style></head>
        <body>
        \(pages)\(more)
        </body></html>
        """
    }
}
