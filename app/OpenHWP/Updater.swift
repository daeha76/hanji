// 자동 업데이트(직접 배포판 DMG 전용). 앱스토어판은 App Store가 업데이트하므로 이 코드가 빠진다.
// 설정(SUFeedURL·SUPublicEDKey)은 빌드할 때 scripts/sparkle-info.sh 가 Info.plist에 넣는다.
import AppKit
#if DIRECT_DIST
import Sparkle
#endif

enum Updater {
    #if DIRECT_DIST
    /// 앱이 켜져 있는 동안 계속 살아 있어야 한다(자동 확인 일정도 여기서 돈다)
    private static let controller = SPUStandardUpdaterController(
        startingUpdater: true, updaterDelegate: nil, userDriverDelegate: nil)
    #endif

    /// 앱 메뉴의 "업데이트 확인…" 항목. 앱스토어판에서는 nil(메뉴에 안 넣는다)
    static func menuItem() -> NSMenuItem? {
        #if DIRECT_DIST
        let item = NSMenuItem(title: "업데이트 확인…",
                              action: #selector(SPUStandardUpdaterController.checkForUpdates(_:)),
                              keyEquivalent: "")
        item.target = controller
        return item
        #else
        return nil
        #endif
    }
}
