// rhwp-studio의 데스크톱 연동 규약(window.rhwpDesktopHost, DESKTOP_HOST.md v1)을 Swift에서 구현한다.
// 앱 → 에디터: request(load.*, export*, saved, release, theme)
// 에디터 → 앱: event(ready/changed/failed), command(open/save/saveAs)
import Foundation
import WebKit

enum BridgeError: LocalizedError {
    case studio(String)
    case notReady
    case malformed

    var errorDescription: String? {
        switch self {
        case .studio(let message): return message
        case .notReady: return "편집기가 아직 준비되지 않았어요. 잠시 후 다시 시도해 주세요."
        case .malformed: return "편집기와 주고받은 데이터가 올바르지 않아요."
        }
    }
}

/// 에디터가 알려 주는 문서 상태
struct StudioState {
    var dirty: Bool
    var canNativeSave: Bool
    var documentEpoch: Int
    var changeSeq: Int

    init?(_ value: Any?) {
        guard let v = value as? [String: Any],
              let epoch = v["documentEpoch"] as? Int, let seq = v["changeSeq"] as? Int else { return nil }
        dirty = v["dirty"] as? Bool ?? false
        canNativeSave = v["canNativeSave"] as? Bool ?? true
        documentEpoch = epoch
        changeSeq = seq
    }
}

struct ExportedDocument {
    let data: Data
    let documentEpoch: Int
    let changeSeq: Int
}

@MainActor
final class StudioBridge: NSObject, WKScriptMessageHandler {
    static let handlerName = "rhwp"
    /// 에디터 규약의 조각 크기 (768 KiB, 3의 배수라 Base64 패딩 없음)
    static let chunkBytes = 768 * 1024

    /// 페이지 스크립트보다 먼저 설치되는 호스트 객체
    static let userScript = """
    (() => {
      const listeners = new Set();
      window.rhwpDesktopHost = Object.freeze({
        version: 1,
        postMessage(message) { window.webkit.messageHandlers.\(handlerName).postMessage(JSON.stringify(message)); },
        subscribe(listener) { listeners.add(listener); return () => listeners.delete(listener); },
      });
      Object.defineProperty(window, '__rhwpHostDeliver', {
        value(json) {
          const message = JSON.parse(json);
          for (const listener of listeners) { try { listener(message); } catch (e) { console.error(e); } }
        },
      });
    })();
    """

    weak var webView: WKWebView?
    var onStateChange: ((StudioState) -> Void)?
    var onCommand: ((_ command: String) async -> String)?
    var onFailed: (() -> Void)?

    private(set) var isReady = false
    private var nextId = 0
    private var pending: [String: CheckedContinuation<[String: Any], Error>] = [:]
    private var readyWaiters: [CheckedContinuation<Void, Never>] = []

    // MARK: 에디터 → 앱

    nonisolated func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        MainActor.assumeIsolated {
            guard message.frameInfo.isMainFrame,
                  message.frameInfo.securityOrigin.protocol == StudioSchemeHandler.scheme,
                  let json = message.body as? String,
                  let object = try? JSONSerialization.jsonObject(with: Data(json.utf8)),
                  let msg = object as? [String: Any], msg["version"] as? Int == 1
            else { return }
            switch msg["kind"] as? String {
            case "event": handleEvent(msg)
            case "response": handleResponse(msg)
            case "command": handleCommand(msg)
            default: break
            }
        }
    }

    private func handleEvent(_ msg: [String: Any]) {
        switch msg["event"] as? String {
        case "ready":
            isReady = true
            readyWaiters.forEach { $0.resume() }
            readyWaiters.removeAll()
            StudioState(msg["value"]).map { onStateChange?($0) }
        case "changed":
            StudioState(msg["value"]).map { onStateChange?($0) }
        case "failed":
            onFailed?()
        default:
            break
        }
    }

    private func handleResponse(_ msg: [String: Any]) {
        guard let id = msg["id"] as? String, let continuation = pending.removeValue(forKey: id) else { return }
        if msg["ok"] as? Bool == true {
            continuation.resume(returning: msg["result"] as? [String: Any] ?? [:])
        } else {
            continuation.resume(throwing: BridgeError.studio(msg["error"] as? String ?? "편집기 오류"))
        }
    }

    private func handleCommand(_ msg: [String: Any]) {
        guard let id = msg["id"] as? Int, let command = msg["command"] as? String else { return }
        Task {
            let result = await onCommand?(command) ?? "failed"
            send(["version": 1, "kind": "commandResult", "id": id, "ok": true, "result": result])
        }
    }

    // MARK: 앱 → 에디터

    func waitUntilReady() async {
        if isReady { return }
        await withCheckedContinuation { readyWaiters.append($0) }
    }

    @discardableResult
    func request(_ method: String, _ params: [String: Any] = [:]) async throws -> [String: Any] {
        guard isReady else { throw BridgeError.notReady }
        nextId += 1
        let id = "host-\(nextId)"
        return try await withCheckedThrowingContinuation { continuation in
            pending[id] = continuation
            send(["version": 1, "kind": "request", "id": id, "method": method, "params": params])
        }
    }

    /// 문서 바이트를 조각으로 나눠 에디터에 연다.
    func loadDocument(_ data: Data, fileName: String) async throws {
        do {
            try await request("load.begin", ["fileName": fileName, "byteLength": data.count])
            var offset = 0
            while offset < data.count {
                let end = min(offset + Self.chunkBytes, data.count)
                let chunk = data.subdata(in: offset..<end).base64EncodedString()
                try await request("load.chunk", ["offset": offset, "bytes": chunk])
                offset = end
            }
            try await request("load.commit")
        } catch {
            try? await request("release")
            throw error
        }
    }

    /// 에디터에서 저장 바이트를 받아 온다. 끝나면 반드시 saved 또는 release를 불러야 한다.
    func exportDocument(format: String) async throws -> ExportedDocument {
        do {
            let info = try await request("export", ["format": format])
            guard let length = info["byteLength"] as? Int,
                  let epoch = info["documentEpoch"] as? Int, let seq = info["changeSeq"] as? Int
            else { throw BridgeError.malformed }
            var data = Data(capacity: length)
            while data.count < length {
                let count = min(Self.chunkBytes, length - data.count)
                let part = try await request("export.chunk", ["offset": data.count, "count": count])
                guard let b64 = part["bytes"] as? String, let bytes = Data(base64Encoded: b64),
                      bytes.count == count else { throw BridgeError.malformed }
                data.append(bytes)
            }
            return ExportedDocument(data: data, documentEpoch: epoch, changeSeq: seq)
        } catch {
            try? await request("release")
            throw error
        }
    }

    func markSaved(fileName: String, _ doc: ExportedDocument) async throws {
        try await request("saved", ["fileName": fileName, "documentEpoch": doc.documentEpoch, "changeSeq": doc.changeSeq])
    }

    func release() async {
        _ = try? await request("release")
    }

    private func send(_ message: [String: Any]) {
        guard let webView,
              let data = try? JSONSerialization.data(withJSONObject: message),
              let json = String(data: data, encoding: .utf8) else { return }
        webView.callAsyncJavaScript("window.__rhwpHostDeliver(m)", arguments: ["m": json], in: nil, in: .page) { _ in }
    }
}

/// WKUserContentController가 핸들러를 강하게 잡아 생기는 순환 참조를 끊는다.
final class WeakScriptHandler: NSObject, WKScriptMessageHandler {
    weak var target: WKScriptMessageHandler?
    init(_ target: WKScriptMessageHandler) { self.target = target }

    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        target?.userContentController(controller, didReceive: message)
    }
}
