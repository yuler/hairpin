import Foundation

public enum ControlMode: String, Sendable, Equatable, Codable, CaseIterable {
    case crown
    case roll

    public var toggled: ControlMode {
        self == .crown ? .roll : .crown
    }
}

public struct SteeringFrame: Sendable, Equatable {
    /// Normalized steering command in `[-1, 1]` (-1 = full left, +1 = full right).
    public let steering: Double
    /// Signed drift-initiation flick impulse (`-1` left flick, `0` none, `+1` right flick).
    public let flickImpulse: Double
    public let handbrake: Bool
    /// Requests or maintains Nitro Boost when charged/active.
    public let nitroBoost: Bool

    public init(
        steering: Double,
        flickImpulse: Double = 0,
        handbrake: Bool = false,
        nitroBoost: Bool = false
    ) {
        self.steering = steering
        self.flickImpulse = flickImpulse
        self.handbrake = handbrake
        self.nitroBoost = nitroBoost
    }
}

/// Digital Crown steering processor with rate/damped auto-centering, non-linear center precision, and flick-to-drift detection.
public struct CrownSteeringFilter: Sendable, Equatable {
    public static let baseSensitivity: Double = 0.17

    public var steering: Double = 0
    public var sensitivity: Double
    public var autoCenterRate: Double
    public var flickRateThreshold: Double

    public init(
        sensitivity: Double = CrownSteeringFilter.baseSensitivity,
        autoCenterRate: Double = 4.6,
        flickRateThreshold: Double = 14.0
    ) {
        self.sensitivity = sensitivity
        self.autoCenterRate = autoCenterRate
        self.flickRateThreshold = flickRateThreshold
    }

    public init(
        sensitivityScale: Double,
        autoCenterRate: Double = 4.6,
        flickRateThreshold: Double = 14.0
    ) {
        let clampedScale = HairpinPreferences.clampedCrownSensitivity(sensitivityScale)
        self.init(
            sensitivity: Self.baseSensitivity * clampedScale,
            autoCenterRate: autoCenterRate,
            flickRateThreshold: flickRateThreshold
        )
    }

    public mutating func reset() {
        steering = 0
    }

    /// Processes a per-frame Digital Crown delta and returns normalized steering + flick impulse.
    public mutating func update(
        crownDelta: Double,
        dt: Double,
        handbrake: Bool = false
    ) -> SteeringFrame {
        let clampedDt = max(1e-4, dt)
        let deltaSteer = crownDelta * sensitivity

        if abs(crownDelta) > 1e-5 {
            steering = Math2D.clamp(steering + deltaSteer, min: -1.0, max: 1.0)
        } else {
            // Exponentially damped return to center when the user releases the Crown.
            let decay = exp(-autoCenterRate * clampedDt)
            steering *= decay
            if abs(steering) < 0.005 {
                steering = 0
            }
        }

        let rate = abs(crownDelta) / clampedDt
        let flick: Double
        if rate >= flickRateThreshold {
            flick = crownDelta > 0 ? 1.0 : -1.0
        } else {
            flick = 0
        }

        let curvedSteering = Self.applyPrecisionCurve(steering)
        return SteeringFrame(steering: curvedSteering, flickImpulse: flick, handbrake: handbrake)
    }

    /// Soft non-linear response curve: gentle precision near center, full lock at extremes.
    public static func applyPrecisionCurve(_ raw: Double) -> Double {
        let clamped = Math2D.clamp(raw, min: -1.0, max: 1.0)
        let sign: Double = clamped >= 0 ? 1.0 : -1.0
        return sign * pow(abs(clamped), 1.25)
    }
}

/// Single-axis wrist roll steering processor with `(0, 0)` auto-calibration and ±25° full lock.
public struct RollSteeringFilter: Sendable, Equatable {
    public var neutralRoll: Double = 0
    public var isCalibrated: Bool = false
    public var maxRollDegrees: Double
    public var deadzoneDegrees: Double
    public var flickVelocityDegPerSec: Double
    public var calibrationHoldDuration: Double

    private var lastRoll: Double?
    private var steadyTime: Double = 0
    private var calibrationSum: Double = 0
    private var calibrationCount: Int = 0
    private var calibrationAnchor: Double?

