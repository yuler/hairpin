import Foundation

/// Identifies the physical input method used to record a run or personal best.
public enum InputSource: String, Codable, Hashable, CaseIterable, Sendable, Identifiable {
    case phoneTouch
    case phoneTilt
    case watchRemote
    case watchCrown
    case watchRoll

    public var id: String { rawValue }

    /// Maps an Apple Watch standalone `ControlMode` to its corresponding `InputSource`.
    public static func watchStandalone(mode: ControlMode) -> InputSource {
        switch mode {
        case .crown: return .watchCrown
        case .roll: return .watchRoll
        }
    }

    /// Maps an iPhone native `PhoneControlMode` to its corresponding `InputSource`.
    public static func phoneNative(mode: PhoneControlMode) -> InputSource {
        switch mode {
        case .touch: return .phoneTouch
        case .tilt: return .phoneTilt
        }
    }
}

/// Native iPhone steering mode selectable in settings and in-race pause menu.
public enum PhoneControlMode: String, Codable, Hashable, CaseIterable, Sendable, Identifiable {
    case touch
    case tilt

    public var id: String { rawValue }

    public var toggled: PhoneControlMode {
        self == .touch ? .tilt : .touch
    }
}

/// iPhone touch steering filter with press-and-hold rate accumulation, damped auto-centering,
/// short-tap flick-to-drift detection (< 150ms), and dual-hold handbrake.
public struct TouchSteeringFilter: Sendable, Equatable {
    public static let baseSteerRate: Double = 2.8
    public static let defaultAutoCenterRate: Double = 5.2
    public static let defaultFlickMaxDuration: Double = 0.15

    public var steering: Double = 0
    public var steerRate: Double
    public var autoCenterRate: Double
    public var flickMaxDuration: Double

    private var leftHoldDuration: Double = 0
    private var rightHoldDuration: Double = 0
    private var wasLeftPressed: Bool = false
    private var wasRightPressed: Bool = false

    public init(
        steerRate: Double = TouchSteeringFilter.baseSteerRate,
        autoCenterRate: Double = TouchSteeringFilter.defaultAutoCenterRate,
        flickMaxDuration: Double = TouchSteeringFilter.defaultFlickMaxDuration
    ) {
        self.steerRate = steerRate
        self.autoCenterRate = autoCenterRate
        self.flickMaxDuration = flickMaxDuration
    }

    public init(
        sensitivityScale: Double,
        autoCenterRate: Double = TouchSteeringFilter.defaultAutoCenterRate,
        flickMaxDuration: Double = TouchSteeringFilter.defaultFlickMaxDuration
    ) {
        let clampedScale = HairpinPreferences.clampedPhoneTouchSensitivity(sensitivityScale)
        self.init(
            steerRate: Self.baseSteerRate * clampedScale,
            autoCenterRate: autoCenterRate,
            flickMaxDuration: flickMaxDuration
        )
    }

    public mutating func reset() {
        steering = 0
        leftHoldDuration = 0
        rightHoldDuration = 0
        wasLeftPressed = false
        wasRightPressed = false
    }

