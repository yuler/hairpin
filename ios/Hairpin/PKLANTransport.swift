import Foundation
import Network

/// Low-latency LAN & Peer-to-Peer Wi-Fi (AWDL) transport using Apple `Network.framework`.
/// Advertises and browses `_hairpin._udp` via Bonjour with `includePeerToPeer = true`.
@MainActor
final class PKLANTransport {
    static let serviceType = "_hairpin._udp"

    var onConnected: (() -> Void)?
    var onPacket: ((Data) -> Void)?
    var onDisconnected: ((String?) -> Void)?
    var onNearbyRoomsChanged: (([PKNearbyRoom]) -> Void)?

    private let queue = DispatchQueue(label: "dev.yuler.hairpin.pk.lan", qos: .userInteractive)
    private var listener: NWListener?
    private var browser: NWBrowser?
    private var connection: NWConnection?
    private var didNotifyConnected = false

    private static func makeUDPParameters() -> NWParameters {
        let params = NWParameters.udp
        params.includePeerToPeer = true
        params.serviceClass = .interactiveVideo
        return params
    }

    // MARK: - Host Advertising

    func startHosting(roomCode: String, hostName: String) {
        stopSession()
        do {
            let listener = try NWListener(using: Self.makeUDPParameters())
            var txt = NWTXTRecord()
            txt["code"] = roomCode
            txt["host"] = String(hostName.prefix(24))
            listener.service = NWListener.Service(
                name: "HP-\(roomCode)",
                type: Self.serviceType,
                domain: nil,
                txtRecord: txt
            )
            listener.newConnectionHandler = { [weak self] incoming in
                Task { @MainActor [weak self] in
                    self?.acceptConnection(incoming)
                }
            }
            listener.stateUpdateHandler = { [weak self] state in
                if case .failed(let err) = state {
                    Task { @MainActor [weak self] in
                        self?.onDisconnected?(err.localizedDescription)
                    }
                }
            }
            self.listener = listener
            listener.start(queue: queue)
        } catch {
            onDisconnected?(error.localizedDescription)
        }
    }

    // MARK: - Guest Browsing & Direct Connect

    func startBrowsing() {
        stopBrowsing()
        let descriptor = NWBrowser.Descriptor.bonjourWithTXTRecord(type: Self.serviceType, domain: nil)
        let browser = NWBrowser(for: descriptor, using: Self.makeUDPParameters())
        browser.browseResultsChangedHandler = { [weak self] results, _ in
            let rooms = results.compactMap { result -> PKNearbyRoom? in
                guard case let .service(name, _, _, _) = result.endpoint else { return nil }
                var code = ""
                var host = ""
                if case let .bonjour(txt) = result.metadata {
                    code = txt["code"] ?? ""
                    host = txt["host"] ?? ""
                }
                if code.isEmpty, name.hasPrefix("HP-") {
                    code = String(name.dropFirst(3))
                }
                guard code.count == 4, code.allSatisfy(\.isNumber) else { return nil }
                return PKNearbyRoom(
                    id: "\(name)-\(code)",
                    roomCode: code,
                    hostName: host.isEmpty ? "Host" : host,
                    endpoint: result.endpoint
                )
            }
            .sorted { $0.roomCode < $1.roomCode }
            Task { @MainActor [weak self] in
                self?.onNearbyRoomsChanged?(rooms)
            }
        }
        self.browser = browser
        browser.start(queue: queue)
    }

    func stopBrowsing() {
        browser?.cancel()
        browser = nil
    }

    func connect(to endpoint: NWEndpoint) {
        stopSession()
        let conn = NWConnection(to: endpoint, using: Self.makeUDPParameters())
        attachConnection(conn)
    }

    // MARK: - Send & Teardown

    func send(_ data: Data) {
        guard let connection else { return }
        connection.send(content: data, completion: .contentProcessed { _ in })
    }

    func stopSession() {
        didNotifyConnected = false
        listener?.cancel()
        listener = nil
        connection?.cancel()
        connection = nil
    }

    func stopAll() {
        stopSession()
        stopBrowsing()
    }

    // MARK: - Private Connection Pump

    private func acceptConnection(_ incoming: NWConnection) {
        guard connection == nil else {
            incoming.cancel()
            return
        }
        // Stop advertising once a peer attaches so no third peer connects.
        listener?.cancel()
        listener = nil
        attachConnection(incoming)
    }

    private func attachConnection(_ conn: NWConnection) {
        connection = conn
        conn.stateUpdateHandler = { [weak self] state in
            Task { @MainActor [weak self] in
                guard let self, self.connection === conn else { return }
                switch state {
                case .ready:
                    if !self.didNotifyConnected {
                        self.didNotifyConnected = true
                        self.onConnected?()
                    }
                case .failed(let error):
                    self.onDisconnected?(error.localizedDescription)
                case .cancelled:
                    break
                default:
                    break
                }
            }
        }
        conn.start(queue: queue)
        receiveNext(on: conn)
    }

    private func receiveNext(on conn: NWConnection) {
        conn.receiveMessage { [weak self] content, _, _, error in
            if let data = content, !data.isEmpty {
                Task { @MainActor [weak self] in
                    guard let self, self.connection === conn else { return }
                    if !self.didNotifyConnected {
                        self.didNotifyConnected = true
                        self.onConnected?()
                    }
                    self.onPacket?(data)
                }
            }
            if let error {
                Task { @MainActor [weak self] in
                    guard let self, self.connection === conn else { return }
                    self.onDisconnected?(error.localizedDescription)
                }
                return
            }
            Task { @MainActor [weak self] in
                guard let self, self.connection === conn else { return }
                self.receiveNext(on: conn)
            }
        }
    }
}
