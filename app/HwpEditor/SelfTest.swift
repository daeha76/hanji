// 화면 조작 없이 실제 앱 경로(에디터 로딩 → 문서 불러오기 → 저장 바이트 받기 → 코어 검증 → 쓰기)를
// 끝까지 돌려 보는 자동 점검 모드.
//   HwpEditor --selftest <입력.hwp|hwpx> <출력 경로>
// 결과는 표준 출력에 한 줄씩 남기고, 성공 0 / 실패 1로 종료한다.
import AppKit
import HwpKit

@MainActor
enum SelfTest {
    static var arguments: (input: URL, output: URL)? {
        let args = CommandLine.arguments
        guard let i = args.firstIndex(of: "--selftest"), args.count > i + 2 else { return nil }
        return (URL(fileURLWithPath: args[i + 1]), URL(fileURLWithPath: args[i + 2]))
    }

    private static var controller: EditorWindowController?

    static func run(input: URL, output: URL) {
        Task { @MainActor in
            let start = Date()
            func log(_ message: String) {
                print(String(format: "[selftest %.2fs] ", Date().timeIntervalSince(start)) + message)
                fflush(stdout)
            }
            do {
                let data = try Data(contentsOf: input)
                guard let type = DocType.sniff(data) else { throw SaveIssue.notHwp }
                let controller = EditorWindowController()
                Self.controller = controller
                controller.window?.orderFront(nil)
                try await withTimeout(30) { await controller.bridge.waitUntilReady() }
                log("에디터 준비 완료")
                try await controller.bridge.loadDocument(data, fileName: input.lastPathComponent)
                log("문서 불러오기 완료 (\(data.count) bytes)")
                let exported = try await controller.bridge.exportDocument(format: DocType.studioFormat(type))
                log("저장 바이트 수신 (\(exported.data.count) bytes)")
                try HwpCheck.verify(exported.data, as: DocType.kitFormat(type))
                log("코어 검증 통과")
                try exported.data.write(to: output, options: .atomic)
                try await controller.bridge.markSaved(fileName: output.lastPathComponent, exported)
                let original = try HwpDocument(data: data).pageCount
                let saved = try HwpDocument(data: exported.data).pageCount
                log("쪽수 원본 \(original) / 저장본 \(saved)")
                log(original == saved ? "PASS" : "FAIL 쪽수 불일치")
                exit(original == saved ? 0 : 1)
            } catch {
                log("FAIL \(error.localizedDescription)")
                exit(1)
            }
        }
    }

    private struct TimedOut: LocalizedError {
        var errorDescription: String? { "시간 초과" }
    }

    private static func withTimeout(_ seconds: Double, _ work: @escaping @MainActor () async -> Void) async throws {
        try await withThrowingTaskGroup(of: Void.self) { group in
            group.addTask { await work() }
            group.addTask {
                try await Task.sleep(for: .seconds(seconds))
                throw TimedOut()
            }
            try await group.next()
            group.cancelAll()
        }
    }
}
