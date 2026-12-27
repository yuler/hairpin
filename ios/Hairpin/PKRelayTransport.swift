import Foundation

/// Cross-network 1v1 WebSocket binary relay transport (`wss://relay.hairpin.yuler.dev/ws`).
@MainActor
final class PKRelayTransport {
    private struct ControlMessage: Decodable {
        let type: String
        let room: String?
        let code: String?
    }

    var onRoomCreated: ((String) -> Void)?
    var onPaired: ((String) -> Void)?
    var onPacket: ((Data) -> Void)?
    var onPeerLeft: (() -> Void)?
    var onError: ((String) -> Void)?

    private var session: URLSession?
    private var task: URLSessionWebSocketTask?
    private var receiveTask: Task<Void, Never>?
    private var isClosed = false

    func connect(role: String, roomCode: String) {
        close()
        guard let url = PKRelayConfig.websocketURL(role: role, roomCode: roomCode) else {
            onError?("invalid_url")
            return
        }
        isClosed = false
        let config = URLSessionConfiguration.default
        config.waitsForConnectivity = false
        config.timeoutIntervalForRequest = 10
        let session = URLSession(configuration: config)
        let wsTask = session.webSocketTask(with: url)
        self.session = session
        self.task = wsTask
        wsTask.resume()

        receiveTask = Task { [weak self] in
            await self?.receiveLoop(wsTask)
        }
    }

    func send(_ data: Data) {
        guard !isClosed, let task else { return }
        task.send(.data(data)) { _ in }
    }

    func close() {
        isClosed = true
        receiveTask?.cancel()
        receiveTask = nil
        task?.cancel(with: .normalClosure, reason: nil)
        task = nil
        session?.invalidateAndCancel()
        session = nil
    }

    private func receiveLoop(_ wsTask: URLSessionWebSocketTask) async {
        while !Task.isCancelled && !isClosed {
            do {
                let message = try await wsTask.receive()
                guard !Task.isCancelled && !isClosed else { break }
                switch message {
                case .data(let data):
                    onPacket?(data)
                case .string(let text):
                    handleControlText(text)
                @unknown default:
                    break
                }
            } catch {
                guard !Task.isCancelled && !isClosed else { break }
                onError?(error.localizedDescription)
                break
            }
        }
    }

    private func handleControlText(_ text: String) {
        guard let raw = text.data(using: .utf8),
              let msg = try? JSONDecoder().decode(ControlMessage.self, from: raw)
        else {
            return
        }
        switch msg.type {
        case "created":
            if let room = msg.room {
                onRoomCreated?(room)
            }
        case "paired":
            onPaired?(msg.room ?? "")
        case "peer_left":
            onPeerLeft?()
        case "error":
            onError?(msg.code ?? "relay_error")
        default:
            break
        }
    }
}
