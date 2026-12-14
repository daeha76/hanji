// 원본 보호 (plan D3): 기존 파일을 처음 덮어쓰기 직전에 `이름.orig.확장자` 사본을 한 번 만든다.
// 이후 변경 이력은 macOS 버전 기록(파일 > 복귀)에 남는다. 설정 키로 끌 수 있다.
import Foundation

enum OrigBackup {
    static let defaultsKey = "CreateOrigBackup"

    static func backupURL(for url: URL) -> URL {
        let ext = url.pathExtension
        return url.deletingPathExtension().appendingPathExtension("orig").appendingPathExtension(ext)
    }

    static func ensure(for url: URL, defaults: UserDefaults = .standard, fileManager: FileManager = .default) throws {
        guard defaults.object(forKey: defaultsKey) as? Bool ?? true else { return }
        let backup = backupURL(for: url)
        guard fileManager.fileExists(atPath: url.path), !fileManager.fileExists(atPath: backup.path) else { return }
        try fileManager.copyItem(at: url, to: backup)
    }
}
