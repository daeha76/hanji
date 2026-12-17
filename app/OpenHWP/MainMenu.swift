// 코드로 만드는 메뉴 막대. 저장·열기 단축키는 앱(NSDocument)이 먼저 처리한다.
// 실행 취소(⌘Z)는 웹 에디터가 직접 받도록 메뉴 단축키를 두지 않는다.
import AppKit

enum MainMenu {
    static func make() -> NSMenu {
        let main = NSMenu()
        main.addItem(submenu(appMenu()))
        main.addItem(submenu(fileMenu()))
        main.addItem(submenu(editMenu()))
        let window = windowMenu()
        main.addItem(submenu(window))
        NSApplication.shared.windowsMenu = window
        return main
    }

    private static func submenu(_ menu: NSMenu) -> NSMenuItem {
        let item = NSMenuItem(title: menu.title, action: nil, keyEquivalent: "")
        item.submenu = menu
        return item
    }

    private static func item(_ title: String, _ action: Selector?, _ key: String = "",
                             _ modifiers: NSEvent.ModifierFlags = .command) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
        item.keyEquivalentModifierMask = modifiers
        return item
    }

    private static func appMenu() -> NSMenu {
        // 실행 파일 이름(Hanji) 대신 언어별 표시 이름(한지/Hanji)을 메뉴에 쓴다
        let info = Bundle.main.localizedInfoDictionary ?? Bundle.main.infoDictionary ?? [:]
        let name = info["CFBundleDisplayName"] as? String ?? ProcessInfo.processInfo.processName
        let menu = NSMenu(title: name)
        menu.addItem(item("\(name)에 관하여", #selector(AppDelegate.showAbout(_:))))
        if let update = Updater.menuItem() { menu.addItem(update) }   // 직접 배포판(DMG)만
        menu.addItem(.separator())
        menu.addItem(item("\(name) 가리기", #selector(NSApplication.hide(_:)), "h"))
        menu.addItem(item("기타 가리기", #selector(NSApplication.hideOtherApplications(_:)), "h", [.command, .option]))
        menu.addItem(item("모두 보기", #selector(NSApplication.unhideAllApplications(_:))))
        menu.addItem(.separator())
        menu.addItem(item("\(name) 종료", #selector(NSApplication.terminate(_:)), "q"))
        return menu
    }

    private static func fileMenu() -> NSMenu {
        let menu = NSMenu(title: "파일")
        menu.addItem(item("새 문서", #selector(NSDocumentController.newDocument(_:)), "n"))
        menu.addItem(item("열기…", #selector(NSDocumentController.openDocument(_:)), "o"))
        menu.addItem(.separator())
        menu.addItem(item("닫기", #selector(NSWindow.performClose(_:)), "w"))
        menu.addItem(item("저장", #selector(NSDocument.save(_:)), "s"))
        menu.addItem(item("다른 이름으로 저장…", #selector(NSDocument.saveAs(_:)), "s", [.command, .shift]))
        menu.addItem(item("복귀…", #selector(NSDocument.revertToSaved(_:))))
        menu.addItem(.separator())
        menu.addItem(item("PDF로 내보내기…", #selector(HwpFileDocument.exportPDF(_:))))
        menu.addItem(item("인쇄…", #selector(NSDocument.printDocument(_:)), "p"))
        menu.addItem(.separator())
        let backups = item("원본 백업 폴더 열기", #selector(BackupFolderTarget.open(_:)))
        backups.target = BackupFolderTarget.shared
        menu.addItem(backups)
        return menu
    }

    private static func editMenu() -> NSMenu {
        let menu = NSMenu(title: "편집")
        menu.addItem(item("오려두기", #selector(NSText.cut(_:)), "x"))
        menu.addItem(item("복사하기", #selector(NSText.copy(_:)), "c"))
        menu.addItem(item("붙이기", #selector(NSText.paste(_:)), "v"))
        menu.addItem(item("전체 선택", #selector(NSText.selectAll(_:)), "a"))
        return menu
    }

    private static func windowMenu() -> NSMenu {
        let menu = NSMenu(title: "윈도우")
        menu.addItem(item("최소화", #selector(NSWindow.performMiniaturize(_:)), "m"))
        menu.addItem(item("확대/축소", #selector(NSWindow.performZoom(_:))))
        return menu
    }
}

/// 메뉴 항목의 대상 (AppDelegate와 따로 둔다)
final class BackupFolderTarget: NSObject {
    nonisolated(unsafe) static let shared = BackupFolderTarget()
    @objc func open(_ sender: Any?) { MainActor.assumeIsolated { OrigBackup.revealFolder() } }
}
