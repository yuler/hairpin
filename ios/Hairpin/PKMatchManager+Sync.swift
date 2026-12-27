import Foundation
import HairpinKit

// Handshake, packet dispatch, RTT heartbeat, and disconnect-protection logic for `PKMatchManager`.
extension PKMatchManager {
    func beginHandshake() {
        let packet = PKHandshakePacket(
            physicsVersion: FixedTimestep.physicsVersion,
            slot: localSlot,
            winMode: preferredWinMode,
            stageSeed: UInt64(preferredStageSlot.seed.rawValue),
            stageSlotID: preferredStageSlot.id,
            ready: localSlot == .host,
            controlMode: localControlMode,
            displayName: localDisplayName
        )
        localHandshake = packet
        send(.handshake(packet))

        handshakeRetryTask?.cancel()
        handshakeRetryTask = Task { [weak self] in
            for _ in 0..<20 {
                try? await Task.sleep(for: .milliseconds(400))
                guard !Task.isCancelled, let self else { return }
                guard case .handshaking = self.phase, let hs = self.localHandshake else { return }
                self.send(.handshake(hs))
            }
            guard !Task.isCancelled, let self, case .handshaking = self.phase else { return }
            self.cancelOrLeaveMatch(sendForfeit: false, reason: "connection timeout")
            self.phase = .failed(message: String(localized: "pk_error_connection_lost"))
        }
    }

    func handleIncomingPacket(_ packet: PKPacket) {
        lastPacketReceivedAt = .now
        if isDisconnectProtectionActive && !isOpponentDisconnected {
            isDisconnectProtectionActive = false
            disconnectProtectedSince = nil
        }

        switch packet {
        case .handshake(let remote):
            handleRemoteHandshake(remote)
        case .stateSnapshot(let snapshot):
            onStateSnapshot?(snapshot)
        case .guestInput(let input):
            onGuestInput?(input)
        case .matchFinalResult(let result):
            onFinalResult?(result)
        case .ping(let seq, let sentAtMs):
            send(.pong(sequence: seq, echoedSentAtMs: sentAtMs))
        case .pong(_, let echoedSentAtMs):
            handlePong(echoedSentAtMs: echoedSentAtMs)
        case .rematchRequest(let ready):
            remoteRematchReady = ready
            triggerRematchIfBothReady()
        case .forfeit:
            onOpponentForfeit?()
        case .startRace:
            if case .lobbyReady(let config) = phase, config.localSlot == .guest {
                send(.startAck(sentAtMs: Self.monotonicMillis()))
                launchCountdownMs = Self.baseCountdownMs
                phase = .readyToRace(config)
            } else if case .readyToRace(let config) = phase, config.localSlot == .guest {
                // The previous startAck was probably lost (LAN is unreliable UDP) and the host is
                // retrying startRace. Re-ack without restarting the countdown already in progress.
                send(.startAck(sentAtMs: Self.monotonicMillis()))
            }
        case .startAck:
            if case .lobbyReady(let config) = phase, config.localSlot == .host {
                startRaceRetryTask?.cancel()
                startRaceRetryTask = nil
                let halfRtt = Int(((currentRttMs ?? 30.0) * 0.5).rounded())
                launchCountdownMs = max(900, Self.baseCountdownMs - halfRtt)
                phase = .readyToRace(config)
            }
        case .inputBundle, .checksum:
            break
        }
    }

    func handleRemoteHandshake(_ remote: PKHandshakePacket) {
        if remote.physicsVersion != FixedTimestep.physicsVersion {
            let localVersion = FixedTimestep.physicsVersion
            cancelOrLeaveMatch(sendForfeit: false, reason: "version mismatch")
            phase = .versionMismatch(local: localVersion, remote: remote.physicsVersion)
            return
        }

        opponentControlMode = remote.controlMode
        opponentDisplayName = remote.displayName.isEmpty
            ? (remote.slot == .host ? "Host" : "Guest")
            : remote.displayName

        if localSlot == .guest && remote.slot == .host {
            let adopted = PKHandshakePacket(
                physicsVersion: FixedTimestep.physicsVersion,
                slot: .guest,
                winMode: remote.winMode,
                stageSeed: remote.stageSeed,
                stageSlotID: remote.stageSlotID,
                ready: true,
                controlMode: localControlMode,
                displayName: localDisplayName
            )
            localHandshake = adopted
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
            finalizeLobbyReady(from: hostPacket)
        }
    }

    func finalizeLobbyReady(from agreed: PKHandshakePacket) {
        handshakeRetryTask?.cancel()
        handshakeRetryTask = nil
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
        record("ready (\(activeTransportKind?.rawValue ?? "?"))")
        phase = .lobbyReady(config)
    }

    func triggerRematchIfBothReady() {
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
        launchCountdownMs = Self.baseCountdownMs
        phase = .readyToRace(nextConfig)
        onRematchStart?(nextConfig)
    }

    func startPingLoop() {
        pingTask?.cancel()
        pingTask = Task { [weak self] in
            while !Task.isCancelled {
                guard let self, self.activeTransportKind != nil else { break }
                self.pingSequence &+= 1
                self.send(.ping(sequence: self.pingSequence, sentAtMs: Self.monotonicMillis()))
                self.evaluateConnectionHealth(now: .now)
                try? await Task.sleep(for: .milliseconds(500))
            }
        }
    }

    func handlePong(echoedSentAtMs: UInt64) {
        let nowMs = Self.monotonicMillis()
        let sampleMs = nowMs >= echoedSentAtMs ? Double(nowMs - echoedSentAtMs) : 0
        currentRttMs = currentRttMs.map { $0 * 0.65 + sampleMs * 0.35 } ?? sampleMs
        connectionQuality = PKConnectionQuality(rttMs: currentRttMs ?? sampleMs)
    }

    func evaluateConnectionHealth(now: Date) {
        guard activeTransportKind != nil, case .readyToRace = phase else { return }
        guard let last = lastPacketReceivedAt else { return }
        let silence = now.timeIntervalSince(last)
        if silence >= Self.forfeitSilenceThresholdSeconds {
            isOpponentDisconnected = true
            isDisconnectProtectionActive = true
            onOpponentForfeit?()
        } else if silence >= Self.pauseSilenceThresholdSeconds {
            if disconnectProtectedSince == nil {
                disconnectProtectedSince = now
            }
            isDisconnectProtectionActive = true
        }
    }
}
