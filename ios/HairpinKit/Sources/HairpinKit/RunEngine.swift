import Foundation

public enum SkidColorState: String, Sendable, Equatable, Codable {
    case normal
    case apexGold
    case wallRed
}

public struct SkidSegment: Sendable, Equatable {
    public let leftStart: Vec2
    public let leftEnd: Vec2
    public let rightStart: Vec2
    public let rightEnd: Vec2
    public let color: SkidColorState
    public let createdAt: Double
}

public struct SparkParticle: Sendable, Equatable {
    public var position: Vec2
    public var velocity: Vec2
    public var remainingLife: Double
    public var isGold: Bool
}

/// Downsampled trace point for rendering the Result & Home mini-track silhouette.
public struct TraceSample: Sendable, Equatable, Codable {
    public let x: Double
    public let y: Double
    public let isApex: Bool

    public init(x: Double, y: Double, isApex: Bool) {
        self.x = x
        self.y = y
        self.isApex = isApex
    }
}

public struct RunSummary: Sendable, Equatable, Codable {
    public let seed: DailySeed
    public let score: Int
    public let maxCombo: Int
    public let maxSlipDegrees: Int
    public let apexCount: Int
    public let wallTapCount: Int
    public let driftChainCount: Int
    public let wallHitCount: Int
    public let nitroCount: Int
    public let mode: ControlMode
    public let inputSource: InputSource
    public let runMode: RunMode
    public let elapsedTime: Double
    public let starsEarned: Int
    public let trace: [TraceSample]
    public let ghost: GhostRecording?

    private enum CodingKeys: String, CodingKey {
        case seed, score, maxCombo, maxSlipDegrees, apexCount, wallTapCount, driftChainCount, wallHitCount, nitroCount, mode, inputSource, runMode, elapsedTime, starsEarned, trace, ghost
    }

    public init(
        seed: DailySeed,
        score: Int,
        maxCombo: Int,
        maxSlipDegrees: Int,
        apexCount: Int,
        wallTapCount: Int,
        driftChainCount: Int = 0,
        wallHitCount: Int = 0,
        nitroCount: Int = 0,
        mode: ControlMode,
        inputSource: InputSource? = nil,
        runMode: RunMode = .scoreAttack30s,
        elapsedTime: Double = RunEngine.runDuration,
        starsEarned: Int = 0,
        trace: [TraceSample],
        ghost: GhostRecording? = nil
    ) {
        self.seed = seed
        self.score = score
        self.maxCombo = maxCombo
        self.maxSlipDegrees = maxSlipDegrees
        self.apexCount = apexCount
        self.wallTapCount = wallTapCount
        self.driftChainCount = driftChainCount
        self.wallHitCount = wallHitCount
        self.nitroCount = nitroCount
        self.mode = mode
        self.inputSource = inputSource ?? InputSource.watchStandalone(mode: mode)
        self.runMode = runMode
        self.elapsedTime = elapsedTime
        self.starsEarned = starsEarned
        self.trace = trace
        self.ghost = ghost
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.seed = try container.decode(DailySeed.self, forKey: .seed)
        self.score = try container.decode(Int.self, forKey: .score)
        self.maxCombo = try container.decode(Int.self, forKey: .maxCombo)
        self.maxSlipDegrees = try container.decode(Int.self, forKey: .maxSlipDegrees)
        self.apexCount = try container.decode(Int.self, forKey: .apexCount)
        self.wallTapCount = try container.decode(Int.self, forKey: .wallTapCount)
        self.driftChainCount = try container.decodeIfPresent(Int.self, forKey: .driftChainCount) ?? 0
        self.wallHitCount = try container.decodeIfPresent(Int.self, forKey: .wallHitCount) ?? 0
        self.nitroCount = try container.decodeIfPresent(Int.self, forKey: .nitroCount) ?? 0
        self.mode = try container.decode(ControlMode.self, forKey: .mode)
        self.inputSource = try container.decodeIfPresent(InputSource.self, forKey: .inputSource)
            ?? InputSource.watchStandalone(mode: self.mode)
        self.runMode = try container.decodeIfPresent(RunMode.self, forKey: .runMode) ?? .scoreAttack30s
        self.elapsedTime = try container.decodeIfPresent(Double.self, forKey: .elapsedTime) ?? RunEngine.runDuration
        self.starsEarned = try container.decodeIfPresent(Int.self, forKey: .starsEarned) ?? 0
        self.trace = try container.decode([TraceSample].self, forKey: .trace)
        self.ghost = try container.decodeIfPresent(GhostRecording.self, forKey: .ghost)
    }
}

