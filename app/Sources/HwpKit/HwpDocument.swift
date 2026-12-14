// 비유: Rust 코어가 금고라면, 이 클래스는 금고 열쇠를 쥔 관리인이다.
// 핸들 수명(open/close)과 메모리 해제(*_free)를 Swift 쪽에서 책임진다.
import CHwpCore
import Foundation

public enum HwpFormat: Int32, Sendable {
    case source = 0, hwp = 1, hwpx = 2
}

public enum HwpError: Error, Equatable {
    case openFailed
    case renderFailed(page: UInt32)
    case saveVerificationFailed
}

public final class HwpDocument {
    private let handle: OpaquePointer

    public init(data: Data) throws {
        let h = data.withUnsafeBytes { raw -> OpaquePointer? in
            guard let base = raw.bindMemory(to: UInt8.self).baseAddress else { return nil }
            return hwp_open(base, raw.count)
        }
        guard let h else { throw HwpError.openFailed }
        handle = h
    }

    deinit { hwp_close(handle) }

    public var pageCount: Int { Int(hwp_page_count(handle)) }

    public func pageSVG(_ page: UInt32) throws -> String {
        guard let c = hwp_render_page_svg(handle, page) else { throw HwpError.renderFailed(page: page) }
        defer { hwp_string_free(c) }
        return String(cString: c)
    }

    /// 직렬화 → 다시 열기 → 비교를 통과한 바이트만 돌려준다.
    /// 호출 측(NSDocument)은 임시 파일에 쓰고 원자적으로 교체해야 한다.
    public func saveVerified(as format: HwpFormat = .source) throws -> Data {
        var len = 0
        guard let p = hwp_save_verified(handle, format.rawValue, &len) else {
            throw HwpError.saveVerificationFailed
        }
        defer { hwp_bytes_free(p, len) }
        return Data(bytes: p, count: len)
    }
}
