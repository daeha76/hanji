import AppKit

@main
final class AppDelegate: NSObject, NSApplicationDelegate {
    private static let delegate = AppDelegate()

    static func main() {
        let app = NSApplication.shared
        app.delegate = delegate
        app.mainMenu = MainMenu.make()
        app.setActivationPolicy(.regular)
        app.run()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        if let args = SelfTest.arguments { SelfTest.run(input: args.input, output: args.output) }
    }

    /// 앱 정보 창: 엔진 출처와 상표 안내 (rhwp README와 같은 방식)
    @objc func showAbout(_ sender: Any?) {
        let credits = """
        HWP·HWPX 문서를 맥에서 바로 열고 고치는 편집기.
        오픈소스 rhwp 엔진(MIT)을 바탕으로 만들었습니다.

        "한글", "한컴", "HWP", "HWPX"는 주식회사 한글과컴퓨터의 등록 상표입니다.
        OpenHWP는 한글과컴퓨터와 관련이 없는 독립 프로젝트입니다.
        """
        let style = NSMutableParagraphStyle()
        style.alignment = .center
        let text = NSAttributedString(string: credits, attributes: [
            .font: NSFont.systemFont(ofSize: NSFont.smallSystemFontSize),
            .foregroundColor: NSColor.secondaryLabelColor,
            .paragraphStyle: style,
        ])
        NSApplication.shared.orderFrontStandardAboutPanel(options: [.credits: text])
    }

    /// 자동 점검 모드에서는 실행 인자의 파일 경로를 문서로 열지 않는다(오류 대화상자로 멈춤 방지).
    /// 평소에는 문서 컨트롤러로 그대로 넘긴다.
    func application(_ application: NSApplication, open urls: [URL]) {
        guard SelfTest.arguments == nil else { return }
        for url in urls {
            NSDocumentController.shared.openDocument(withContentsOf: url, display: true) { _, _, error in
                if let error { NSApplication.shared.presentError(error) }
            }
        }
    }

    func applicationShouldOpenUntitledFile(_ sender: NSApplication) -> Bool { SelfTest.arguments == nil }
    func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool { true }
}
