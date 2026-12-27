import Foundation

/// Selectable victory rule for 1v1 real-time PK matches.
public enum PKWinMode: String, Codable, Hashable, CaseIterable, Sendable {
    /// 30-second drift score battle: higher total drift score wins (tie-break: max combo, then distance).
    case driftScore30s = "drift_score_30s"
    /// Track finish time battle: lower completion time wins (only finisher wins; if both time out, higher progress wins).
    case timeTrial = "time_trial"

    public var runMode: RunMode {
        switch self {
        case .driftScore30s: return .scoreAttack30s
        case .timeTrial: return .timeTrial
        }
    }
}

/// Canonical player seat in a 1v1 PK match (used for deterministic simulation order & start grid).
public enum PKPlayerSlot: UInt8, Codable, Hashable, Sendable {
    case host = 0
    case guest = 1

    public var opponent: PKPlayerSlot {
        self == .host ? .guest : .host
    }

    /// Resolves initial seat from room creation intent so the room creator's chosen mode & track win.
    public static func initialSlot(isHostIntent: Bool) -> PKPlayerSlot {
        isHostIntent ? .host : .guest
    }

    /// Deterministic tie-breaker used ONLY when both peers claim the same seat (e.g. both created or both joined).
    public static func resolveSlotCollision(
        localPlayerID: String,
        remotePlayerID: String,
        fallbackHostIntent: Bool
    ) -> PKPlayerSlot {
        if localPlayerID != remotePlayerID {
            return localPlayerID < remotePlayerID ? .host : .guest
        }
        return fallbackHostIntent ? .host : .guest
    }
}

/// Explains how a `PKMatchResult` winner was determined.
public enum PKWinReason: String, Codable, Hashable, Sendable {
    case higherScore = "higher_score"
    case tieBreakMaxCombo = "tie_break_max_combo"
    case tieBreakDistance = "tie_break_distance"
    case fasterFinishTime = "faster_finish_time"
    case onlyFinisher = "only_finisher"
    case higherProgress = "higher_progress"
    case draw = "draw"
}

/// Final outcome of a completed 1v1 PK match.
public struct PKMatchResult: Sendable, Equatable, Codable {
    /// Winning player slot, or `nil` on an exact draw.
    public let winner: PKPlayerSlot?
    public let winMode: PKWinMode
    public let reason: PKWinReason
    public let finishedAtTick: UInt32

    public let hostScore: Int
    public let guestScore: Int
    public let hostMaxCombo: Int
    public let guestMaxCombo: Int
    public let hostElapsedTime: Double
    public let guestElapsedTime: Double
    public let hostProgress: Double
    public let guestProgress: Double
    public let hostFinishedTrack: Bool
    public let guestFinishedTrack: Bool
    public let collisionCount: Int
    public let hostApexCount: Int
    public let guestApexCount: Int

    public init(
        winner: PKPlayerSlot?,
        winMode: PKWinMode,
        reason: PKWinReason,
        finishedAtTick: UInt32,
        hostScore: Int,
        guestScore: Int,
        hostMaxCombo: Int,
        guestMaxCombo: Int,
        hostElapsedTime: Double,
        guestElapsedTime: Double,
        hostProgress: Double,
        guestProgress: Double,
        hostFinishedTrack: Bool,
        guestFinishedTrack: Bool,
        collisionCount: Int = 0,
        hostApexCount: Int = 0,
        guestApexCount: Int = 0
    ) {
        self.winner = winner
        self.winMode = winMode
        self.reason = reason
        self.finishedAtTick = finishedAtTick
        self.hostScore = hostScore
        self.guestScore = guestScore
        self.hostMaxCombo = hostMaxCombo
        self.guestMaxCombo = guestMaxCombo
        self.hostElapsedTime = hostElapsedTime
        self.guestElapsedTime = guestElapsedTime
        self.hostProgress = hostProgress
        self.guestProgress = guestProgress
        self.hostFinishedTrack = hostFinishedTrack
        self.guestFinishedTrack = guestFinishedTrack
        self.collisionCount = collisionCount
        self.hostApexCount = hostApexCount
        self.guestApexCount = guestApexCount
    }
}

