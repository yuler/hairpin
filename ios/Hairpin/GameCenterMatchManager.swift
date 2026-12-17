import Foundation
import GameKit
import HairpinKit
import Observation
import UIKit

/// Resolved match launch configuration shared identically by host and guest after handshake validation.
struct PKMatchLaunchConfig: Identifiable, Equatable, Sendable {
    let id: UUID
    let roomCode: String
    let localSlot: PKPlayerSlot
    let opponentName: String
    let opponentControlMode: PhoneControlMode
    let winMode: PKWinMode
    let stageSlot: TrackSlot
    let stageSeed: UInt64
}

/// Manages Game Center authentication, 4-digit room-code `GKMatch` matchmaking, deterministic
/// host/guest assignment, handshake validation, packet transport, live RTT monitoring, and rematch reuse.
@MainActor
@Observable
final class GameCenterMatchManager: NSObject {
    enum AuthState: Equatable {
        case idle
        case authenticating
        case authenticated(displayName: String)
        case unavailable(message: String)

        var isAuthenticated: Bool {
            if case .authenticated = self { return true }
            return false
        }
    }

    enum MatchPhase: Equatable {
        case idle
        case searching(roomCode: String)
        case handshaking(opponentName: String)
        /// Both players connected and handshake validated; waiting on `pk-ready` screen for Host to launch race.
        case lobbyReady(PKMatchLaunchConfig)
        case readyToRace(PKMatchLaunchConfig)
        case versionMismatch(local: UInt16, remote: UInt16)
        case failed(message: String)
    }

    private(set) var authState: AuthState = .idle
    private(set) var phase: MatchPhase = .idle
    private(set) var currentRttMs: Double?
    private(set) var connectionQuality: PKConnectionQuality = .good
    private(set) var isDisconnectProtectionActive: Bool = false
    private(set) var isOpponentDisconnected: Bool = false

    // Rematch coordination over the existing live GKMatch.
    private(set) var localRematchReady: Bool = false
    private(set) var remoteRematchReady: Bool = false

    // Active race callbacks wired by PKRaceView.
    var onInputBundle: ((PKInputBundlePacket) -> Void)?
    var onChecksum: ((UInt32, UInt64) -> Void)?
    var onOpponentForfeit: (() -> Void)?
    var onOpponentDisconnected: (() -> Void)?
    var onRematchStart: ((PKMatchLaunchConfig) -> Void)?

    private var activeMatch: GKMatch?
    private var activeRoomCode: String = ""
    private var activeConfig: PKMatchLaunchConfig?
    private var localSlot: PKPlayerSlot = .host
    private var pendingHostIntent: Bool = false
    private var hasStartedHandshake: Bool = false
    private var opponentDisplayName: String = ""
    private var preferredWinMode: PKWinMode = .driftScore30s
    private var preferredStageSlot: TrackSlot = .daily(DailySeed.forDate(.now))
    private var localControlMode: PhoneControlMode = .touch
    private var opponentControlMode: PhoneControlMode = .touch
    private var localHandshake: PKHandshakePacket?

    private var matchmakingTask: Task<Void, Never>?
    private var connectionTimeoutTask: Task<Void, Never>?
    private var pingTask: Task<Void, Never>?
    private var pingSequence: UInt32 = 0
    private var lastPongReceivedAt: Date?
    private var highLatencySince: Date?

    private static let connectionTimeoutSeconds: Int = 15

    // MARK: - Game Center Authentication

    func authenticateIfNeeded() {
        let localPlayer = GKLocalPlayer.local
        if localPlayer.isAuthenticated {
            authState = .authenticated(displayName: localPlayer.displayName)
            return
        }
        guard authState != .authenticating else { return }
        authState = .authenticating

        localPlayer.authenticateHandler = { [weak self] viewController, error in
            Task { @MainActor [weak self] in
                self?.handleAuthCallback(viewController: viewController, error: error)
            }
        }
    }