/// Orchestrates a complete Daily Touge (30s) or Campaign Time Trial run: physics, scoring,
/// combos, Apex Exit Boost, skid/spark ring buffers, look-ahead camera, and throttled haptics.
public struct RunEngine: Sendable {
    public static let fixedSimulationRateHz: Int = FixedTimestep.simulationRateHz
    public static let fixedStepDt: Double = FixedTimestep.stepDt
    public static let physicsVersion: UInt16 = FixedTimestep.physicsVersion

    public static let runDuration: Double = 30.0
    public static let defaultScoreAttackDuration: Double = 180.0
    public static let maxTimeTrialDuration: Double = 600.0
    public static let finishRolloutDuration: Double = 1.35
    public static let obstacleHitCooldown: Double = 0.65
    public static let stuckResetThresholdSeconds: Double = 1.5
    public static let nitroDuration: Double = 1.5
    public static let apexExitBoostDuration: Double = 0.65
    public static let apexExitBoostMultiplier: Double = 1.18
    public static let boostPadDuration: Double = 0.85
    public static let boostPadMultiplier: Double = 1.28
    public static let nitroReadyThreshold: Double = 1.0
    public static let maxSkidSegments: Int = 110
    public static let maxSparks: Int = 24
    public static let comboLadder: [Int] = [1, 2, 3, 5]

    public let track: DailyTouge
    public let mode: ControlMode
    public let inputSource: InputSource
    public let runMode: RunMode
    public let scoreAttackDuration: Double
    public let finishRolloutDuration: Double
    public let starThresholds: StarThresholds?
    public let physicsConfig: DriftPhysicsConfig

    public private(set) var car: CarState
    public private(set) var tick: UInt32 = 0
    public private(set) var elapsedTime: Double = 0
    public private(set) var isCrossingFinish: Bool = false
    public private(set) var rolloutElapsed: Double = 0
    public private(set) var isFinished: Bool = false
    public private(set) var didAutoResetCount: Int = 0

    public private(set) var score: Int = 0
    public private(set) var combo: Int = 1
    public private(set) var maxCombo: Int = 1
    public private(set) var maxSlipDegrees: Double = 0
    public private(set) var apexCount: Int = 0
    public private(set) var wallTapCount: Int = 0
    public private(set) var driftChainCount: Int = 0
    public private(set) var wallHitCount: Int = 0
    /// Drift-charged nitro gauge in `[0, 1]`.
    public private(set) var nitroCharge: Double = 0
    /// Remaining burst duration in seconds (`> 0` while Nitro Boost is active).
    public private(set) var nitroRemaining: Double = 0
    public private(set) var nitroCount: Int = 0

    public var isNitroReady: Bool {
        nitroCharge >= Self.nitroReadyThreshold && nitroRemaining <= 0
    }

    public var isNitroActive: Bool {
        nitroRemaining > 0
    }

    /// Remaining Apex Exit Boost duration in seconds (`> 0` right after clipping an apex).
    public private(set) var apexExitBoostRemaining: Double = 0
    /// Remaining on-road Boost Pad surge duration in seconds.
    public private(set) var boostPadRemaining: Double = 0

    public var isApexBoostActive: Bool {
        apexExitBoostRemaining > 0
    }

    public var isBoostPadActive: Bool {
        boostPadRemaining > 0
    }

    public var activeSurface: SurfaceType {
        lastQuery.surface
    }

    /// Countdown (> 0) for red HUD flash after a wall hit or spin-out.
    public private(set) var wallAlertTimer: Double = 0
    /// Countdown (> 0) for golden apex highlight feedback.
    public private(set) var apexGlowTimer: Double = 0
    public private(set) var lastQuery: TrackQuery
    public private(set) var lastSteering: Double = 0
    public private(set) var isInSweetSpot: Bool = false

    public private(set) var skidSegments: [SkidSegment] = []
    public private(set) var sparks: [SparkParticle] = []
    public private(set) var traceSamples: [TraceSample] = []
    public private(set) var ghostFrames: [GhostFrame] = []

