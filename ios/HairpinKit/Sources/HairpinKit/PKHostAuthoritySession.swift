import Foundation

/// Tuning parameters for Host-Authoritative 1v1 PK synchronization.
public struct PKHostAuthorityConfig: Equatable, Sendable {
    /// Emit a full `PKStateSnapshotPacket` every N 60Hz ticks (2 = 30Hz, 3 = 20Hz).
    public let snapshotIntervalTicks: UInt32
    /// Number of redundant recent frames packed into each `PKGuestInputPacket` (1...4).
    public let guestInputRedundancy: Int
    /// Maximum number of unacknowledged local inputs retained on the Guest for prediction reconciliation.
    public let maxPendingGuestInputs: Int
    /// Position error (world units) above which the Guest snaps immediately instead of smoothly blending.
    public let snapThreshold: Double
    /// Per-tick exponential blend factor for smooth Guest local car reconciliation.
    public let localBlendRate: Double
    /// Per-tick exponential blend factor for smooth Opponent (Host) car interpolation on Guest.
    public let opponentBlendRate: Double

    public static let `default` = PKHostAuthorityConfig()

    public init(
        snapshotIntervalTicks: UInt32 = 2,
        guestInputRedundancy: Int = 3,
        maxPendingGuestInputs: Int = 30,
        snapThreshold: Double = 36.0,
        localBlendRate: Double = 0.22,
        opponentBlendRate: Double = 0.30
    ) {
        self.snapshotIntervalTicks = max(1, snapshotIntervalTicks)
        self.guestInputRedundancy = min(max(1, guestInputRedundancy), PKGuestInputPacket.maxFrames)
        self.maxPendingGuestInputs = max(4, maxPendingGuestInputs)
        self.snapThreshold = max(5.0, snapThreshold)
        self.localBlendRate = Math2D.clamp(localBlendRate, min: 0.05, max: 1.0)
        self.opponentBlendRate = Math2D.clamp(opponentBlendRate, min: 0.05, max: 1.0)
    }
}

/// Output produced by `PKHostSession.advanceTick(hostInput:)`.
public struct PKHostTickOutput: Sendable {
    public let tick: UInt32
    public let stepEvents: MatchStepEvents
    public let outboundSnapshot: PKStateSnapshotPacket?
    public let outboundFinalResult: PKMatchResult?
}

/// Authoritative 60Hz 1v1 PK simulation session running on the Host device.
///
/// The Host is the single source of truth for both cars' physics, car-to-car collisions,
/// scores, combos, timer, and final `PKMatchResult`. It consumes sequenced Guest inputs
/// (latching one-shot flick/nitro impulses so brief taps are never dropped) and broadcasts
/// compact `PKStateSnapshotPacket` updates at 20–30Hz (plus immediately on collision or finish).
public struct PKHostSession: Sendable {
    public let config: PKHostAuthorityConfig
    public private(set) var engine: MatchEngine
    public private(set) var lastProcessedGuestSeq: UInt32 = 0
    public private(set) var snapshotsEmitted: Int = 0

    private var latestGuestInput: QuantizedSteeringInput = .neutral
    private var latchedGuestFlick: Int8 = 0
    private var latchedGuestNitro: Bool = false
    private var pendingCollisionPoint: Vec2? = nil
    private var didEmitFinalResult: Bool = false

    public init(engine: MatchEngine, config: PKHostAuthorityConfig = .default) {
        self.engine = engine
        self.config = config
    }

    /// Ingests a sequenced input packet from the Guest, latching transient flick/nitro flags
    /// across all newly arrived frames so packet bursts never drop one-shot actions.
    public mutating func receiveGuestInput(_ packet: PKGuestInputPacket) {
        guard !packet.frames.isEmpty else { return }
        guard packet.latestSequence > lastProcessedGuestSeq else { return }

        let previousSeq = lastProcessedGuestSeq
        for (offset, frame) in packet.frames.enumerated() {
            let uOffset = UInt32(offset)
            guard packet.latestSequence >= uOffset else { break }
            let seq = packet.latestSequence - uOffset
            if seq <= previousSeq { break }
            if abs(Int(frame.flickImpulse)) > abs(Int(latchedGuestFlick)) {
                latchedGuestFlick = frame.flickImpulse
            }
            if frame.nitroTrigger {
                latchedGuestNitro = true
            }
        }

        latestGuestInput = packet.frames[0]
        lastProcessedGuestSeq = packet.latestSequence
    }

