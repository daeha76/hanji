// Finder 스페이스바 미리보기 (데이터 기반 Quick Look 확장)
import Foundation
import HwpKit
import QuickLookUI
import UniformTypeIdentifiers

final class PreviewProvider: QLPreviewProvider, QLPreviewingController {
    func providePreview(for request: QLFilePreviewRequest) async throws -> QLPreviewReply {
        let data = try Data(contentsOf: request.fileURL, options: .mappedIfSafe)
        let html = try PreviewHTML.make(from: data)
        return QLPreviewReply(dataOfContentType: .html, contentSize: CGSize(width: 860, height: 1100)) { reply in
            reply.stringEncoding = .utf8
            return Data(html.utf8)
        }
    }
}
