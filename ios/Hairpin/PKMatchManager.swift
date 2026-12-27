import Foundation
import HairpinKit
import Observation

/// Unified dual-transport (LAN Bonjour/AWDL + WSS Relay) 1v1 PK room & match coordinator.
/// Zero Game Center dependency: uses editable local display name and Host-Authoritative sync.
@MainActor
@Observable
final class PKMatchManager {
    enum MatchPhase: Equatable {
        case idle
        case searching(roomCode: String)
        case connecting
        case handshaking(opponentName: String)
        case lobbyReady(PKMatchLaunchConfig)
        case readyToRace(PKMatchLaunchConfig)
        case versionMismatch(local: UInt16, remote: UInt16)
        case failed(message: String)
    }

    private(set) var log = PKMatchLog()
    private(set) var searchStarted: Date?
    var phase: MatchPhase = .idle
    private(set) var activeRoomCode: String = ""
    private(set) var activeTransportKind: PKTransportKind?
    private(set) var nearbyRooms: [PKNearbyRoom] = []
    var currentRttMs: Double?
    var connectionQuality: PKConnectionQuality = .good
    var isDisconnectProtectionActive: Bool = false
    var isOpponentDisconnected: Bool = false
    var localRematchReady: Bool = false
    var remoteRematchReady: Bool = false
    private(set) var localDisplayName: String = PKPlayerIdentityStore.loadDisplayName()
    /// RTT-compensated countdown duration (ms) applied when entering `PKRaceView`.
    var launchCountdownMs: Int = 2250

    // Active race callbacks wired by PKRaceView.
    var onStateSnapshot: ((PKStateSnapshotPacket) -> Void)?
    var onGuestInput: ((PKGuestInputPacket) -> Void)?
    var onFinalResult: ((PKMatchResult) -> Void)?
    var onOpponentForfeit: (() -> Void)?
    var onRematchStart: ((PKMatchLaunchConfig) -> Void)?

    private let lan = PKLANTransport()
    private let relay = PKRelayTransport()

    // Handshake, packet dispatch, and heartbeat live in PKMatchManager+Sync.swift.
    var activeConfig: PKMatchLaunchConfig?
    var localSlot: PKPlayerSlot = .host
    var opponentDisplayName: String = ""
    var preferredWinMode: PKWinMode = .driftScore30s
    var preferredStageSlot: TrackSlot = .daily(DailySeed.forDate(.now))
    var localControlMode: PhoneControlMode = .touch
    var opponentControlMode: PhoneControlMode = .touch
    var localHandshake: PKHandshakePacket?

    var handshakeRetryTask: Task<Void, Never>?
    var startRaceRetryTask: Task<Void, Never>?
    private var searchTimeoutTask: Task<Void, Never>?
    /// True while a guest joined by room code is waiting on the relay and has not paired yet,
    /// so a LAN advertisement of the same room code can still take over.
    private var guestCodeJoinAwaitingRelay = false
    private var guestLANFallbackStarted = false
    var pingTask: Task<Void, Never>?
    var pingSequence: UInt32 = 0
    var lastPacketReceivedAt: Date?
    var disconnectProtectedSince: Date?

    private static let hostSearchTimeoutSeconds: Int = 300
    private static let joinSearchTimeoutSeconds: Int = 15
    static let pauseSilenceThresholdSeconds: Double = 1.5
    static let forfeitSilenceThresholdSeconds: Double = 4.5
    static let baseCountdownMs: Int = 2250

    var isSearching: Bool {
        if case .searching = phase { return true }
        return false
    }

    var isMatching: Bool {
        switch phase {
        case .searching, .connecting, .handshaking: return true
        default: return false
        }
    }

    init() {
        wireTransportCallbacks()
    }

    func record(_ event: String, error: (any Error)? = nil) {
        guard PKDiagnostics.isEnabled else { return }
        log.record(event, error: error)
    }

    func updateLocalDisplayName(_ raw: String) {
        localDisplayName = PKPlayerIdentityStore.saveDisplayName(raw)
    }