    /// Advances the authoritative `MatchEngine` by one 60Hz tick and emits a snapshot when due.
    @discardableResult
    public mutating func advanceTick(hostInput: SteeringFrame) -> PKHostTickOutput {
        let quantizedHost = QuantizedSteeringInput(from: hostInput)

        var guestFlags = latestGuestInput.flags
        if latchedGuestNitro {
            guestFlags |= QuantizedSteeringInput.nitroTriggerFlag
        }
        let effectiveFlick = latchedGuestFlick != 0 ? latchedGuestFlick : latestGuestInput.flickImpulse
        let effectiveGuest = QuantizedSteeringInput(
            steering: latestGuestInput.steering,
            flickImpulse: effectiveFlick,
            flags: guestFlags
        )
        latchedGuestFlick = 0
        latchedGuestNitro = false

        let events = engine.stepFixed(
            hostInput: quantizedHost.toSteeringFrame(),
            guestInput: effectiveGuest.toSteeringFrame()
        )

        if let collision = events.collision {
            pendingCollisionPoint = collision.contactPoint
        }

        let justFinished = events.matchResult != nil && !didEmitFinalResult
        let dueByCadence = engine.tick % config.snapshotIntervalTicks == 0
        let shouldEmit = justFinished || pendingCollisionPoint != nil || dueByCadence

        var snapshot: PKStateSnapshotPacket? = nil
        if shouldEmit {
            snapshot = makeSnapshot()
            pendingCollisionPoint = nil
            snapshotsEmitted += 1
        }

        var finalResult: PKMatchResult? = nil
        if justFinished, let result = events.matchResult {
            didEmitFinalResult = true
            finalResult = result
        }

        return PKHostTickOutput(
            tick: engine.tick,
            stepEvents: events,
            outboundSnapshot: snapshot,
            outboundFinalResult: finalResult
        )
    }

    /// Builds an on-demand authoritative snapshot (e.g. for initial sync or post-pause recovery).
    public func makeSnapshot() -> PKStateSnapshotPacket {
        PKStateSnapshotPacket(
            tick: engine.tick,
            lastProcessedGuestSeq: lastProcessedGuestSeq,
            collisionCount: UInt16(clamping: engine.collisionCount),
            collisionPoint: pendingCollisionPoint,
            host: PKCarSnapshot(from: engine.host),
            guest: PKCarSnapshot(from: engine.guest),
            matchResult: engine.matchResult
        )
    }
}

/// Output produced by `PKGuestSession.advanceLocalTick(input:)`.
public struct PKGuestTickOutput: Sendable {
    public let sequence: UInt32
    public let outboundInput: PKGuestInputPacket
    public let localHaptic: HapticCue?
}

/// Side effects emitted when the Guest applies an incoming Host authoritative snapshot.
public struct PKGuestSnapshotEffect: Sendable {
    public let accepted: Bool
    /// Non-nil when a new car-to-car collision was reported by the Host.
    public let collisionPoint: Vec2?
    /// Non-nil once the Host reports the authoritative final `PKMatchResult`.
    public let finalResult: PKMatchResult?
}

/// Client-predicted Guest session that renders 0ms local steering, smoothly reconciles
/// against Host authoritative snapshots, interpolates the Host car, and adopts 100%
/// Host-authoritative scores, timers, and final match results.
public struct PKGuestSession: Sendable {
    public let config: PKHostAuthorityConfig
    public let track: DailyTouge
    public let winMode: PKWinMode

    /// Locally predicted Guest `RunEngine` (car physics + skid/spark visuals + Host-synced HUD metrics).
    public private(set) var localEngine: RunEngine
    /// Rendered Host car engine (interpolated position/heading + Host-synced HUD metrics).
    public private(set) var opponentEngine: RunEngine

    public private(set) var localInputSequence: UInt32 = 0
    public private(set) var latestAuthoritativeTick: UInt32 = 0
    public private(set) var authoritativeCollisionCount: Int = 0
    public private(set) var authoritativeResult: PKMatchResult? = nil
    public private(set) var snapshotsReceived: Int = 0

    // Buffered unacknowledged local inputs for lightweight client-side reconciliation.
    private var pendingInputs: [(seq: UInt32, input: QuantizedSteeringInput)] = []
    private var recentSentInputs: [(seq: UInt32, input: QuantizedSteeringInput)] = []

    // Smooth visual reconciliation targets.
    private var localReconcileTarget: CarState? = nil
    private var opponentTargetCar: CarState? = nil

    public var isFinished: Bool {
        authoritativeResult != nil
    }

    public init(
        track: DailyTouge,
        winMode: PKWinMode = .driftScore30s,
        physicsConfig: DriftPhysicsConfig = .default,
        collisionConfig: CarCollisionConfig = .default,
        config: PKHostAuthorityConfig = .default
    ) {
        self.config = config
        self.track = track
        self.winMode = winMode
        let template = MatchEngine(
            track: track,
            winMode: winMode,
            physicsConfig: physicsConfig,
            collisionConfig: collisionConfig
        )
        self.localEngine = template.guest
        self.opponentEngine = template.host
    }