    private var hapticPlanner: HapticPlanner
    private var comboStepIndex: Int = 0
    private var scoreRemainder: Double = 0
    private var wasDrifting: Bool = false
    private var lastDriftSign: Double = 0
    private var timeSinceDrift: Double = 99
    private var kissedApexIDs: Set<Int> = []
    private var triggeredBoostPadIDs: Set<Int> = []
    private var lastWallTapTime: Double = -10
    private var lastWallHitCountTime: Double = -10
    private var lastSlideHapticTime: Double = -10
    private var lastTraceSampleTime: Double = -10
    private var lastGhostSampleTime: Double = -10
    private var previousLeftWheel: Vec2?
    private var previousRightWheel: Vec2?
    private var sparkRng: SplitMix64
    private var obstacleCooldowns: [Int: Double] = [:]
    private var stuckAnchorDistance: Double = 0
    private var stuckTimer: Double = 0
    private var lockedSummary: RunSummary?

    public var remainingTime: Double {
        switch runMode {
        case .scoreAttack30s:
            return max(0, scoreAttackDuration - elapsedTime)
        case .timeTrial:
            return elapsedTime
        }
    }

    public init(
        track: DailyTouge,
        mode: ControlMode,
        inputSource: InputSource? = nil,
        runMode: RunMode = .scoreAttack30s,
        scoreAttackDuration: Double = RunEngine.runDuration,
        finishRolloutDuration: Double = RunEngine.finishRolloutDuration,
        starThresholds: StarThresholds? = nil,
        physicsConfig: DriftPhysicsConfig = .default,
        hapticInterval: Double = 0.095,
        initialLateralOffset: Double = 0
    ) {
        self.track = track
        self.mode = mode
        self.inputSource = inputSource ?? InputSource.watchStandalone(mode: mode)
        self.runMode = runMode
        self.scoreAttackDuration = max(10.0, scoreAttackDuration)
        self.finishRolloutDuration = max(0.0, finishRolloutDuration)
        self.starThresholds = starThresholds
        self.physicsConfig = physicsConfig
        self.hapticPlanner = HapticPlanner(minInterval: hapticInterval)
        self.sparkRng = SplitMix64(seed: UInt64(bitPattern: Int64(track.seed.rawValue)) ^ 0x535041524B)

        let startPoint = track.points.isEmpty
            ? TrackPoint(
                position: .zero,
                tangent: Vec2(x: 0, y: -1),
                normal: Vec2(x: 1, y: 0),
                distance: 0,
                curvature: 0
            )
            : track.sample(atDistance: track.startDistance)
        let startHeading = startPoint.tangent.angle
        let maxStartOffset = max(0, startPoint.halfWidth - physicsConfig.carHalfWidth - 1.0)
        let clampedOffset = Math2D.clamp(initialLateralOffset, min: -maxStartOffset, max: maxStartOffset)
        let startPosition = startPoint.position + startPoint.normal * clampedOffset
        let initialQuery = track.query(point: startPosition, hintIndex: 0)
        self.car = CarState(
            position: startPosition,
            carHeading: startHeading,
            velocityAngle: startHeading,
            slipAngle: 0,
            grip: 1.0,
            speed: 86.0,
            trackSegmentIndex: initialQuery.segmentIndex
        )
        self.lastQuery = initialQuery
        self.stuckAnchorDistance = initialQuery.distanceAlongTrack
    }

    /// Steps the run forward by one exact fixed 60Hz tick and increments `tick`.
    @discardableResult
    public mutating func stepFixed(input: SteeringFrame) -> HapticCue? {
        guard !isFinished else { return nil }
        tick &+= 1
        return step(input: input, dt: Self.fixedStepDt)
    }

