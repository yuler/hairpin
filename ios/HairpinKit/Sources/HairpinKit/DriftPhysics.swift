import Foundation

public struct DriftPhysicsConfig: Sendable, Equatable {
    public var maxSpeed: Double
    public var minSpeed: Double
    public var handbrakeMinSpeed: Double
    public var accelRate: Double
    public var driftDragFactor: Double
    public var handbrakeDragFactor: Double

    public var baseTurnRate: Double
    public var flickYawBoost: Double
    public var velocityFollowRate: Double
    public var gripRecoveryRate: Double
    public var minDriftGrip: Double

    public var sweetSpotMinDegrees: Double
    public var sweetSpotMaxDegrees: Double
    public var spinOutDegrees: Double
    public var sweetSpotSteerSoftening: Double
    public var sweetSpotCounterDamping: Double

    public var carHalfWidth: Double
    public var wallTapMargin: Double
    public var wallBounceSpeedRetention: Double
    public var nitroSpeedMultiplier: Double
    public var nitroAccelBonus: Double

    public static let `default` = DriftPhysicsConfig(
        maxSpeed: 126.0,
        minSpeed: 54.0,
        handbrakeMinSpeed: 24.0,
        accelRate: 62.0,
        driftDragFactor: 42.0,
        handbrakeDragFactor: 138.0,
        baseTurnRate: 2.25,
        flickYawBoost: 1.20,
        velocityFollowRate: 5.4,
        gripRecoveryRate: 2.4,
        minDriftGrip: 0.24,
        sweetSpotMinDegrees: 20.0,
        sweetSpotMaxDegrees: 55.0,
        spinOutDegrees: 70.0,
        sweetSpotSteerSoftening: 0.72,
        sweetSpotCounterDamping: 1.15,
        carHalfWidth: 7.0,
        wallTapMargin: 4.5,
        wallBounceSpeedRetention: 0.68,
        nitroSpeedMultiplier: 1.32,
        nitroAccelBonus: 88.0
    )

    public init(
        maxSpeed: Double,
        minSpeed: Double,
        handbrakeMinSpeed: Double = 24.0,
        accelRate: Double,
        driftDragFactor: Double,
        handbrakeDragFactor: Double,
        baseTurnRate: Double,
        flickYawBoost: Double,
        velocityFollowRate: Double,
        gripRecoveryRate: Double,
        minDriftGrip: Double,
        sweetSpotMinDegrees: Double,
        sweetSpotMaxDegrees: Double,
        spinOutDegrees: Double,
        sweetSpotSteerSoftening: Double,
        sweetSpotCounterDamping: Double,
        carHalfWidth: Double,
        wallTapMargin: Double,
        wallBounceSpeedRetention: Double,
        nitroSpeedMultiplier: Double = 1.32,
        nitroAccelBonus: Double = 88.0
    ) {
        self.maxSpeed = maxSpeed
        self.minSpeed = minSpeed
        self.handbrakeMinSpeed = handbrakeMinSpeed
        self.accelRate = accelRate
        self.driftDragFactor = driftDragFactor
        self.handbrakeDragFactor = handbrakeDragFactor
        self.baseTurnRate = baseTurnRate
        self.flickYawBoost = flickYawBoost
        self.velocityFollowRate = velocityFollowRate
        self.gripRecoveryRate = gripRecoveryRate
        self.minDriftGrip = minDriftGrip
        self.sweetSpotMinDegrees = sweetSpotMinDegrees
        self.sweetSpotMaxDegrees = sweetSpotMaxDegrees
        self.spinOutDegrees = spinOutDegrees
        self.sweetSpotSteerSoftening = sweetSpotSteerSoftening
        self.sweetSpotCounterDamping = sweetSpotCounterDamping
        self.carHalfWidth = carHalfWidth
        self.wallTapMargin = wallTapMargin
        self.wallBounceSpeedRetention = wallBounceSpeedRetention
        self.nitroSpeedMultiplier = nitroSpeedMultiplier
        self.nitroAccelBonus = nitroAccelBonus
    }
}

/// Deterministic 4-variable 2D slip-angle vehicle state (`carHeading`, `velocityAngle`, `slipAngle`, `grip`).
public struct CarState: Sendable, Equatable {
    public var position: Vec2
    /// Heading angle of the car body in radians.
    public var carHeading: Double
    /// Direction of travel in radians.
    public var velocityAngle: Double
    /// Signed slip angle (`carHeading - velocityAngle`) in radians.
    public var slipAngle: Double
    /// Dynamic rear-tire grip coefficient in `[minDriftGrip, 1.0]`.
    public var grip: Double
    public var speed: Double
    public var trackSegmentIndex: Int

