import Foundation
import Testing
@testable import HwpKit

private func fixture(_ name: String) throws -> Data {
    let url = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("../core/tests/fixtures/\(name)").standardizedFileURL
    return try Data(contentsOf: url)
}

@Test(arguments: ["blank.hwp", "merging-cell.hwp", "sample1.hwpx", "Table.hwpx"])
func 열기_렌더_검증저장(name: String) throws {
    let doc = try HwpDocument(data: fixture(name))
    #expect(doc.pageCount >= 1)
    #expect(try doc.pageSVG(0).contains("<svg"))
    let saved = try doc.saveVerified()
    #expect(try HwpDocument(data: saved).pageCount == doc.pageCount)
}

@Test func 잘못된_데이터는_열기_실패() {
    #expect(throws: HwpError.openFailed) { try HwpDocument(data: Data("hello".utf8)) }
    #expect(throws: HwpError.openFailed) { try HwpDocument(data: Data()) }
}

@Test func 저장바이트_검사() throws {
    try HwpCheck.verify(fixture("sample1.hwpx"), as: .hwpx)
    #expect(throws: HwpError.saveFailed(.reopen)) { try HwpCheck.verify(fixture("blank.hwp"), as: .hwpx) }
    #expect(throws: HwpError.saveFailed(.argument)) { try HwpCheck.verify(Data(), as: .hwp) }
}