    /// Steps the run forward by `dt` seconds and returns any emitted haptic cue.
    @discardableResult
    public mutating func step(input: SteeringFrame, dt: Double) -> HapticCue? {
        guard !isFinished else { return nil }
        let clampedDt = Math2D.clamp(dt, min: 1.0 / 240.0, max: 1.0 / 20.0)

        if isCrossingFinish {
            stepFinishRollout(dt: clampedDt)
            return nil
        }

        switch runMode {
        case .scoreAttack30s:
            elapsedTime = min(scoreAttackDuration, elapsedTime + clampedDt)
        case .timeTrial:
            elapsedTime = min(Self.maxTimeTrialDuration, elapsedTime + clampedDt)
        }
        lastSteering = input.steering

        wallAlertTimer = max(0, wallAlertTimer - clampedDt)
        apexGlowTimer = max(0, apexGlowTimer - clampedDt)
        apexExitBoostRemaining = max(0, apexExitBoostRemaining - clampedDt)
        boostPadRemaining = max(0, boostPadRemaining - clampedDt)

        if !obstacleCooldowns.isEmpty {
            var updatedCooldowns: [Int: Double] = [:]
            updatedCooldowns.reserveCapacity(obstacleCooldowns.count)
            for (obsID, remaining) in obstacleCooldowns {
                let next = remaining - clampedDt
                if next > 0 {
                    updatedCooldowns[obsID] = next
                }
            }
            obstacleCooldowns = updatedCooldowns
        }

        if input.nitroBoost && isNitroReady {
            nitroRemaining = Self.nitroDuration
            nitroCharge = 0
            nitroCount += 1
            hapticPlanner.enqueue(.nitroBoost)
        }

        let effectiveInput = SteeringFrame(
            steering: input.steering,
            flickImpulse: input.flickImpulse,
            handbrake: input.handbrake,
            nitroBoost: isNitroActive
        )

        var externalBoost = 1.0
        if isApexBoostActive {
            externalBoost = max(externalBoost, Self.apexExitBoostMultiplier)
        }
        if isBoostPadActive {
            externalBoost = max(externalBoost, Self.boostPadMultiplier)
        }
        let result = DriftPhysics.step(
            state: &car,
            input: effectiveInput,
            dt: clampedDt,
            track: track,
            config: physicsConfig,
            externalSpeedMultiplier: externalBoost,
            ignoredObstacleIDs: Set(obstacleCooldowns.keys)
        )
        if let hitID = result.hitObstacleID {
            obstacleCooldowns[hitID] = Self.obstacleHitCooldown
        }
        lastQuery = result.query
        isInSweetSpot = result.isInSweetSpot

        // Stuck-car safety net: if the car makes <12u forward progress over 1.5s while not braking,
        // smoothly recenter it on the track centerline so it can never remain wedged.
        let forwardDelta = lastQuery.distanceAlongTrack - stuckAnchorDistance
        if forwardDelta >= 12.0 || input.handbrake {
            stuckAnchorDistance = lastQuery.distanceAlongTrack
            stuckTimer = 0
        } else {
            stuckTimer += clampedDt
            if stuckTimer >= Self.stuckResetThresholdSeconds {
                let safePt = track.sample(atDistance: lastQuery.distanceAlongTrack)
                car.position = safePt.position
                car.carHeading = safePt.tangent.angle
                car.velocityAngle = safePt.tangent.angle
                car.slipAngle = 0
                car.grip = 1.0
                car.speed = max(car.speed, physicsConfig.minSpeed)
                lastQuery = track.query(point: car.position, hintIndex: car.trackSegmentIndex)
                car.trackSegmentIndex = lastQuery.segmentIndex
                stuckAnchorDistance = lastQuery.distanceAlongTrack
                stuckTimer = 0
                didAutoResetCount += 1
            }
        }

        // Trigger on-road Boost Pad once per pad.
        if let pad = result.query.activeBoostPad, !triggeredBoostPadIDs.contains(pad.id) {
            triggeredBoostPadIDs.insert(pad.id)
            boostPadRemaining = Self.boostPadDuration
            score += 200 * combo
            hapticPlanner.enqueue(.nitroBoost)
            spawnSparks(at: pad.centerPoint, normal: result.query.normal, count: 6, isGold: true)
        }

        if isNitroActive {
            nitroRemaining = max(0, nitroRemaining - clampedDt)
        } else if result.isDrifting && !result.didHitWall && !result.didSpinOut {
            let chargeRate = result.isInSweetSpot ? 0.42 : 0.24
            nitroCharge = min(1.0, nitroCharge + chargeRate * clampedDt)
        }

        let slipDeg = car.absSlipDegrees
        if slipDeg > maxSlipDegrees {
            maxSlipDegrees = slipDeg
        }

        // 1. Wall hit / obstacle hit / spin-out resets combo (forgiving: never ends the run).
        if result.didHitWall || result.didHitObstacle || result.didSpinOut {
            resetCombo()
            if elapsedTime - lastWallHitCountTime >= 0.45 {
                lastWallHitCountTime = elapsedTime
                wallHitCount += 1
            }
            wallAlertTimer = 0.75
            hapticPlanner.enqueue(.wallHit)
            if let contact = result.wallContactPoint {
                spawnSparks(at: contact, normal: result.query.normal, count: 6, isGold: false)
            }
        }

        // 2. Drift initiation & Chained Drift transition detection.
        let driftSign: Double = car.slipAngle >= 0 ? 1.0 : -1.0
        if result.isDrifting {
            if !wasDrifting {
                hapticPlanner.enqueue(.driftStart)
                // Chained drift: transitioned directly from left to right (or vice versa) within 0.65s.
                if lastDriftSign != 0 && driftSign != lastDriftSign && timeSinceDrift <= 0.65 {
                    driftChainCount += 1
                    advanceCombo()
                    score += 180 * combo
                }
            } else if driftSign != lastDriftSign && lastDriftSign != 0 {
                // Direct pendulum transition without straightening out.
                driftChainCount += 1
                advanceCombo()
                score += 220 * combo
                hapticPlanner.enqueue(.driftStart)
            }
            lastDriftSign = driftSign
            timeSinceDrift = 0
        } else {
            timeSinceDrift += clampedDt
        }
        wasDrifting = result.isDrifting

        // 3. Apex Kiss detection (clip inner dashed apex zone while drifting -> grants Apex Exit Boost).
        var kissedThisFrame = false
        if let apex = result.query.activeApex, !kissedApexIDs.contains(apex.id) {
            let innerTargetOffset = apex.turnDirection * (result.query.halfWidth - 9.0)
            let distToInnerLine = abs(result.query.lateralOffset - innerTargetOffset)
            if distToInnerLine <= 13.0 && slipDeg >= 12.0 {
                kissedApexIDs.insert(apex.id)
                apexCount += 1
                advanceCombo()
                score += 450 * combo
                apexGlowTimer = 0.85
                apexExitBoostRemaining = Self.apexExitBoostDuration
                kissedThisFrame = true
                hapticPlanner.enqueue(.apexKiss)
                spawnSparks(at: apex.peakPoint, normal: result.query.normal, count: 5, isGold: true)
            }
        }

        // 4. Wall Tap bonus (rear bumper brushes outer guardrail while sliding without crashing).
        if result.isWallTapping && !result.didHitWall && (elapsedTime - lastWallTapTime) >= 0.45 {
            lastWallTapTime = elapsedTime
            wallTapCount += 1
            score += 240 * combo
            if let contact = result.wallContactPoint {
                spawnSparks(at: contact, normal: result.query.normal, count: 4, isGold: true)
            }
        }

        // 5. Continuous drift scoring + subtle slide texture haptic cadence.
        if result.isDrifting && !result.didHitWall && !result.didSpinOut {
            let sweetMultiplier = result.isInSweetSpot ? 1.55 : 1.0
            let pointsPerSec = (140.0 + slipDeg * 4.2) * Double(combo) * sweetMultiplier
            scoreRemainder += pointsPerSec * clampedDt
            let whole = Int(scoreRemainder)
            if whole > 0 {
                score += whole
                scoreRemainder -= Double(whole)
            }

            // Modulate slide texture cadence by slip angle (higher slip = crisper cadence).
            let cadence = Math2D.lerp(0.18, 0.095, t: Math2D.clamp((slipDeg - 14.0) / 40.0, min: 0, max: 1))
            if elapsedTime - lastSlideHapticTime >= cadence {
                lastSlideHapticTime = elapsedTime
                hapticPlanner.enqueue(.slideTexture)
            }
        }

        // 6. Update skid marks, sparks, and downsampled trace.
        updateSkidMarks(isDrifting: result.isDrifting, didHitWall: result.didHitWall)
        updateSparks(dt: clampedDt)
        if elapsedTime - lastTraceSampleTime >= 0.22 || kissedThisFrame {
            lastTraceSampleTime = elapsedTime
            traceSamples.append(TraceSample(
                x: car.position.x,
                y: car.position.y,
                isApex: apexGlowTimer > 0 || kissedThisFrame
            ))
        }
        if runMode == .timeTrial && (elapsedTime - lastGhostSampleTime >= 0.125 || isFinished) {
            lastGhostSampleTime = elapsedTime
            ghostFrames.append(GhostFrame(
                time: elapsedTime,
                x: car.position.x,
                y: car.position.y,
                heading: car.carHeading
            ))
        }

        switch runMode {
        case .scoreAttack30s:
            if elapsedTime >= scoreAttackDuration - 1e-9 {
                elapsedTime = scoreAttackDuration
                beginFinishRollout()
            }
        case .timeTrial:
            if result.query.isPastFinish || elapsedTime >= Self.maxTimeTrialDuration - 1e-9 {
                if elapsedTime >= Self.maxTimeTrialDuration - 1e-9 {
                    elapsedTime = Self.maxTimeTrialDuration
                }
                hapticPlanner.enqueue(.apexKiss)
                beginFinishRollout()
            }
        }

        return hapticPlanner.flush(at: elapsedTime)
    }