    // MARK: - Nearby LAN Discovery

    func startBrowsingNearby() {
        lan.startBrowsing()
    }

    func stopBrowsingNearby() {
        lan.stopBrowsing()
        nearbyRooms = []
    }

    // MARK: - Unified Room Creation (LAN + Relay simultaneously)

    func startHostRoom(
        roomCode: String,
        winMode: PKWinMode,
        stageSlot: TrackSlot,
        localControlMode: PhoneControlMode
    ) {
        guard let normalized = PKRoomCode.normalize(roomCode) else {
            phase = .failed(message: String(localized: "pk_error_invalid_code"))
            return
        }
        cancelOrLeaveMatch(sendForfeit: false, reason: "restart")

        activeRoomCode = normalized
        localSlot = .host
        preferredWinMode = winMode
        preferredStageSlot = stageSlot
        self.localControlMode = localControlMode
        phase = .searching(roomCode: normalized)
        searchStarted = .now
        record("host \(normalized) LAN+Relay")

        lan.startHosting(roomCode: normalized, hostName: localDisplayName)
        relay.connect(role: "host", roomCode: normalized)
        startSearchTimeout(seconds: Self.hostSearchTimeoutSeconds, message: String(localized: "pk_search_timeout"))
    }

    // MARK: - Unified Join (Prefer LAN if discovered, else Relay)

    func joinNearbyRoom(
        _ room: PKNearbyRoom,
        winMode: PKWinMode,
        stageSlot: TrackSlot,
        localControlMode: PhoneControlMode
    ) {
        cancelOrLeaveMatch(sendForfeit: false, reason: "restart")
        activeRoomCode = room.roomCode
        localSlot = .guest
        preferredWinMode = winMode
        preferredStageSlot = stageSlot
        self.localControlMode = localControlMode
        phase = .connecting
        searchStarted = .now
        record("join LAN direct \(room.roomCode) (\(room.hostName))")

        lan.connect(to: room.endpoint)
        startSearchTimeout(seconds: Self.joinSearchTimeoutSeconds, message: String(localized: "pk_join_search_timeout"))
    }

    func joinByRoomCode(
        _ rawCode: String,
        winMode: PKWinMode,
        stageSlot: TrackSlot,
        localControlMode: PhoneControlMode
    ) {
        guard let normalized = PKRoomCode.normalize(rawCode) else {
            phase = .failed(message: String(localized: "pk_error_invalid_code"))
            return
        }
        // Prefer direct LAN if this room code is already visible nearby.
        if let localMatch = nearbyRooms.first(where: { $0.roomCode == normalized }) {
            joinNearbyRoom(
                localMatch,
                winMode: winMode,
                stageSlot: stageSlot,
                localControlMode: localControlMode
            )
            return
        }

        cancelOrLeaveMatch(sendForfeit: false, reason: "restart")
        activeRoomCode = normalized
        localSlot = .guest
        preferredWinMode = winMode
        preferredStageSlot = stageSlot
        self.localControlMode = localControlMode
        phase = .searching(roomCode: normalized)
        searchStarted = .now
        record("join Relay \(normalized)")

        // Bonjour results usually arrive after an invite-link join starts, so keep browsing and
        // switch to LAN if the same room code shows up before the relay pairs.
        guestCodeJoinAwaitingRelay = true
        guestLANFallbackStarted = false
        lan.startBrowsing()
        relay.connect(role: "guest", roomCode: normalized)
        startSearchTimeout(seconds: Self.joinSearchTimeoutSeconds, message: String(localized: "pk_join_search_timeout"))
    }

    /// Connects over LAN when a guest's pending room-code join sees the same room advertised nearby.
    private func connectDiscoveredLANForPendingCodeJoin() {
        guard guestCodeJoinAwaitingRelay, !guestLANFallbackStarted,
              localSlot == .guest, activeTransportKind == nil,
              case .searching = phase,
              let room = nearbyRooms.first(where: { $0.roomCode == activeRoomCode })
        else { return }
        guestLANFallbackStarted = true
        record("join LAN fallback \(room.roomCode) (\(room.hostName))")
        lan.connect(to: room.endpoint)
    }