    public init(
        maxRollDegrees: Double = 30.0,
        deadzoneDegrees: Double = 2.8,
        flickVelocityDegPerSec: Double = 125.0,
        calibrationHoldDuration: Double = 1.1
    ) {
        self.maxRollDegrees = maxRollDegrees
        self.deadzoneDegrees = deadzoneDegrees
        self.flickVelocityDegPerSec = flickVelocityDegPerSec
        self.calibrationHoldDuration = calibrationHoldDuration
    }

    public var calibrationProgress: Double {
        guard !isCalibrated else { return 1.0 }
        return Math2D.clamp(steadyTime / max(0.1, calibrationHoldDuration), min: 0, max: 1)
    }

    public mutating func resetCalibration() {
        neutralRoll = 0
        isCalibrated = false
        lastRoll = nil
        steadyTime = 0
        calibrationSum = 0
        calibrationCount = 0
        calibrationAnchor = nil
    }

    /// Explicitly locks the current wrist roll (in radians) as `(0, 0)` neutral pose.
    public mutating func lockNeutral(rollRadians: Double) {
        neutralRoll = rollRadians
        isCalibrated = true
        steadyTime = calibrationHoldDuration
        lastRoll = rollRadians
    }

    /// Feeds a roll sample during the Ready calibration screen.
    /// Returns normalized roll offset in `[-1, 1]` relative to current anchor for live UI feedback.
    public mutating func updateCalibration(rollRadians: Double, dt: Double) -> Double {
        let clampedDt = max(1e-4, dt)
        if let anchor = calibrationAnchor {
            let driftDeg = abs(Math2D.radiansToDegrees(Math2D.normalizeAngle(rollRadians - anchor)))
            if driftDeg <= 6.5 {
                steadyTime += clampedDt
                calibrationSum += rollRadians
                calibrationCount += 1
                if steadyTime >= calibrationHoldDuration {
                    neutralRoll = calibrationSum / Double(max(1, calibrationCount))
                    isCalibrated = true
                    lastRoll = rollRadians
                }
            } else {
                // Wrist moved significantly; re-anchor gently.
                calibrationAnchor = rollRadians
                steadyTime = 0
                calibrationSum = rollRadians
                calibrationCount = 1
            }
        } else {
            calibrationAnchor = rollRadians
            steadyTime = 0
            calibrationSum = rollRadians
            calibrationCount = 1
        }

        let reference = isCalibrated ? neutralRoll : (calibrationAnchor ?? rollRadians)
        let deltaDeg = Math2D.radiansToDegrees(Math2D.normalizeAngle(rollRadians - reference))
        return Math2D.clamp(deltaDeg / maxRollDegrees, min: -1.0, max: 1.0)
    }

    /// Maps single-axis wrist roll (radians) to clamped `[-1, 1]` steering (±25° full lock).
    /// Pitch is completely ignored by design.
    public mutating func update(
        rollRadians: Double,
        dt: Double,
        handbrake: Bool = false
    ) -> SteeringFrame {
        let clampedDt = max(1e-4, dt)
        if !isCalibrated {
            lockNeutral(rollRadians: rollRadians)
        }

        let deltaRad = Math2D.normalizeAngle(rollRadians - neutralRoll)
        let deltaDeg = Math2D.radiansToDegrees(deltaRad)

        let steering: Double
        if abs(deltaDeg) <= deadzoneDegrees {
            steering = 0
        } else {
            let sign: Double = deltaDeg >= 0 ? 1.0 : -1.0
            let effective = Math2D.clamp(
                (abs(deltaDeg) - deadzoneDegrees) / max(1.0, maxRollDegrees - deadzoneDegrees),
                min: 0.0,
                max: 1.0
            )
            steering = sign * pow(effective, 1.25)
        }

        var flick: Double = 0
        if let prev = lastRoll {
            let angularVelDeg = Math2D.radiansToDegrees(Math2D.normalizeAngle(rollRadians - prev)) / clampedDt
            if abs(angularVelDeg) >= flickVelocityDegPerSec {
                flick = angularVelDeg > 0 ? 1.0 : -1.0
            }
        }
        lastRoll = rollRadians

        let curvedSteering = Self.applyPrecisionCurve(steering)
        return SteeringFrame(steering: curvedSteering, flickImpulse: flick, handbrake: handbrake)
    }

    /// Soft non-linear response curve: gentle precision near center, full lock at extremes.
    public static func applyPrecisionCurve(_ raw: Double) -> Double {
        let clamped = Math2D.clamp(raw, min: -1.0, max: 1.0)
        let sign: Double = clamped >= 0 ? 1.0 : -1.0
        return sign * pow(abs(clamped), 1.25)
    }
}