    public var slipDegrees: Double {
        Math2D.radiansToDegrees(slipAngle)
    }

    public var absSlipDegrees: Double {
        abs(slipDegrees)
    }

    public init(
        position: Vec2,
        carHeading: Double,
        velocityAngle: Double,
        slipAngle: Double = 0,
        grip: Double = 1.0,
        speed: Double = 88.0,
        trackSegmentIndex: Int = 0
    ) {
        self.position = position
        self.carHeading = carHeading
        self.velocityAngle = velocityAngle
        self.slipAngle = slipAngle
        self.grip = grip
        self.speed = speed
        self.trackSegmentIndex = trackSegmentIndex
    }
}

public struct PhysicsStepResult: Sendable, Equatable {
    public let query: TrackQuery
    public let isDrifting: Bool
    public let isInSweetSpot: Bool
    public let didSpinOut: Bool
    public let didHitWall: Bool
    public let didHitObstacle: Bool
    public let hitObstacleID: Int?
    public let isWallTapping: Bool
    public let wallContactPoint: Vec2?

    public init(
        query: TrackQuery,
        isDrifting: Bool,
        isInSweetSpot: Bool,
        didSpinOut: Bool,
        didHitWall: Bool,
        didHitObstacle: Bool = false,
        hitObstacleID: Int? = nil,
        isWallTapping: Bool,
        wallContactPoint: Vec2?
    ) {
        self.query = query
        self.isDrifting = isDrifting
        self.isInSweetSpot = isInSweetSpot
        self.didSpinOut = didSpinOut
        self.didHitWall = didHitWall
        self.didHitObstacle = didHitObstacle
        self.hitObstacleID = hitObstacleID
        self.isWallTapping = isWallTapping
        self.wallContactPoint = wallContactPoint
    }
}

public enum DriftPhysics {
    /// Deterministic fixed-step simulation rate (60Hz) used by PK and fixed-step runs.
    public static let fixedSimulationRateHz: Int = FixedTimestep.simulationRateHz
    /// Exact fixed simulation step duration (`1 / 60` s).
    public static let fixedStepDt: Double = FixedTimestep.stepDt
    /// Physics version identifier exchanged during PK version handshake.
    public static let physicsVersion: UInt16 = FixedTimestep.physicsVersion

    /// Advances the deterministic 2D slip-angle simulation by one exact fixed 60Hz tick.
    public static func stepFixed(
        state: inout CarState,
        input: SteeringFrame,
        track: DailyTouge,
        config: DriftPhysicsConfig = .default,
        externalSpeedMultiplier: Double = 1.0,
        ignoredObstacleIDs: Set<Int> = []
    ) -> PhysicsStepResult {
        step(
            state: &state,
            input: input,
            dt: fixedStepDt,
            track: track,
            config: config,
            externalSpeedMultiplier: externalSpeedMultiplier,
            ignoredObstacleIDs: ignoredObstacleIDs
        )
    }