    // MARK: - Packet Transport

    func send(_ packet: PKPacket) {
        guard let kind = activeTransportKind else { return }
        let payload = packet.encode()
        switch kind {
        case .lan:
            lan.send(payload)
        case .relay:
            relay.send(payload)
        }
    }

    // MARK: - Synchronized Launch, Rematch & Teardown

    /// Host taps launch: sends `.startRace` until Guest replies `.startAck`, then enters race
    /// with an RTT/2-compensated countdown so both devices hit GO together.
    func launchRaceFromLobby() {
        guard case .lobbyReady(let config) = phase, config.localSlot == .host else { return }
        startRaceRetryTask?.cancel()
        send(.startRace)
        startRaceRetryTask = Task { [weak self] in
            for _ in 0..<8 {
                try? await Task.sleep(for: .milliseconds(250))
                guard !Task.isCancelled, let self else { return }
                guard case .lobbyReady = self.phase else { return }
                self.send(.startRace)
            }
            guard !Task.isCancelled, let self, case .lobbyReady(let cfg) = self.phase else { return }
            self.launchCountdownMs = Self.baseCountdownMs
            self.phase = .readyToRace(cfg)
        }
    }

    /// Marks the local player ready for a rematch. Calling it again while waiting for the
    /// opponent resends the request, so a lost rematchRequest on LAN can be retried by tapping again.
    func requestRematch() {
        guard activeTransportKind != nil, !isOpponentDisconnected else { return }
        localRematchReady = true
        send(.rematchRequest(ready: true))
        triggerRematchIfBothReady()
    }

    func recordLifecycle(_ event: String) {
        guard isMatching else { return }
        record(event)
    }

    func cancelOrLeaveMatch(sendForfeit: Bool, reason: String = "leave") {
        if sendForfeit, activeTransportKind != nil {
            send(.forfeit)
        }
        // Mirror the old Game Center diagnostics: only a pending search/connection is logged,
        // so idle teardown (e.g. leaving the lobby after a failure) stays quiet.
        if isMatching {
            record("cancel search \(reason)")
        }
        handshakeRetryTask?.cancel()
        handshakeRetryTask = nil
        startRaceRetryTask?.cancel()
        startRaceRetryTask = nil
        searchTimeoutTask?.cancel()
        searchTimeoutTask = nil
        guestCodeJoinAwaitingRelay = false
        guestLANFallbackStarted = false
        pingTask?.cancel()
        pingTask = nil

        lan.stopSession()
        relay.close()

        activeTransportKind = nil
        activeConfig = nil
        localHandshake = nil
        opponentDisplayName = ""
        currentRttMs = nil
        connectionQuality = .good
        isDisconnectProtectionActive = false
        isOpponentDisconnected = false
        localRematchReady = false
        remoteRematchReady = false
        lastPacketReceivedAt = nil
        disconnectProtectedSince = nil
        launchCountdownMs = Self.baseCountdownMs
        phase = .idle
    }

    func resetErrorState() {
        if case .versionMismatch = phase { phase = .idle }
        else if case .failed = phase { phase = .idle }
    }

    // MARK: - Transport Wiring