    /// Processes per-frame left/right touch zone states and returns a standardized `SteeringFrame`.
    public mutating func update(
        leftPressed: Bool,
        rightPressed: Bool,
        dt: Double,
        nitroBoost: Bool = false
    ) -> SteeringFrame {
        let clampedDt = max(1e-4, dt)
        let handbrake = leftPressed && rightPressed
        var flick: Double = 0

        if handbrake {
            // Dual-hold triggers handbrake and suppresses short-tap flick on subsequent release.
            leftHoldDuration = max(leftHoldDuration + clampedDt, flickMaxDuration)
            rightHoldDuration = max(rightHoldDuration + clampedDt, flickMaxDuration)
            applyAutoCenter(dt: clampedDt, rate: autoCenterRate * 0.5)
        } else if leftPressed {
            if wasRightPressed && rightHoldDuration > 0 && rightHoldDuration < flickMaxDuration {
                flick = 1.0
            }
            rightHoldDuration = 0
            leftHoldDuration = wasLeftPressed ? (leftHoldDuration + clampedDt) : clampedDt
            steering = Math2D.clamp(steering - steerRate * clampedDt, min: -1.0, max: 1.0)
        } else if rightPressed {
            if wasLeftPressed && leftHoldDuration > 0 && leftHoldDuration < flickMaxDuration {
                flick = -1.0
            }
            leftHoldDuration = 0
            rightHoldDuration = wasRightPressed ? (rightHoldDuration + clampedDt) : clampedDt
            steering = Math2D.clamp(steering + steerRate * clampedDt, min: -1.0, max: 1.0)
        } else {
            // Neither side pressed: emit flick if a single side was released after a short tap.
            if wasLeftPressed && !wasRightPressed && leftHoldDuration > 0 && leftHoldDuration < flickMaxDuration {
                flick = -1.0
            } else if wasRightPressed && !wasLeftPressed && rightHoldDuration > 0 && rightHoldDuration < flickMaxDuration {
                flick = 1.0
            }
            leftHoldDuration = 0
            rightHoldDuration = 0
            applyAutoCenter(dt: clampedDt, rate: autoCenterRate)
        }

        wasLeftPressed = leftPressed
        wasRightPressed = rightPressed

        let curvedSteering = CrownSteeringFilter.applyPrecisionCurve(steering)
        return SteeringFrame(
            steering: curvedSteering,
            flickImpulse: flick,
            handbrake: handbrake,
            nitroBoost: nitroBoost
        )
    }

    private mutating func applyAutoCenter(dt: Double, rate: Double) {
        let decay = exp(-rate * dt)
        steering *= decay
        if abs(steering) < 0.005 {
            steering = 0
        }
    }
}

/// Single-axis landscape tilt steering filter for iPhone with `(0, 0)` zero-point calibration,
/// `±25°` full lock (other axes ignored), angular-velocity flick detection, and touch-anywhere handbrake.
public struct LandscapeTiltSteeringFilter: Sendable, Equatable {
    public static let defaultMaxTiltDegrees: Double = 25.0
    public static let defaultDeadzoneDegrees: Double = 2.5
    public static let defaultFlickVelocityDegPerSec: Double = 120.0
    public static let defaultCalibrationHoldDuration: Double = 0.6

    public var neutralTilt: Double = 0
    public var isCalibrated: Bool = false
    public var maxTiltDegrees: Double
    public var deadzoneDegrees: Double
    public var flickVelocityDegPerSec: Double
    public var calibrationHoldDuration: Double

    private var lastTilt: Double?
    private var steadyTime: Double = 0
    private var calibrationSum: Double = 0
    private var calibrationCount: Int = 0
    private var calibrationAnchor: Double?

    public init(
        maxTiltDegrees: Double = LandscapeTiltSteeringFilter.defaultMaxTiltDegrees,
        deadzoneDegrees: Double = LandscapeTiltSteeringFilter.defaultDeadzoneDegrees,
        flickVelocityDegPerSec: Double = LandscapeTiltSteeringFilter.defaultFlickVelocityDegPerSec,
        calibrationHoldDuration: Double = LandscapeTiltSteeringFilter.defaultCalibrationHoldDuration
    ) {
        self.maxTiltDegrees = HairpinPreferences.nearestPhoneTiltMaxDegrees(maxTiltDegrees)
        self.deadzoneDegrees = deadzoneDegrees
        self.flickVelocityDegPerSec = flickVelocityDegPerSec
        self.calibrationHoldDuration = calibrationHoldDuration
    }

    public var calibrationProgress: Double {
        guard !isCalibrated else { return 1.0 }
        return Math2D.clamp(steadyTime / max(0.1, calibrationHoldDuration), min: 0, max: 1)
    }

