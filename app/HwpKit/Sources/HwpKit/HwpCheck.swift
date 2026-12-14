// 웹 에디터가 만든 저장 바이트를 디스크에 쓰기 전에 검사한다.
// 비유: 택배를 보내기 전에 상자를 한 번 열어 내용물이 깨지지 않았는지 보는 검수대.
import CHwpCore
import Foundation

public enum HwpCheck {
    /// 형식 서명·다시 열기·재저장 안정성을 검사한다. 실패하면 사유와 함께 throw.
    /// `format`은 `.hwp` 또는 `.hwpx` (`.source`는 허용하지 않음).
    public static func verify(_ data: Data, as format: HwpFormat) throws {
        let code = data.withUnsafeBytes { raw -> Int32 in
            guard let base = raw.bindMemory(to: UInt8.self).baseAddress else { return 1 }
            return hwp_check_bytes(base, raw.count, format.rawValue)
        }
        guard code == 0 else {
            throw HwpError.saveFailed(SaveFailure(rawValue: code) ?? .internalError)
        }
    }
}