    private mutating func beginFinishRollout() {
        lockedSummary = buildSummarySnapshot()
        if finishRolloutDuration <= 1e-6 {
            isFinished = true
            isCrossingFinish = false
        } else {
            isCrossingFinish = true
            rolloutElapsed = 0
            nitroRemaining = 0
            apexExitBoostRemaining = 0
            boostPadRemaining = 0
        }
    }

    private mutating func stepFinishRollout(dt: Double) {
        rolloutElapsed += dt
        wallAlertTimer = max(0, wallAlertTimer - dt)
        apexGlowTimer = max(0, apexGlowTimer - dt)

        // Smooth inertia coast-down past the checkered line with throttle released.
        let tangentAngle = lastQuery.tangent.angle
        let velDelta = Math2D.normalizeAngle(tangentAngle - car.velocityAngle)
        car.velocityAngle = Math2D.normalizeAngle(car.velocityAngle + velDelta * min(1.0, 4.5 * dt))
        let headDelta = Math2D.normalizeAngle(car.velocityAngle - car.carHeading)
        car.carHeading = Math2D.normalizeAngle(car.carHeading + headDelta * min(1.0, 5.5 * dt))
        car.slipAngle = Math2D.normalizeAngle(car.carHeading - car.velocityAngle)
        car.speed = max(14.0, car.speed - 56.0 * dt)

        let velocity = Vec2.fromAngle(car.velocityAngle, length: car.speed)
        car.position = car.position + velocity * dt
        var query = track.query(point: car.position, hintIndex: car.trackSegmentIndex)
        let maxLateral = max(4.0, query.halfWidth - physicsConfig.carHalfWidth)
        if abs(query.lateralOffset) > maxLateral {
            let side: Double = query.lateralOffset >= 0 ? 1.0 : -1.0
            car.position = query.centerlinePoint + query.normal * (side * (maxLateral - 1.5))
            query = track.query(point: car.position, hintIndex: query.segmentIndex)
        }
        car.trackSegmentIndex = query.segmentIndex
        lastQuery = query
        isInSweetSpot = false
        updateSparks(dt: dt)

        if rolloutElapsed >= finishRolloutDuration {
            isCrossingFinish = false
            isFinished = true
        }
    }