/// Per-tick events emitted by `MatchEngine.stepFixed(hostInput:guestInput:)` for HUD, haptics, and VFX.
public struct MatchStepEvents: Sendable, Equatable {
    public let tick: UInt32
    public let hostHaptic: HapticCue?
    public let guestHaptic: HapticCue?
    public let collision: CarCollisionEvent?
    public let matchResult: PKMatchResult?

    public func haptic(for slot: PKPlayerSlot) -> HapticCue? {
        slot == .host ? hostHaptic : guestHaptic
    }
}

/// O(1) copy-on-write snapshot of `MatchEngine`'s complete mutable state for rollback netcode.
public struct MatchSnapshot: Sendable {
    public let tick: UInt32
    public let host: RunEngine
    public let guest: RunEngine
    public let collisionCount: Int
    public let matchResult: PKMatchResult?
}

/// Deterministic 60Hz dual-car simulation engine for 1v1 real-time PK with symmetric car-to-car collision.
/// 100% value-type `struct` state so rollback sessions can snapshot and restore in O(1).
public struct MatchEngine: Sendable {
    public static let defaultStartLateralOffset: Double = 10.5

    public let track: DailyTouge
    public let winMode: PKWinMode
    public let physicsConfig: DriftPhysicsConfig
    public let collisionConfig: CarCollisionConfig

    public private(set) var tick: UInt32 = 0
    public private(set) var host: RunEngine
    public private(set) var guest: RunEngine
    public private(set) var collisionCount: Int = 0
    public private(set) var matchResult: PKMatchResult? = nil

    public var isFinished: Bool {
        matchResult != nil
    }

    public init(
        track: DailyTouge,
        winMode: PKWinMode = .driftScore30s,
        physicsConfig: DriftPhysicsConfig = .default,
        collisionConfig: CarCollisionConfig = .default,
        startLateralOffset: Double? = nil
    ) {
        self.track = track
        self.winMode = winMode
        self.physicsConfig = physicsConfig
        self.collisionConfig = collisionConfig

        let startHalfWidth = track.points.first?.halfWidth ?? track.halfWidth
        let minNonOverlapOffset = collisionConfig.halfWidth + 1.5
        let maxWallSafeOffset = max(minNonOverlapOffset, startHalfWidth - physicsConfig.carHalfWidth - 2.0)
        let resolvedOffset = Math2D.clamp(
            startLateralOffset ?? Self.defaultStartLateralOffset,
            min: minNonOverlapOffset,
            max: maxWallSafeOffset
        )

        self.host = RunEngine(
            track: track,
            mode: .crown,
            inputSource: .phoneTouch,
            runMode: winMode.runMode,
            scoreAttackDuration: RunEngine.runDuration,
            finishRolloutDuration: 0,
            physicsConfig: physicsConfig,
            initialLateralOffset: -resolvedOffset
        )
        self.guest = RunEngine(
            track: track,
            mode: .crown,
            inputSource: .phoneTouch,
            runMode: winMode.runMode,
            scoreAttackDuration: RunEngine.runDuration,
            finishRolloutDuration: 0,
            physicsConfig: physicsConfig,
            initialLateralOffset: resolvedOffset
        )
    }

    public init(
        trackSlot: TrackSlot,
        winMode: PKWinMode = .driftScore30s,
        physicsConfig: DriftPhysicsConfig = .default,
        collisionConfig: CarCollisionConfig = .default,
        startLateralOffset: Double? = nil
    ) {
        self.init(
            track: trackSlot.generateTrack(durationSeconds: RunEngine.runDuration),
            winMode: winMode,
            physicsConfig: physicsConfig,
            collisionConfig: collisionConfig,
            startLateralOffset: startLateralOffset
        )
    }

    public func engine(for slot: PKPlayerSlot) -> RunEngine {
        slot == .host ? host : guest
    }

    public func car(for slot: PKPlayerSlot) -> CarState {
        engine(for: slot).car
    }