    private func wireTransportCallbacks() {
        lan.onNearbyRoomsChanged = { [weak self] rooms in
            self?.nearbyRooms = rooms
            self?.connectDiscoveredLANForPendingCodeJoin()
        }
        lan.onConnected = { [weak self] in
            self?.activateTransport(.lan)
        }
        lan.onPacket = { [weak self] data in
            guard let self, self.activeTransportKind == .lan, let packet = PKPacket.decode(data) else { return }
            self.handleIncomingPacket(packet)
        }
        lan.onDisconnected = { [weak self] reason in
            guard let self, self.activeTransportKind == .lan else { return }
            self.handleTransportDisconnect(reason: reason)
        }

        relay.onRoomCreated = { [weak self] assignedRoom in
            guard let self, self.localSlot == .host, self.activeTransportKind == nil else { return }
            if assignedRoom != self.activeRoomCode {
                self.activeRoomCode = assignedRoom
                self.phase = .searching(roomCode: assignedRoom)
                // Keep LAN advertisement aligned with the server-assigned room code.
                self.lan.startHosting(roomCode: assignedRoom, hostName: self.localDisplayName)
            }
            self.record("relay room created \(assignedRoom)")
        }
        relay.onPaired = { [weak self] _ in
            self?.activateTransport(.relay)
        }
        relay.onPacket = { [weak self] data in
            guard let self, self.activeTransportKind == .relay, let packet = PKPacket.decode(data) else { return }
            self.handleIncomingPacket(packet)
        }
        relay.onPeerLeft = { [weak self] in
            guard let self, self.activeTransportKind == .relay else { return }
            self.handleTransportDisconnect(reason: nil)
        }
        relay.onError = { [weak self] code in
            guard let self else { return }
            // Ignore relay error while Host is still listening on LAN (e.g., offline LAN play!).
            if self.localSlot == .host && self.activeTransportKind == nil {
                self.record("relay offline (LAN stays active): \(code)")
                return
            }
            // Guest code join before pairing: the relay may be unreachable while the host is on LAN.
            // Keep waiting for LAN discovery (or the relay) until the join timeout instead of failing.
            if self.guestCodeJoinAwaitingRelay && self.activeTransportKind == nil {
                self.record("relay unavailable, waiting for LAN discovery: \(code)")
                self.connectDiscoveredLANForPendingCodeJoin()
                return
            }
            if self.activeTransportKind == .relay || self.activeTransportKind == nil {
                let message = Self.localizedRelayError(code)
                if case .readyToRace = self.phase {
                    self.handleTransportDisconnect(reason: message)
                } else {
                    self.cancelOrLeaveMatch(sendForfeit: false, reason: "relay error")
                    self.phase = .failed(message: message)
                }
            }
        }
    }

    private func activateTransport(_ kind: PKTransportKind) {
        guard activeTransportKind == nil else { return }
        activeTransportKind = kind
        guestCodeJoinAwaitingRelay = false
        record("connected via \(kind.rawValue)")

        // Shut down the unused transport so we have one clean active channel.
        if kind == .lan {
            relay.close()
        } else {
            lan.stopSession()
        }

        searchTimeoutTask?.cancel()
        searchTimeoutTask = nil
        lastPacketReceivedAt = .now
        disconnectProtectedSince = nil
        isOpponentDisconnected = false
        isDisconnectProtectionActive = false
        localRematchReady = false
        remoteRematchReady = false
        phase = .handshaking(opponentName: "")

        startPingLoop()
        beginHandshake()
    }

    private func handleTransportDisconnect(reason: String?) {
        record("disconnected: \(reason ?? "peer_left")")
        if case .readyToRace = phase {
            isOpponentDisconnected = true
            isDisconnectProtectionActive = true
            onOpponentForfeit?()
        } else {
            cancelOrLeaveMatch(sendForfeit: false, reason: "disconnect")
            phase = .failed(message: reason ?? String(localized: "pk_error_connection_lost"))
        }
    }

    private func startSearchTimeout(seconds: Int, message: String) {
        searchTimeoutTask?.cancel()
        searchTimeoutTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(seconds))
            guard !Task.isCancelled, let self, self.activeTransportKind == nil else { return }
            self.record("search timeout")
            self.cancelOrLeaveMatch(sendForfeit: false, reason: "timeout")
            self.phase = .failed(message: message)
        }
    }

    private static func localizedRelayError(_ code: String) -> String {
        switch code {
        case "room_not_found":
            return String(localized: "pk_error_room_not_found")
        case "room_full":
            return String(localized: "pk_error_room_full")
        case "invalid_room":
            return String(localized: "pk_error_invalid_code")
        default:
            return String(localized: "pk_error_connection_lost")
        }
    }

    static func monotonicMillis() -> UInt64 {
        UInt64((ProcessInfo.processInfo.systemUptime * 1000.0).rounded())
    }
}