    /// Computes camera focus point shifted ~25% ahead along the upcoming track tangent.
    public func cameraCenter(viewportHeight: Double) -> Vec2 {
        let lookAheadDistance = max(34.0, viewportHeight * 0.25)
        let aheadSample = track.sample(atDistance: lastQuery.distanceAlongTrack + lookAheadDistance * 0.85)
        let blendedTangent = Math2D.lerp(lastQuery.tangent, aheadSample.tangent, t: 0.5).normalized
        return car.position + blendedTangent * lookAheadDistance
    }

    /// Builds the final run summary for ResultView & persistence.
    public func makeSummary() -> RunSummary {
        lockedSummary ?? buildSummarySnapshot()
    }

    private func buildSummarySnapshot() -> RunSummary {
        let stars: Int
        if runMode == .timeTrial, let thresholds = starThresholds {
            stars = thresholds.stars(for: elapsedTime)
        } else {
            stars = 0
        }
        return RunSummary(
            seed: track.seed,
            score: score,
            maxCombo: maxCombo,
            maxSlipDegrees: Int(maxSlipDegrees.rounded()),
            apexCount: apexCount,
            wallTapCount: wallTapCount,
            driftChainCount: driftChainCount,
            wallHitCount: wallHitCount,
            nitroCount: nitroCount,
            mode: mode,
            inputSource: inputSource,
            runMode: runMode,
            elapsedTime: elapsedTime,
            starsEarned: stars,
            trace: normalizedTraceSamples(),
            ghost: runMode == .timeTrial && !ghostFrames.isEmpty ? GhostRecording(frames: ghostFrames) : nil
        )
    }