    /// Captures the complete mutable state of the match for rollback buffering.
    public func makeSnapshot() -> MatchSnapshot {
        MatchSnapshot(
            tick: tick,
            host: host,
            guest: guest,
            collisionCount: collisionCount,
            matchResult: matchResult
        )
    }

    /// Restores the match to a previously captured snapshot.
    public mutating func restore(from snapshot: MatchSnapshot) {
        self.tick = snapshot.tick
        self.host = snapshot.host
        self.guest = snapshot.guest
        self.collisionCount = snapshot.collisionCount
        self.matchResult = snapshot.matchResult
    }

    /// Advances both cars by one deterministic 60Hz tick, resolves symmetric car-to-car collision,
    /// and evaluates victory conditions for `winMode`.
    @discardableResult
    public mutating func stepFixed(
        hostInput: SteeringFrame,
        guestInput: SteeringFrame
    ) -> MatchStepEvents {
        guard !isFinished else {
            return MatchStepEvents(
                tick: tick,
                hostHaptic: nil,
                guestHaptic: nil,
                collision: nil,
                matchResult: matchResult
            )
        }

        tick &+= 1

        // 1. Advance both cars deterministically in canonical slot order (host, then guest).
        var hostHaptic = host.isFinished ? nil : host.stepFixed(input: hostInput)
        var guestHaptic = guest.isFinished ? nil : guest.stepFixed(input: guestInput)

        // 2. Symmetric 2D car-to-car collision (preserves Combo for both players).
        var collisionEvent: CarCollisionEvent? = nil
        if !host.isFinished && !guest.isFinished,
           let resolution = CarCollisionSolver.solve(
               host: host.car,
               guest: guest.car,
               physicsConfig: physicsConfig,
               collisionConfig: collisionConfig
           ) {
            collisionCount += 1
            collisionEvent = resolution.event

            host.applyCarCollision(
                position: resolution.hostPosition,
                velocityAngle: resolution.hostVelocityAngle,
                speed: resolution.hostSpeed,
                contactPoint: resolution.event.contactPoint,
                normal: resolution.event.normal * -1.0
            )
            guest.applyCarCollision(
                position: resolution.guestPosition,
                velocityAngle: resolution.guestVelocityAngle,
                speed: resolution.guestSpeed,
                contactPoint: resolution.event.contactPoint,
                normal: resolution.event.normal
            )

            hostHaptic = Self.higherPriorityHaptic(hostHaptic, .wallHit)
            guestHaptic = Self.higherPriorityHaptic(guestHaptic, .wallHit)
        }

        // 3. Evaluate finish / win condition for the active PKWinMode.
        if host.isFinished && guest.isFinished {
            matchResult = evaluateResult()
        }

        return MatchStepEvents(
            tick: tick,
            hostHaptic: hostHaptic,
            guestHaptic: guestHaptic,
            collision: collisionEvent,
            matchResult: matchResult
        )
    }

    /// Deterministic FNV-1a 64-bit checksum over tick and both cars' authoritative simulation state.
    public func stateChecksum() -> UInt64 {
        var hasher = FNV1a64()
        hasher.combine(UInt64(tick))
        hasher.combine(winMode == .driftScore30s ? UInt64(0) : UInt64(1))
        hasher.combine(UInt64(bitPattern: Int64(collisionCount)))
        hasher.combine(runEngine: host)
        hasher.combine(runEngine: guest)
        return hasher.value
    }

    // MARK: - Private Helpers

    private static func higherPriorityHaptic(_ lhs: HapticCue?, _ rhs: HapticCue) -> HapticCue {
        guard let lhs else { return rhs }
        return lhs >= rhs ? lhs : rhs
    }

