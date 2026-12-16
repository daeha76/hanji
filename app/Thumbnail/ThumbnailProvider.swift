// Finder 아이콘·갤러리에 보이는 첫 쪽 썸네일 (Quick Look 썸네일 확장)
import AppKit
import HwpKit
import QuickLookThumbnailing

final class ThumbnailProvider: QLThumbnailProvider {
    override func provideThumbnail(for request: QLFileThumbnailRequest,
                                   _ handler: @escaping (QLThumbnailReply?, Error?) -> Void) {
        do {
            let data = try Data(contentsOf: request.fileURL, options: .mappedIfSafe)
            let doc = try HwpDocument(data: data)
            guard doc.pageCount > 0,
                  let page = NSImage(data: Data(try doc.pageSVG(0).utf8)),
                  page.size.width > 0, page.size.height > 0 else {
                handler(nil, nil) // 그릴 쪽이 없으면 기본 문서 아이콘을 쓴다
                return
            }
            // 쪽 비율을 지키면서 요청한 최대 크기 안에 맞춘다
            let maxSize = request.maximumSize
            let scale = min(maxSize.width / page.size.width, maxSize.height / page.size.height)
            let size = CGSize(width: floor(page.size.width * scale), height: floor(page.size.height * scale))
            let reply = QLThumbnailReply(contextSize: size) { () -> Bool in
                let rect = NSRect(origin: .zero, size: size)
                NSColor.white.setFill()
                rect.fill()
                page.draw(in: rect)
                return true
            }
            handler(reply, nil)
        } catch {
            handler(nil, error)
        }
    }
}