    // MARK: - Internal PK Collision Integration

    /// Applies a resolved 2D car-to-car collision without breaking active Combo.
    internal mutating func applyCarCollision(
        position: Vec2,
        velocityAngle: Double,
        speed: Double,
        contactPoint: Vec2,
        normal: Vec2
    ) {
        var resolvedPos = position
        var query = track.query(point: resolvedPos, hintIndex: car.trackSegmentIndex)
        let maxLateral = max(4.0, query.halfWidth - physicsConfig.carHalfWidth)
        if abs(query.lateralOffset) > maxLateral {
            let side: Double = query.lateralOffset >= 0 ? 1.0 : -1.0
            resolvedPos = query.centerlinePoint + query.normal * (side * (maxLateral - 1.0))
            query = track.query(point: resolvedPos, hintIndex: query.segmentIndex)
        }

        car.position = resolvedPos
        car.trackSegmentIndex = query.segmentIndex
        car.velocityAngle = Math2D.normalizeAngle(velocityAngle)
        car.speed = Math2D.clamp(
            speed,
            min: physicsConfig.minSpeed,
            max: physicsConfig.maxSpeed * physicsConfig.nitroSpeedMultiplier
        )

        // Keep slip angle within a recoverable pocket so a tandem bump never triggers a false spin-out.
        let rawSlip = Math2D.normalizeAngle(car.carHeading - car.velocityAngle)
        let maxSafeSlip = Math2D.degreesToRadians(
            max(physicsConfig.sweetSpotMaxDegrees, physicsConfig.spinOutDegrees - 12.0)
        )
        if abs(rawSlip) > maxSafeSlip {
            let clampedSlip = Math2D.clamp(rawSlip, min: -maxSafeSlip, max: maxSafeSlip)
            car.carHeading = Math2D.normalizeAngle(car.velocityAngle + clampedSlip)
            car.slipAngle = clampedSlip
        } else {
            car.slipAngle = rawSlip
        }

        lastQuery = query
        wallAlertTimer = max(wallAlertTimer, 0.35)
        spawnSparks(at: contactPoint, normal: normal, count: 6, isGold: false)
    }

    // MARK: - Private Helpers

    private mutating func advanceCombo() {
        if comboStepIndex < Self.comboLadder.count - 1 {
            comboStepIndex += 1
        }
        combo = Self.comboLadder[comboStepIndex]
        if combo > maxCombo {
            maxCombo = combo
        }
    }

    private mutating func resetCombo() {
        comboStepIndex = 0
        combo = Self.comboLadder[0]
    }

    private mutating func updateSkidMarks(isDrifting: Bool, didHitWall: Bool) {
        let forward = Vec2.fromAngle(car.carHeading)
        let right = forward.rightNormal
        let rearCenter = car.position - forward * 10.0
        let leftWheel = rearCenter - right * 5.0
        let rightWheel = rearCenter + right * 5.0

        if isDrifting || didHitWall {
            if let prevL = previousLeftWheel, let prevR = previousRightWheel {
                let color: SkidColorState
                if wallAlertTimer > 0 || didHitWall {
                    color = .wallRed
                } else if apexGlowTimer > 0 || isInSweetSpot {
                    color = .apexGold
                } else {
                    color = .normal
                }
                skidSegments.append(SkidSegment(
                    leftStart: prevL,
                    leftEnd: leftWheel,
                    rightStart: prevR,
                    rightEnd: rightWheel,
                    color: color,
                    createdAt: elapsedTime
                ))
                if skidSegments.count > Self.maxSkidSegments {
                    skidSegments.removeFirst(skidSegments.count - Self.maxSkidSegments)
                }
            }
            previousLeftWheel = leftWheel
            previousRightWheel = rightWheel
        } else {
            previousLeftWheel = nil
            previousRightWheel = nil
        }
    }