    /// Advances the Guest's local prediction by one 60Hz tick, blends toward the latest
    /// authoritative reconciliation targets, and produces the redundant `PKGuestInputPacket`.
    @discardableResult
    public mutating func advanceLocalTick(input: SteeringFrame) -> PKGuestTickOutput {
        localInputSequence &+= 1
        let quantized = QuantizedSteeringInput(from: input)

        pendingInputs.append((seq: localInputSequence, input: quantized))
        if pendingInputs.count > config.maxPendingGuestInputs {
            pendingInputs.removeFirst(pendingInputs.count - config.maxPendingGuestInputs)
        }
        recentSentInputs.append((seq: localInputSequence, input: quantized))
        if recentSentInputs.count > PKGuestInputPacket.maxFrames {
            recentSentInputs.removeFirst(recentSentInputs.count - PKGuestInputPacket.maxFrames)
        }

        let haptic: HapticCue?
        if !isFinished {
            // Preserve Host-authoritative scoring/timer while stepping local physics for 0ms feel.
            let authScore = localEngine.score
            let authCombo = localEngine.combo
            let authMaxCombo = localEngine.maxCombo
            let authApex = localEngine.apexCount
            let authElapsed = localEngine.elapsedTime
            let authNitroCharge = localEngine.nitroCharge
            let authNitroRem = localEngine.nitroRemaining
            let hasAuthoritativeMetrics = snapshotsReceived > 0

            haptic = localEngine.stepFixed(input: quantized.toSteeringFrame())

            if hasAuthoritativeMetrics {
                localEngine.restoreAuthoritativeMetrics(
                    score: authScore,
                    combo: authCombo,
                    maxCombo: authMaxCombo,
                    apexCount: authApex,
                    elapsedTime: authElapsed,
                    nitroCharge: authNitroCharge,
                    nitroRemaining: authNitroRem,
                    isFinished: authoritativeResult != nil
                )
            }

            if let target = localReconcileTarget {
                blendLocalCar(toward: target)
            }
            if let oppTarget = opponentTargetCar {
                blendOpponentCar(toward: oppTarget)
            }
        } else {
            haptic = nil
        }

        let redundancy = min(config.guestInputRedundancy, recentSentInputs.count)
        let frames = (0..<redundancy).map { idx in
            recentSentInputs[recentSentInputs.count - 1 - idx].input
        }
        let packet = PKGuestInputPacket(latestSequence: localInputSequence, frames: frames)

        return PKGuestTickOutput(
            sequence: localInputSequence,
            outboundInput: packet,
            localHaptic: haptic
        )
    }

