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

    func applicationShouldOpenUntitledFile(_ sender: NSApplication) -> Bool { SelfTest.arguments == nil }
    func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool { true }
}
