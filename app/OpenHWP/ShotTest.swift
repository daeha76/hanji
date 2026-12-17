// 스토어 스크린샷용 자동 캡처 (개발용 빌드 전용)
//   OPENHWP_SHOT=<이름> 으로 문서를 열면, 창을 1440×900으로 맞추고 편집 화면을 2배 해상도(2880×1800) PNG를 표준 출력에 base64로 내보낸 뒤 종료한다.
//   화면 녹화 권한 없이 WKWebView 자체 스냅숏을 쓴다.
#if DEBUG
import AppKit
import WebKit

@MainActor
enum ShotTest {
    static func attach(_ editor: EditorWindowController) {
        guard let path = ProcessInfo.processInfo.environment["OPENHWP_SHOT"] else { return }
        Task { @MainActor in
            await editor.bridge.waitUntilReady()
            editor.window?.appearance = NSAppearance(named: .aqua) // 스토어 사진은 밝은 화면으로
            editor.window?.setContentSize(NSSize(width: 1440, height: 900))
            for _ in 0..<6 {
                try? await Task.sleep(for: .seconds(2)) // 문서 불러오기 대기
                // 로컬 글꼴 감지 안내가 뜨면 닫는다
                _ = try? await editor.webView.evaluateJavaScript(
                    "[...document.querySelectorAll('button')].filter(b=>b.textContent.trim()==='대체 글꼴로 보기').forEach(b=>b.click())")
            }
            let config = WKSnapshotConfiguration()
            config.rect = editor.webView.bounds
            config.snapshotWidth = NSNumber(value: 2880.0 / (editor.window?.backingScaleFactor ?? 2))
            do {
                let image = try await editor.webView.takeSnapshot(configuration: config)
                guard let cg = image.cgImage(forProposedRect: nil, context: nil, hints: nil),
                      let png = NSBitmapImageRep(cgImage: cg).representation(using: .png, properties: [:]) else {
                    print("[shot] FAIL 이미지 변환"); exit(1)
                }
                // 샌드박스라 바깥 폴더에 못 쓴다: 표준 출력에 base64로 내보내고 스크립트가 되살린다
                print("[shot] \(cg.width)x\(cg.height) \(path)")
                print("[shot-data] " + png.base64EncodedString())
            } catch {
                print("[shot] FAIL \(error)")
            }
            fflush(stdout)
            exit(0)
        }
    }
}
#endif