    /// Applies an authoritative snapshot from the Host:
    /// - Adopts Host scores, combos, apex counts, timers, nitro, and final `PKMatchResult` verbatim.
    /// - Replays only unacknowledged Guest inputs on top of Host's Guest car state to compute
    ///   a drift-free reconciliation target without rubber-banding normal steering.
    /// - Updates the opponent (Host) car interpolation target and detects new collisions.
    @discardableResult
    public mutating func receiveHostSnapshot(_ snapshot: PKStateSnapshotPacket) -> PKGuestSnapshotEffect {
        let isNewer = snapshot.tick > latestAuthoritativeTick
        let carriesFinal = snapshot.matchResult != nil && authoritativeResult == nil
        guard isNewer || carriesFinal else {
            return PKGuestSnapshotEffect(accepted: false, collisionPoint: nil, finalResult: nil)
        }

        if isNewer {
            latestAuthoritativeTick = snapshot.tick
        }
        snapshotsReceived += 1

        // 1. Prune acknowledged Guest inputs.
        pendingInputs.removeAll { $0.seq <= snapshot.lastProcessedGuestSeq }

        // 2. Compute predicted reconciliation target by replaying only unacknowledged inputs.
        var predictedGuestCar = snapshot.guest.toCarState(trackSegmentIndex: localEngine.car.trackSegmentIndex)
        let guestNitroActive = snapshot.guest.isNitroActive
        let externalMult: Double = snapshot.guest.isBoostPadActive
            ? RunEngine.boostPadMultiplier
            : (snapshot.guest.isApexBoostActive ? RunEngine.apexExitBoostMultiplier : 1.0)
        for entry in pendingInputs {
            var frame = entry.input.toSteeringFrame()
            if guestNitroActive {
                frame = SteeringFrame(
                    steering: frame.steering,
                    flickImpulse: frame.flickImpulse,
                    handbrake: frame.handbrake,
                    nitroBoost: true
                )
            }
            _ = DriftPhysics.stepFixed(
                state: &predictedGuestCar,
                input: frame,
                track: track,
                config: localEngine.physicsConfig,
                externalSpeedMultiplier: externalMult
            )
        }
        localReconcileTarget = predictedGuestCar

        // If error exceeds snapThreshold (e.g. hard bump or long lag spike), snap immediately.
        let posErr = (predictedGuestCar.position - localEngine.car.position).length
        if posErr >= config.snapThreshold || snapshotsReceived == 1 {
            localEngine.applyReconciledCar(predictedGuestCar)
        }

        // 3. Adopt 100% Host-authoritative HUD metrics for both Guest (local) and Host (opponent).
        localEngine.applyAuthoritativeMetrics(from: snapshot.guest)
        opponentEngine.applyAuthoritativeMetrics(from: snapshot.host)

        let hostCar = snapshot.host.toCarState(trackSegmentIndex: opponentEngine.car.trackSegmentIndex)
        opponentTargetCar = hostCar
        if snapshotsReceived == 1 || (hostCar.position - opponentEngine.car.position).length >= config.snapThreshold {
            opponentEngine.applyReconciledCar(hostCar)
        }

        // 4. Detect newly occurred car-to-car collision.
        var collisionPoint: Vec2? = nil
        let incomingCollisions = Int(snapshot.collisionCount)
        if incomingCollisions > authoritativeCollisionCount {
            authoritativeCollisionCount = incomingCollisions
            collisionPoint = snapshot.collisionPoint ?? Math2D.lerp(localEngine.car.position, hostCar.position, t: 0.5)
        }

        // 5. Adopt authoritative final result if present.
        var newlyFinishedResult: PKMatchResult? = nil
        if let result = snapshot.matchResult, authoritativeResult == nil {
            authoritativeResult = result
            newlyFinishedResult = result
        }

        return PKGuestSnapshotEffect(
            accepted: true,
            collisionPoint: collisionPoint,
            finalResult: newlyFinishedResult
        )
    }

    /// Applies the reliable final `PKMatchResult` packet from the Host.
    public mutating func receiveFinalResult(_ result: PKMatchResult) {
        authoritativeResult = result
    }

    // MARK: - Smooth Interpolation Helpers

    private mutating func blendLocalCar(toward target: CarState) {
        let rate = config.localBlendRate
        var cur = localEngine.car
        cur.position = Math2D.lerp(cur.position, target.position, t: rate)
        cur.carHeading = Math2D.normalizeAngle(cur.carHeading + Math2D.normalizeAngle(target.carHeading - cur.carHeading) * rate)
        cur.velocityAngle = Math2D.normalizeAngle(cur.velocityAngle + Math2D.normalizeAngle(target.velocityAngle - cur.velocityAngle) * rate)
        cur.slipAngle = Math2D.normalizeAngle(cur.carHeading - cur.velocityAngle)
        cur.speed = Math2D.lerp(cur.speed, target.speed, t: rate)
        cur.grip = Math2D.lerp(cur.grip, target.grip, t: rate)
        localEngine.applyReconciledCar(cur)

        // Advance the reconciliation target forward by one dead-reckoned step so it doesn't lag behind.
        var nextTarget = target
        let vel = Vec2.fromAngle(nextTarget.velocityAngle, length: nextTarget.speed)
        nextTarget.position = nextTarget.position + vel * FixedTimestep.stepDt
        localReconcileTarget = nextTarget
    }

    private mutating func blendOpponentCar(toward target: CarState) {
        let rate = config.opponentBlendRate
        var cur = opponentEngine.car
        cur.position = Math2D.lerp(cur.position, target.position, t: rate)
        cur.carHeading = Math2D.normalizeAngle(cur.carHeading + Math2D.normalizeAngle(target.carHeading - cur.carHeading) * rate)
        cur.velocityAngle = Math2D.normalizeAngle(cur.velocityAngle + Math2D.normalizeAngle(target.velocityAngle - cur.velocityAngle) * rate)
        cur.slipAngle = Math2D.normalizeAngle(cur.carHeading - cur.velocityAngle)
        cur.speed = Math2D.lerp(cur.speed, target.speed, t: rate)
        cur.grip = Math2D.lerp(cur.grip, target.grip, t: rate)
        opponentEngine.applyReconciledCar(cur)

        var nextTarget = target
        let vel = Vec2.fromAngle(nextTarget.velocityAngle, length: nextTarget.speed)
        nextTarget.position = nextTarget.position + vel * FixedTimestep.stepDt
        opponentTargetCar = nextTarget
    }
}