    private func handleAuthCallback(viewController: UIViewController?, error: (any Error)?) {
        if let viewController {
            presentAuthViewController(viewController)
            return
        }
        let localPlayer = GKLocalPlayer.local
        if localPlayer.isAuthenticated {
            authState = .authenticated(displayName: localPlayer.displayName)
        } else {
            let fallback = error?.localizedDescription
                ?? String(localized: "pk_gc_unavailable_fallback")
            authState = .unavailable(message: fallback)
        }
    }

    private func presentAuthViewController(_ vc: UIViewController) {
        guard let root = topMostViewController() else { return }
        if root.presentedViewController == nil {
            root.present(vc, animated: true)
        }
    }

    private func topMostViewController() -> UIViewController? {
        let scene = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first(where: { $0.activationState == .foregroundActive })
            ?? UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first
        var top = scene?.windows.first(where: { $0.isKeyWindow })?.rootViewController
        while let presented = top?.presentedViewController {
            top = presented
        }
        return top
    }

    // MARK: - 4-Digit Room Code Matchmaking

    func startMatchmaking(
        roomCode: String,
        isHostIntent: Bool,
        winMode: PKWinMode,
        stageSlot: TrackSlot,
        localControlMode: PhoneControlMode = .touch
    ) {
        guard let normalized = PKRoomCode.normalize(roomCode),
              let playerGroup = PKRoomCode.playerGroup(for: normalized) else {
            phase = .failed(message: String(localized: "pk_error_invalid_code"))
            return
        }
        guard GKLocalPlayer.local.isAuthenticated else {
            authenticateIfNeeded()
            phase = .failed(message: String(localized: "pk_gc_signin_required"))
            return
        }

        cancelOrLeaveMatch(sendForfeit: false)

        activeRoomCode = normalized
        pendingHostIntent = isHostIntent
        preferredWinMode = winMode
        preferredStageSlot = stageSlot
        self.localControlMode = localControlMode
        phase = .searching(roomCode: normalized)

        let request = GKMatchRequest()
        request.minPlayers = 2
        request.maxPlayers = 2
        request.playerGroup = playerGroup

        matchmakingTask = Task { [weak self] in
            guard let self else { return }
            do {
                let match = try await GKMatchmaker.shared().findMatch(for: request)
                guard !Task.isCancelled else {
                    match.disconnect()
                    return
                }
                self.attachMatch(match)
            } catch {
                guard !Task.isCancelled else { return }
                self.phase = .failed(message: error.localizedDescription)
            }
        }
    }

    private func attachMatch(_ match: GKMatch) {
        activeMatch = match
        match.delegate = self
        hasStartedHandshake = false

        // findMatch returns once the server pairs players, before P2P/relay connects,
        // so match.players can be empty until match(_:player:didChange:) fires .connected.
        startConnectionTimeout()
        if match.expectedPlayerCount == 0, let remotePlayer = match.players.first {
            GKMatchmaker.shared().finishMatchmaking(for: match)
            beginHandshake(
                remotePlayerID: remotePlayer.gamePlayerID,
                remoteDisplayName: remotePlayer.displayName
            )
        }
    }

    private func beginHandshake(remotePlayerID: String, remoteDisplayName: String) {
        guard !hasStartedHandshake else { return }
        hasStartedHandshake = true

        let localID = GKLocalPlayer.local.gamePlayerID
        if localID != remotePlayerID {
            localSlot = localID < remotePlayerID ? .host : .guest
        } else {
            localSlot = pendingHostIntent ? .host : .guest
        }

        opponentDisplayName = remoteDisplayName
        isOpponentDisconnected = false
        isDisconnectProtectionActive = false
        currentRttMs = nil
        connectionQuality = .good
        localRematchReady = false
        remoteRematchReady = false
        phase = .handshaking(opponentName: opponentDisplayName)

        startPingLoop()

        let packet = PKHandshakePacket(
            physicsVersion: FixedTimestep.physicsVersion,
            slot: localSlot,
            winMode: preferredWinMode,
            stageSeed: UInt64(preferredStageSlot.seed.rawValue),
            stageSlotID: preferredStageSlot.id,
            ready: localSlot == .host,
            controlMode: localControlMode
        )
        localHandshake = packet
        send(.handshake(packet))
    }

