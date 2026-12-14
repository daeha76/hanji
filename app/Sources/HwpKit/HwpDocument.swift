// 비유: Rust 코어가 금고라면, 이 클래스는 금고 열쇠를 쥔 관리인이다.
// 핸들 수명(open/close)과 메모리 해제(*_free)를 Swift 쪽에서 책임진다.
import CHwpCore
import Foundation

public enum HwpFormat: Int32, Sendable {
    case source = 0, hwp = 1, hwpx = 2
}

/// 저장 실패 사유 — 어떤 경우든 원본 파일은 건드리지 않은 상태다.
public enum SaveFailure: Int32, Sendable {
    case argument = 1      // 잘못된 호출
    case serialize = 2     // 엔진이 파일을 만들지 못함
    case reopen = 3        // 만든 파일을 다시 열 수 없음(손상 의심)
    case mismatch = 4      // 다시 연 내용이 편집 중 문서와 다름
    case internalError = 5 // 엔진 내부 오류(panic)
}

public enum HwpError: Error, Equatable {
    case openFailed
    case renderFailed(page: UInt32)
    case saveFailed(SaveFailure)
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
        var err: Int32 = 0
        guard let p = hwp_save_verified(handle, format.rawValue, &len, &err) else {
            throw HwpError.saveFailed(SaveFailure(rawValue: err) ?? .internalError)
        }
        defer { hwp_bytes_free(p, len) }
        return Data(bytes: p, count: len)
    }
}