    public mutating func resetCalibration() {
        neutralTilt = 0
        isCalibrated = false
        lastTilt = nil
        steadyTime = 0
        calibrationSum = 0
        calibrationCount = 0
        calibrationAnchor = nil
    }

    /// Explicitly locks the current landscape steering-wheel tilt (radians) as `(0, 0)` zero-point.
    public mutating func lockNeutral(tiltRadians: Double) {
        neutralTilt = tiltRadians
        isCalibrated = true
        steadyTime = calibrationHoldDuration
        lastTilt = tiltRadians
    }

    /// Feeds a tilt sample during countdown/resume calibration.
    /// Returns normalized offset in `[-1, 1]` relative to current anchor for live HUD feedback.
    public mutating func updateCalibration(tiltRadians: Double, dt: Double) -> Double {
        let clampedDt = max(1e-4, dt)
        if let anchor = calibrationAnchor {
            let driftDeg = abs(Math2D.radiansToDegrees(Math2D.normalizeAngle(tiltRadians - anchor)))
            if driftDeg <= 5.5 {
                steadyTime += clampedDt
                calibrationSum += tiltRadians
                calibrationCount += 1
                if steadyTime >= calibrationHoldDuration {
                    neutralTilt = calibrationSum / Double(max(1, calibrationCount))
                    isCalibrated = true
                    lastTilt = tiltRadians
                }
            } else {
                calibrationAnchor = tiltRadians
                steadyTime = 0
                calibrationSum = tiltRadians
                calibrationCount = 1
            }
        } else {
            calibrationAnchor = tiltRadians
            steadyTime = 0
            calibrationSum = tiltRadians
            calibrationCount = 1
        }

        let reference = isCalibrated ? neutralTilt : (calibrationAnchor ?? tiltRadians)
        let deltaDeg = Math2D.radiansToDegrees(Math2D.normalizeAngle(tiltRadians - reference))
        return Math2D.clamp(deltaDeg / max(1.0, maxTiltDegrees), min: -1.0, max: 1.0)
    }

    /// Maps single-axis landscape steering-wheel tilt (radians) to clamped `[-1, 1]` steering (`±25°` default full lock).
    /// Other orientation axes are ignored by design; `handbrake` passes through from touch-anywhere input.
    public mutating func update(
        tiltRadians: Double,
        dt: Double,
        handbrake: Bool = false,
        nitroBoost: Bool = false
    ) -> SteeringFrame {
        let clampedDt = max(1e-4, dt)
        if !isCalibrated {
            lockNeutral(tiltRadians: tiltRadians)
        }

        let deltaRad = Math2D.normalizeAngle(tiltRadians - neutralTilt)
        let deltaDeg = Math2D.radiansToDegrees(deltaRad)

        let rawSteering: Double
        if abs(deltaDeg) <= deadzoneDegrees {
            rawSteering = 0
        } else {
            let sign: Double = deltaDeg >= 0 ? 1.0 : -1.0
            let effective = Math2D.clamp(
                (abs(deltaDeg) - deadzoneDegrees) / max(1.0, maxTiltDegrees - deadzoneDegrees),
                min: 0.0,
                max: 1.0
            )
            rawSteering = sign * effective
        }

        var flick: Double = 0
        if let prev = lastTilt {
            let angularVelDeg = Math2D.radiansToDegrees(Math2D.normalizeAngle(tiltRadians - prev)) / clampedDt
            if abs(angularVelDeg) >= flickVelocityDegPerSec {
                flick = angularVelDeg > 0 ? 1.0 : -1.0
            }
        }
        lastTilt = tiltRadians

        let curvedSteering = RollSteeringFilter.applyPrecisionCurve(rawSteering)
        return SteeringFrame(
            steering: curvedSteering,
            flickImpulse: flick,
            handbrake: handbrake,
            nitroBoost: nitroBoost
        )
    }
}