    private mutating func spawnSparks(at point: Vec2, normal: Vec2, count: Int, isGold: Bool) {
        for _ in 0..<count {
            let angle = normal.angle + sparkRng.nextRange(-1.2, 1.2)
            let speed = sparkRng.nextRange(28, 76)
            sparks.append(SparkParticle(
                position: point,
                velocity: Vec2.fromAngle(angle, length: speed),
                remainingLife: sparkRng.nextRange(0.16, 0.34),
                isGold: isGold
            ))
        }
        if sparks.count > Self.maxSparks {
            sparks.removeFirst(sparks.count - Self.maxSparks)
        }
    }

    private mutating func updateSparks(dt: Double) {
        var idx = 0
        while idx < sparks.count {
            sparks[idx].remainingLife -= dt
            if sparks[idx].remainingLife <= 0 {
                sparks.remove(at: idx)
            } else {
                sparks[idx].position = sparks[idx].position + sparks[idx].velocity * dt
                sparks[idx].velocity = sparks[idx].velocity * 0.90
                idx += 1
            }
        }
    }

    private func normalizedTraceSamples() -> [TraceSample] {
        guard !traceSamples.isEmpty else { return [] }
        // Rotate 90° to match DailyTouge.normalizedMiniPoints (left-to-right horizontal silhouette).
        let rotated = traceSamples.map { TraceSample(x: -$0.y, y: $0.x, isApex: $0.isApex) }
        var minX = Double.infinity
        var maxX = -Double.infinity
        var minY = Double.infinity
        var maxY = -Double.infinity
        for p in rotated {
            minX = min(minX, p.x)
            maxX = max(maxX, p.x)
            minY = min(minY, p.y)
            maxY = max(maxY, p.y)
        }
        let spanX = max(1e-3, maxX - minX)
        let spanY = max(1e-3, maxY - minY)
        return rotated.map { p in
            TraceSample(
                x: (p.x - minX) / spanX,
                y: (p.y - minY) / spanY,
                isApex: p.isApex
            )
        }
    }

    // MARK: - Host-Authoritative Guest Sync Helpers

    /// Applies reconciled physics pose from the Host onto a Guest-rendered `RunEngine`.
    public mutating func applyReconciledCar(_ newCar: CarState) {
        let query = track.query(point: newCar.position, hintIndex: car.trackSegmentIndex)
        var resolved = newCar
        resolved.trackSegmentIndex = query.segmentIndex
        car = resolved
        lastQuery = query
    }

    /// Adopts Host-authoritative HUD & scoring metrics verbatim so Guest never diverges from Host.
    public mutating func applyAuthoritativeMetrics(from snapshot: PKCarSnapshot) {
        score = snapshot.score
        combo = snapshot.combo
        maxCombo = snapshot.maxCombo
        apexCount = snapshot.apexCount
        elapsedTime = snapshot.elapsedTime
        nitroCharge = snapshot.nitroCharge
        nitroRemaining = snapshot.nitroRemaining
        isInSweetSpot = snapshot.isInSweetSpot
        isFinished = snapshot.isFinished
        boostPadRemaining = snapshot.isBoostPadActive ? max(boostPadRemaining, 0.1) : 0
        apexExitBoostRemaining = snapshot.isApexBoostActive ? max(apexExitBoostRemaining, 0.1) : 0
    }

    /// Restores Host-authoritative HUD metrics after a local Guest prediction physics step.
    public mutating func restoreAuthoritativeMetrics(
        score: Int,
        combo: Int,
        maxCombo: Int,
        apexCount: Int,
        elapsedTime: Double,
        nitroCharge: Double,
        nitroRemaining: Double,
        isFinished: Bool
    ) {
        self.score = score
        self.combo = combo
        self.maxCombo = maxCombo
        self.apexCount = apexCount
        self.elapsedTime = elapsedTime
        self.nitroCharge = nitroCharge
        self.nitroRemaining = nitroRemaining
        self.isFinished = isFinished
    }
}