    private func startConnectionTimeout() {
        connectionTimeoutTask?.cancel()
        connectionTimeoutTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(Self.connectionTimeoutSeconds))
            guard !Task.isCancelled, let self, self.activeMatch != nil else { return }
            switch self.phase {
            case .lobbyReady, .readyToRace:
                return
            default:
                break
            }
            self.cancelOrLeaveMatch(sendForfeit: false)
            self.phase = .failed(message: String(localized: "pk_error_connection_lost"))
        }
    }

    // MARK: - Packet Transport

    func send(_ packet: PKPacket) {
        guard let match = activeMatch, !match.players.isEmpty else { return }
        let mode: GKMatch.SendDataMode
        switch packet {
        case .inputBundle, .ping, .pong, .checksum:
            mode = .unreliable
        case .handshake, .rematchRequest, .forfeit, .startRace:
            mode = .reliable
        }
        let payload = packet.encode()
        try? match.sendData(toAllPlayers: payload, with: mode)
    }

    // MARK: - Rematch & Teardown

    /// Called by Host on `pk-ready` when tapping「双方就绪 · 横屏发车」to start the race in sync.
    func launchRaceFromLobby() {
        guard case .lobbyReady(let config) = phase, config.localSlot == .host else { return }
        send(.startRace)
        phase = .readyToRace(config)
    }

    func requestRematch() {
        guard activeMatch != nil, !isOpponentDisconnected else { return }
        localRematchReady = true
        send(.rematchRequest(ready: true))
        triggerRematchIfBothReady()
    }

    func cancelOrLeaveMatch(sendForfeit: Bool) {
        if sendForfeit, activeMatch != nil {
            send(.forfeit)
        }
        matchmakingTask?.cancel()
        matchmakingTask = nil
        connectionTimeoutTask?.cancel()
        connectionTimeoutTask = nil
        pingTask?.cancel()
        pingTask = nil
        GKMatchmaker.shared().cancel()

        activeMatch?.delegate = nil
        activeMatch?.disconnect()
        activeMatch = nil

        activeConfig = nil
        hasStartedHandshake = false
        pendingHostIntent = false
        localHandshake = nil
        currentRttMs = nil
        connectionQuality = .good
        isDisconnectProtectionActive = false
        isOpponentDisconnected = false
        localRematchReady = false
        remoteRematchReady = false
        lastPongReceivedAt = nil
        highLatencySince = nil
        phase = .idle
    }

    func resetErrorState() {
        if case .versionMismatch = phase {
            phase = .idle
        } else if case .failed = phase {
            phase = .idle
        }
    }

    // MARK: - Handshake & Packet Handling

    private func handleIncomingPacket(_ packet: PKPacket) {
        switch packet {
        case .handshake(let remote):
            handleRemoteHandshake(remote)
        case .inputBundle(let bundle):
            lastPongReceivedAt = .now
            onInputBundle?(bundle)
        case .checksum(let tick, let value):
            onChecksum?(tick, value)
        case .ping(let sequence, let sentAtMs):
            send(.pong(sequence: sequence, echoedSentAtMs: sentAtMs))
        case .pong(_, let echoedSentAtMs):
            handlePong(echoedSentAtMs: echoedSentAtMs)
        case .rematchRequest(let ready):
            remoteRematchReady = ready
            triggerRematchIfBothReady()
        case .forfeit:
            onOpponentForfeit?()
        case .startRace:
            if case .lobbyReady(let config) = phase {
                phase = .readyToRace(config)
            }
        }
    }

    private func handleRemoteHandshake(_ remote: PKHandshakePacket) {
        if remote.physicsVersion != FixedTimestep.physicsVersion {
            let localVersion = FixedTimestep.physicsVersion
            cancelOrLeaveMatch(sendForfeit: false)
            phase = .versionMismatch(local: localVersion, remote: remote.physicsVersion)
            return
        }

        opponentControlMode = remote.controlMode

        if localSlot == .guest && remote.slot == .host {
            let adopted = PKHandshakePacket(
                physicsVersion: FixedTimestep.physicsVersion,
                slot: .guest,
                winMode: remote.winMode,
                stageSeed: remote.stageSeed,
                stageSlotID: remote.stageSlotID,
                ready: true,
                controlMode: localControlMode
            )
            localHandshake = adopted
            let validation = RollbackSession.validateHandshake(local: adopted, remote: remote)
            guard handleValidationOutcome(validation) else { return }
            send(.handshake(adopted))
            if remote.ready {
                finalizeLobbyReady(from: adopted)
            }
        } else if localSlot == .host && remote.slot == .guest {
            guard let hostPacket = localHandshake else { return }
            if !remote.ready {
                send(.handshake(hostPacket))
                return
            }
            let validation = RollbackSession.validateHandshake(local: hostPacket, remote: remote)
            guard handleValidationOutcome(validation) else { return }
            finalizeLobbyReady(from: hostPacket)
        }
    }

    private func handleValidationOutcome(_ validation: PKHandshakeValidation) -> Bool {
        switch validation {
        case .valid:
            return true
        case .physicsVersionMismatch(let local, let remote):
            cancelOrLeaveMatch(sendForfeit: false)
            phase = .versionMismatch(local: local, remote: remote)
            return false
        default:
            cancelOrLeaveMatch(sendForfeit: false)
            phase = .failed(message: String(localized: "pk_error_handshake_failed"))
            return false
        }
    }

    private func finalizeLobbyReady(from agreed: PKHandshakePacket) {
        connectionTimeoutTask?.cancel()
        connectionTimeoutTask = nil
        let resolvedSlot = TrackSlot.from(slotID: agreed.stageSlotID)
            ?? .daily(DailySeed(rawValue: Int(agreed.stageSeed)))
        let config = PKMatchLaunchConfig(
            id: UUID(),
            roomCode: activeRoomCode,
            localSlot: localSlot,
            opponentName: opponentDisplayName,
            opponentControlMode: opponentControlMode,
            winMode: agreed.winMode,
            stageSlot: resolvedSlot,
            stageSeed: agreed.stageSeed
        )
        activeConfig = config
        phase = .lobbyReady(config)
    }

    private func triggerRematchIfBothReady() {
        guard localRematchReady && remoteRematchReady, let current = activeConfig else { return }
        localRematchReady = false
        remoteRematchReady = false
        let nextConfig = PKMatchLaunchConfig(
            id: UUID(),
            roomCode: current.roomCode,
            localSlot: current.localSlot,
            opponentName: current.opponentName,
            opponentControlMode: current.opponentControlMode,
            winMode: current.winMode,
            stageSlot: current.stageSlot,
            stageSeed: current.stageSeed
        )
        activeConfig = nextConfig
        phase = .readyToRace(nextConfig)
        onRematchStart?(nextConfig)
    }

    // MARK: - RTT Ping Loop & Disconnect Protection

    private func startPingLoop() {
        pingTask?.cancel()
        lastPongReceivedAt = .now
        highLatencySince = nil
        pingTask = Task { [weak self] in
            while !Task.isCancelled {
                guard let self, self.activeMatch != nil else { break }
                self.pingSequence &+= 1
                let nowMs = Self.monotonicMillis()
                self.send(.ping(sequence: self.pingSequence, sentAtMs: nowMs))
                self.evaluateConnectionHealth(now: .now)
                try? await Task.sleep(for: .milliseconds(500))
            }
        }
    }

    private func handlePong(echoedSentAtMs: UInt64) {
        let nowMs = Self.monotonicMillis()
        let sampleMs = nowMs >= echoedSentAtMs ? Double(nowMs - echoedSentAtMs) : 0
        if let prev = currentRttMs {
            currentRttMs = prev * 0.65 + sampleMs * 0.35
        } else {
            currentRttMs = sampleMs
        }
        let smoothed = currentRttMs ?? sampleMs
        connectionQuality = PKConnectionQuality(rttMs: smoothed)
        lastPongReceivedAt = .now

        if smoothed > PKConnectionQuality.timeoutThresholdMs {
            if highLatencySince == nil {
                highLatencySince = .now
            }
        } else {
            highLatencySince = nil
            if !isOpponentDisconnected && smoothed < 260.0 {
                isDisconnectProtectionActive = false
            }
        }
    }

    private func evaluateConnectionHealth(now: Date) {
        guard activeMatch != nil else { return }
        if isOpponentDisconnected {
            isDisconnectProtectionActive = true
            return
        }
        if let highSince = highLatencySince, now.timeIntervalSince(highSince) >= 2.5 {
            isDisconnectProtectionActive = true
            return
        }
        if let lastPong = lastPongReceivedAt, now.timeIntervalSince(lastPong) >= 3.5 {
            isDisconnectProtectionActive = true
        }
    }

    private static func monotonicMillis() -> UInt64 {
        UInt64((ProcessInfo.processInfo.systemUptime * 1000.0).rounded())
    }
}

