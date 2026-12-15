import AppKit

/// 앱 끄기(⌘Q) 멈춤 방지.
/// 고친 문서가 있으면 AppKit 은 끄는 도중 특수 대기 상태에서 자동 저장을 기다리는데,
/// 그 상태에선 편집기에서 내용을 받아 오는 비동기 작업이 돌지 못해 앱이 멈췄다.
/// 그래서 끄기 전에 평소 상태에서 먼저 저장을 끝내고, 그다음 끈다.
extension AppDelegate {
    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        let docs = NSDocumentController.shared.documents.compactMap { $0 as? HwpFileDocument }
            .filter { $0.isDocumentEdited || $0.isBusySaving }
        #if DEBUG
        DiagLog.write("[freeze] 끄기 요청: 고친/저장 중 문서 \(docs.count)개 (전체 \(NSDocumentController.shared.documents.count))")
        #endif
        guard !docs.isEmpty else { return .terminateNow }
        Task { @MainActor in
            for doc in docs {
                if doc.isDocumentEdited {
                    let error: Error? = await withCheckedContinuation { c in
                        doc.autosave(withImplicitCancellability: false) { c.resume(returning: $0) }
                    }
                    if let error {
                        // 저장하지 못한 채 끄면 내용을 잃는다: 끄기를 멈추고 알린다
                        NSApp.reply(toApplicationShouldTerminate: false)
                        doc.presentError(error)
                        return
                    }
                }
                await withCheckedContinuation { c in doc.whenIdle { c.resume() } }
            }
            #if DEBUG
            DiagLog.write("[freeze] 끄기 전 저장 끝")
            #endif
            NSApp.reply(toApplicationShouldTerminate: true)
        }
        return .terminateLater
    }
}
