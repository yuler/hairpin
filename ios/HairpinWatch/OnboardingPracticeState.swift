import Foundation
import HairpinKit

/// Holds mutable 30fps sandbox filter state outside SwiftUI's `@Observable` graph.
@MainActor
final class OnboardingPracticeState {
    var crownFilter = CrownSteeringFilter()
    var rollFilter = RollSteeringFilter()
    var lastDate: Date?
    var lastCrownValue: Double = 0
    var calibrationElapsed: Double = 0
    var isRollCalibrated: Bool = false
    var calibrationProgress: Double = 0
    var steering: Double = 0
    var testedLeft: Bool = false
    var testedRight: Bool = false
    var testedFlick: Bool = false
    var flickFlashTimer: Double = 0
    var hapticCooldown: Double = 0

    func reset(
        for mode: ControlMode,
        crownSensitivityScale: Double = HairpinPreferences.defaultCrownSensitivityScale,
        rollMaxDegrees: Double = HairpinPreferences.defaultRollMaxDegrees
    ) {
        crownFilter = CrownSteeringFilter(sensitivityScale: crownSensitivityScale)
        rollFilter = RollSteeringFilter(maxRollDegrees: rollMaxDegrees)
        rollFilter.resetCalibration()
        lastDate = nil
        lastCrownValue = 0
        calibrationElapsed = 0
        isRollCalibrated = (mode == .crown)
        calibrationProgress = 0
        steering = 0
        testedLeft = false
        testedRight = false
        testedFlick = false
        flickFlashTimer = 0
        hapticCooldown = 0
    }

    func updateSensitivity(crownSensitivityScale: Double, rollMaxDegrees: Double) {
        crownFilter = CrownSteeringFilter(sensitivityScale: crownSensitivityScale)
        rollFilter.maxRollDegrees = rollMaxDegrees
    }

    func advance(
        to now: Date,
        mode: ControlMode,
        crownValue: Double,
        rollRadians: Double,
        rollAvailable: Bool
    ) {
        let dt: Double
        if let prev = lastDate {
            dt = Math2D.clamp(now.timeIntervalSince(prev), min: 1.0 / 120.0, max: 1.0 / 20.0)
        } else {
            dt = 1.0 / 30.0
        }
        lastDate = now
        flickFlashTimer = max(0, flickFlashTimer - dt)
        hapticCooldown = max(0, hapticCooldown - dt)

        switch mode {
        case .crown:
            let delta = crownValue - lastCrownValue
            lastCrownValue = crownValue
            let frame = crownFilter.update(crownDelta: delta, dt: dt, handbrake: false)
            applyFeedback(frame: frame)

        case .roll:
            if !isRollCalibrated {
                _ = rollFilter.updateCalibration(rollRadians: rollRadians, dt: dt)
                calibrationElapsed += dt
                calibrationProgress = rollAvailable ? rollFilter.calibrationProgress : min(1.0, calibrationElapsed / 1.0)
                if rollFilter.isCalibrated || (!rollAvailable && calibrationElapsed >= 1.0) {
                    isRollCalibrated = true
                    WatchHaptics.play(.apexKiss)
                }
                return
            }
            let frame = rollFilter.update(rollRadians: rollRadians, dt: dt)
            applyFeedback(frame: frame)
        }
    }

    private func applyFeedback(frame: SteeringFrame) {
        steering = frame.steering
        if frame.steering <= -0.35 && !testedLeft {
            testedLeft = true
            playThrottled(.slideTexture)
        }
        if frame.steering >= 0.35 && !testedRight {
            testedRight = true
            playThrottled(.slideTexture)
        }
        if abs(frame.flickImpulse) > 0.15 {
            testedFlick = true
            flickFlashTimer = 0.45
            playThrottled(.driftStart)
        }
    }

    private func playThrottled(_ cue: HapticCue) {
        guard hapticCooldown <= 0 else { return }
        hapticCooldown = 0.14
        WatchHaptics.play(cue)
    }
}