// MARK: - GKMatchDelegate

extension GameCenterMatchManager: GKMatchDelegate {
    nonisolated func match(_ match: GKMatch, didReceive data: Data, fromRemotePlayer player: GKPlayer) {
        guard let packet = PKPacket.decode(data) else { return }
        let matchID = ObjectIdentifier(match)
        let playerID = player.gamePlayerID
        let playerName = player.displayName
        Task { @MainActor [weak self] in
            guard let self, self.activeMatch.map(ObjectIdentifier.init) == matchID else { return }
            if !self.hasStartedHandshake {
                self.beginHandshake(remotePlayerID: playerID, remoteDisplayName: playerName)
            }
            self.handleIncomingPacket(packet)
        }
    }

    nonisolated func match(_ match: GKMatch, player: GKPlayer, didChange state: GKPlayerConnectionState) {
        let matchID = ObjectIdentifier(match)
        let playerID = player.gamePlayerID
        let playerName = player.displayName
        let expectedCount = match.expectedPlayerCount
        Task { @MainActor [weak self] in
            guard let self, self.activeMatch.map(ObjectIdentifier.init) == matchID else { return }
            switch state {
            case .connected:
                if expectedCount == 0, let activeMatch = self.activeMatch {
                    GKMatchmaker.shared().finishMatchmaking(for: activeMatch)
                }
                self.beginHandshake(remotePlayerID: playerID, remoteDisplayName: playerName)
            case .disconnected:
                if case .readyToRace = self.phase {
                    self.isOpponentDisconnected = true
                    self.isDisconnectProtectionActive = true
                    self.onOpponentDisconnected?()
                } else {
                    self.cancelOrLeaveMatch(sendForfeit: false)
                    self.phase = .failed(message: String(localized: "pk_error_connection_lost"))
                }
            default:
                break
            }
        }
    }

    nonisolated func match(_ match: GKMatch, didFailWithError error: (any Error)?) {
        let matchID = ObjectIdentifier(match)
        let message = error?.localizedDescription
        Task { @MainActor [weak self] in
            guard let self, self.activeMatch.map(ObjectIdentifier.init) == matchID else { return }
            self.isOpponentDisconnected = true
            self.isDisconnectProtectionActive = true
            if case .readyToRace = self.phase {
                self.onOpponentDisconnected?()
            } else {
                self.cancelOrLeaveMatch(sendForfeit: false)
                self.phase = .failed(message: message ?? String(localized: "pk_error_connection_lost"))
            }
        }
    }
}
