// 메뉴 점검 (개발용 빌드 전용)
//   OPENHWP_MENUDUMP=1 로 실행하면 몇 초 뒤 파일 메뉴(하위 메뉴 포함)를 표준 출력에 적고 종료한다.
//   최근 문서·공유 메뉴가 실제로 붙었는지 화면 없이 확인하는 데 쓴다.
#if DEBUG
import AppKit

@MainActor
enum MenuDump {
    static func attach() {
        guard ProcessInfo.processInfo.environment["OPENHWP_MENUDUMP"] == "1" else { return }
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(6))
            for top in NSApp.mainMenu?.items ?? [] { dump(top, depth: 0) }
            print("[menudump] recent=\(NSDocumentController.shared.recentDocumentURLs.map(\.lastPathComponent))")
            fflush(stdout)
            exit(0)
        }
    }

    private static func dump(_ item: NSMenuItem, depth: Int) {
        guard depth < 3 else { return }
        let action = item.action.map { NSStringFromSelector($0) } ?? "-"
        print("[menudump] " + String(repeating: "  ", count: depth) + (item.isSeparatorItem ? "----" : "\(item.title) (\(action))"))
        if depth == 0 && item.submenu?.title != "파일" { return }
        // 메뉴를 열 때 채워지는 하위 메뉴(최근 문서·공유)도 채워 보이게 한다
        if let sub = item.submenu {
            sub.delegate?.menuNeedsUpdate?(sub)
            sub.update()
            for child in sub.items { dump(child, depth: depth + 1) }
        }
    }
}
#endif