    /// Advances the deterministic 2D slip-angle simulation by `dt` seconds.
    public static func step(
        state: inout CarState,
        input: SteeringFrame,
        dt: Double,
        track: DailyTouge,
        config: DriftPhysicsConfig = .default,
        externalSpeedMultiplier: Double = 1.0,
        ignoredObstacleIDs: Set<Int> = []
    ) -> PhysicsStepResult {
        let clampedDt = Math2D.clamp(dt, min: 1.0 / 240.0, max: 1.0 / 20.0)
        let steer = Math2D.clamp(input.steering, min: -1.0, max: 1.0)
        let currentSlipDeg = abs(Math2D.radiansToDegrees(state.slipAngle))
        let wasInSweetSpot = currentSlipDeg >= config.sweetSpotMinDegrees
            && currentSlipDeg <= config.sweetSpotMaxDegrees

        // Sample current road surface for grip & drag modulation (Phase 2).
        let currentQuery = track.query(point: state.position, hintIndex: state.trackSegmentIndex)
        let surface = currentQuery.surface
        let surfaceGrip = surface.gripMultiplier
        let surfaceDrag = surface.dragMultiplier

        // 1. Update dynamic rear-tire grip (modulated by road surface: wet / gravel / ice).
        var targetGrip = 1.0 * surfaceGrip
        let effectiveMinGrip = max(0.14, config.minDriftGrip * surfaceGrip)
        if input.handbrake {
            targetGrip = effectiveMinGrip
        } else if abs(input.flickImpulse) > 0.1 {
            targetGrip = effectiveMinGrip + 0.08 * surfaceGrip
        } else if abs(steer) > 0.55 || currentSlipDeg >= 16.0 {
            let slipFactor = Math2D.clamp(currentSlipDeg / 48.0, min: 0, max: 1)
            targetGrip = Math2D.lerp(0.62 * surfaceGrip, effectiveMinGrip + 0.10 * surfaceGrip, t: slipFactor)
        }

        let gripRate = targetGrip < state.grip ? config.gripRecoveryRate * 2.6 : (config.gripRecoveryRate * surfaceGrip)
        state.grip = Math2D.clamp(
            state.grip + (targetGrip - state.grip) * min(1.0, gripRate * clampedDt),
            min: effectiveMinGrip,
            max: max(effectiveMinGrip, surfaceGrip)
        )

        // 2. Compute yaw rate with 20°-55° sweet-spot assist.
        let steerScale = wasInSweetSpot ? config.sweetSpotSteerSoftening : 1.0
        var yawRate = steer * config.baseTurnRate * steerScale
        if abs(input.flickImpulse) > 0.1 {
            yawRate += input.flickImpulse * config.flickYawBoost
        }
        if input.handbrake && abs(steer) > 0.05 {
            yawRate *= 1.32
        }

        if wasInSweetSpot {
            // Gentle counter-damping keeps the car locked smoothly inside the 20°-55° drift pocket.
            let targetSlipRad = Math2D.degreesToRadians(34.0) * (state.slipAngle >= 0 ? 1.0 : -1.0)
            let slipError = Math2D.normalizeAngle(targetSlipRad - state.slipAngle)
            yawRate += slipError * config.sweetSpotCounterDamping
        }

        state.carHeading = Math2D.normalizeAngle(state.carHeading + yawRate * clampedDt)

        // 3. Velocity direction chases car heading based on dynamic rear grip.
        let headingDelta = Math2D.normalizeAngle(state.carHeading - state.velocityAngle)
        let follow = min(1.0, config.velocityFollowRate * state.grip * clampedDt)
        state.velocityAngle = Math2D.normalizeAngle(state.velocityAngle + headingDelta * follow)
        state.slipAngle = Math2D.normalizeAngle(state.carHeading - state.velocityAngle)

        // 4. Spin-out detection (> 70°) — forgiving recovery, never stops the run.
        let postSlipDeg = abs(Math2D.radiansToDegrees(state.slipAngle))
        var didSpinOut = false
        if postSlipDeg > config.spinOutDegrees {
            didSpinOut = true
            state.speed = max(config.minSpeed, state.speed * 0.72)
            // Pull heading partially back toward velocity so the car recovers cleanly.
            let sign: Double = state.slipAngle >= 0 ? 1.0 : -1.0
            state.carHeading = Math2D.normalizeAngle(
                state.velocityAngle + sign * Math2D.degreesToRadians(36.0)
            )
            state.slipAngle = Math2D.normalizeAngle(state.carHeading - state.velocityAngle)
            state.grip = max(state.grip, 0.65)
        }

        // 5. Global auto-throttle (cut while handbrake is held) + natural drift drag + surface drag + Nitro/Boost.
        let slipNorm = Math2D.clamp(abs(Math2D.radiansToDegrees(state.slipAngle)) / 60.0, min: 0, max: 1)
        var accel: Double = input.handbrake ? 0.0 : (config.accelRate * (1.0 - 0.55 * slipNorm))
        accel -= slipNorm * slipNorm * config.driftDragFactor * surfaceDrag
        if surfaceDrag > 1.01 {
            accel -= (surfaceDrag - 1.0) * 65.0
        }
        if input.handbrake {
            accel -= config.handbrakeDragFactor
        }
        let boostMult = max(1.0, externalSpeedMultiplier)
        let effectiveNitro = input.nitroBoost || boostMult > 1.01
        if input.nitroBoost {
            accel += config.nitroAccelBonus
        } else if boostMult > 1.01 {
            accel += config.nitroAccelBonus * 0.72
        }
        let targetMaxSpeed = input.nitroBoost
            ? (config.maxSpeed * max(config.nitroSpeedMultiplier, boostMult))
            : (config.maxSpeed * boostMult)
        let floorSpeed = input.handbrake ? config.handbrakeMinSpeed : min(state.speed, config.minSpeed)
        if !effectiveNitro && state.speed > config.maxSpeed {
            // Smoothly bleed excess post-boost speed back down to standard top speed.
            state.speed = max(config.maxSpeed, state.speed - 56.0 * clampedDt)
        } else {
            state.speed = Math2D.clamp(state.speed + accel * clampedDt, min: floorSpeed, max: targetMaxSpeed)
        }

        // 6. Integrate position and resolve forgiving guardrail collision.
        let velocity = Vec2.fromAngle(state.velocityAngle, length: state.speed)
        state.position = state.position + velocity * clampedDt

        var query = track.query(point: state.position, hintIndex: state.trackSegmentIndex)
        state.trackSegmentIndex = query.segmentIndex

        var didHitWall = false
        var didHitObstacle = false
        var hitObstacleID: Int? = nil
        var isWallTapping = false
        var wallContact: Vec2? = nil

        // 6b. Check road barrier / cone obstacle collision with open-lane deflection (anti-stuck).
        for obs in track.obstacles {
            guard !ignoredObstacleIDs.contains(obs.id) else { continue }
            guard abs(obs.distance - query.distanceAlongTrack) <= obs.radius + 14.0 else { continue }
            let delta = state.position - obs.position
            let minDist = obs.radius + config.carHalfWidth
            let distSq = delta.lengthSquared
            if distSq < minDist * minDist {
                didHitObstacle = true
                hitObstacleID = obs.id
                let openSide: Double = obs.lateralOffset >= 0 ? -1.0 : 1.0
                let radialDir = distSq > 1e-6 ? (delta / distSq.squareRoot()) : (query.normal * openSide)
                let blendedPush = (radialDir + query.normal * (openSide * 1.15) + query.tangent * 0.35).normalized
                state.position = obs.position + blendedPush * (minDist + 2.5)

                // Deflect heading & velocity smoothly toward the open lane so the car never wedges into the barrier.
                let tangentAngle = query.tangent.angle
                let deflectAngle = Math2D.normalizeAngle(tangentAngle + openSide * Math2D.degreesToRadians(14.0))
                state.velocityAngle = deflectAngle
                state.carHeading = Math2D.normalizeAngle(
                    state.velocityAngle + Math2D.normalizeAngle(state.carHeading - state.velocityAngle) * 0.35
                )
                state.slipAngle = Math2D.normalizeAngle(state.carHeading - state.velocityAngle)
                let obsFloor = min(state.speed, config.minSpeed)
                state.speed = max(obsFloor, state.speed * 0.65)
                state.grip = max(state.grip, 0.72)
                wallContact = obs.position
                query = track.query(point: state.position, hintIndex: state.trackSegmentIndex)
                state.trackSegmentIndex = query.segmentIndex
                break
            }
        }

        let maxLateral = max(4.0, query.halfWidth - config.carHalfWidth)
        if abs(query.lateralOffset) > maxLateral {
            didHitWall = true
            let side: Double = query.lateralOffset >= 0 ? 1.0 : -1.0
            let clampedOffset = side * (maxLateral - 1.5)
            state.position = query.centerlinePoint + query.normal * clampedOffset
            wallContact = query.centerlinePoint + query.normal * (side * query.halfWidth)

            // Deflect velocity & heading gently inward along the track tangent.
            let tangentAngle = query.tangent.angle
            let inwardBias = -side * Math2D.degreesToRadians(12.0)
            let safeAngle = Math2D.normalizeAngle(tangentAngle + inwardBias)
            state.velocityAngle = safeAngle
            state.carHeading = Math2D.normalizeAngle(
                state.velocityAngle + Math2D.normalizeAngle(state.carHeading - state.velocityAngle) * 0.35
            )
            state.slipAngle = Math2D.normalizeAngle(state.carHeading - state.velocityAngle)
            state.speed = max(config.minSpeed, state.speed * config.wallBounceSpeedRetention)
            state.grip = max(state.grip, 0.72)

            query = track.query(point: state.position, hintIndex: state.trackSegmentIndex)
            state.trackSegmentIndex = query.segmentIndex
        } else {
            let finalSlipDeg = abs(Math2D.radiansToDegrees(state.slipAngle))
            let clearanceFromCar = query.wallClearance - config.carHalfWidth
            if finalSlipDeg >= 18.0 && clearanceFromCar <= config.wallTapMargin {
                isWallTapping = true
                let side: Double = query.lateralOffset >= 0 ? 1.0 : -1.0
                wallContact = query.centerlinePoint + query.normal * (side * query.halfWidth)
            }
        }

        let finalSlipDeg = abs(Math2D.radiansToDegrees(state.slipAngle))
        let isInSweetSpot = finalSlipDeg >= config.sweetSpotMinDegrees
            && finalSlipDeg <= config.sweetSpotMaxDegrees
        let isDrifting = finalSlipDeg >= 14.0

        return PhysicsStepResult(
            query: query,
            isDrifting: isDrifting,
            isInSweetSpot: isInSweetSpot,
            didSpinOut: didSpinOut,
            didHitWall: didHitWall,
            didHitObstacle: didHitObstacle,
            hitObstacleID: hitObstacleID,
            isWallTapping: isWallTapping,
            wallContactPoint: wallContact
        )
    }
}