    private func evaluateResult() -> PKMatchResult {
        let hostFinishedTrack = host.lastQuery.isPastFinish
        let guestFinishedTrack = guest.lastQuery.isPastFinish

        let winner: PKPlayerSlot?
        let reason: PKWinReason

        switch winMode {
        case .driftScore30s:
            if host.score != guest.score {
                winner = host.score > guest.score ? .host : .guest
                reason = .higherScore
            } else if host.maxCombo != guest.maxCombo {
                winner = host.maxCombo > guest.maxCombo ? .host : .guest
                reason = .tieBreakMaxCombo
            } else if abs(host.lastQuery.distanceAlongTrack - guest.lastQuery.distanceAlongTrack) > 1e-6 {
                winner = host.lastQuery.distanceAlongTrack > guest.lastQuery.distanceAlongTrack ? .host : .guest
                reason = .tieBreakDistance
            } else {
                winner = nil
                reason = .draw
            }

        case .timeTrial:
            if hostFinishedTrack && guestFinishedTrack {
                if abs(host.elapsedTime - guest.elapsedTime) > 1e-9 {
                    winner = host.elapsedTime < guest.elapsedTime ? .host : .guest
                    reason = .fasterFinishTime
                } else if abs(host.lastQuery.distanceAlongTrack - guest.lastQuery.distanceAlongTrack) > 1e-6 {
                    winner = host.lastQuery.distanceAlongTrack > guest.lastQuery.distanceAlongTrack ? .host : .guest
                    reason = .tieBreakDistance
                } else {
                    winner = nil
                    reason = .draw
                }
            } else if hostFinishedTrack {
                winner = .host
                reason = .onlyFinisher
            } else if guestFinishedTrack {
                winner = .guest
                reason = .onlyFinisher
            } else {
                if abs(host.lastQuery.progress - guest.lastQuery.progress) > 1e-6 {
                    winner = host.lastQuery.progress > guest.lastQuery.progress ? .host : .guest
                    reason = .higherProgress
                } else if abs(host.lastQuery.distanceAlongTrack - guest.lastQuery.distanceAlongTrack) > 1e-6 {
                    winner = host.lastQuery.distanceAlongTrack > guest.lastQuery.distanceAlongTrack ? .host : .guest
                    reason = .tieBreakDistance
                } else {
                    winner = nil
                    reason = .draw
                }
            }
        }

        return PKMatchResult(
            winner: winner,
            winMode: winMode,
            reason: reason,
            finishedAtTick: tick,
            hostScore: host.score,
            guestScore: guest.score,
            hostMaxCombo: host.maxCombo,
            guestMaxCombo: guest.maxCombo,
            hostElapsedTime: host.elapsedTime,
            guestElapsedTime: guest.elapsedTime,
            hostProgress: host.lastQuery.progress,
            guestProgress: guest.lastQuery.progress,
            hostFinishedTrack: hostFinishedTrack,
            guestFinishedTrack: guestFinishedTrack,
            collisionCount: collisionCount,
            hostApexCount: host.apexCount,
            guestApexCount: guest.apexCount
        )
    }
}

private struct FNV1a64 {
    private(set) var value: UInt64 = 0xcbf29ce484222325

    mutating func combine(_ word: UInt64) {
        var remaining = word
        for _ in 0..<8 {
            value ^= remaining & 0xff
            value &*= 0x100000001b3
            remaining >>= 8
        }
    }

    mutating func combine(_ double: Double) {
        let canonical = double == 0 ? 0.0 : double
        combine(canonical.bitPattern)
    }

    mutating func combine(runEngine: RunEngine) {
        combine(runEngine.car.position.x)
        combine(runEngine.car.position.y)
        combine(runEngine.car.carHeading)
        combine(runEngine.car.velocityAngle)
        combine(runEngine.car.slipAngle)
        combine(runEngine.car.grip)
        combine(runEngine.car.speed)
        combine(UInt64(bitPattern: Int64(runEngine.car.trackSegmentIndex)))
        combine(UInt64(bitPattern: Int64(runEngine.score)))
        combine(UInt64(bitPattern: Int64(runEngine.combo)))
        combine(UInt64(bitPattern: Int64(runEngine.maxCombo)))
        combine(runEngine.elapsedTime)
        combine(runEngine.isFinished ? UInt64(1) : UInt64(0))
        combine(runEngine.nitroCharge)
        combine(runEngine.nitroRemaining)
    }
}
