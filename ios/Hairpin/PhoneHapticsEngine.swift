import CoreHaptics
import Foundation
import HairpinKit

/// CoreHaptics road & drift feedback engine for iPhone native and remote racing.
/// Mirrors `HapticPlanner`'s graded cues (`slideTexture`, `driftStart`, `apexKiss`, `wallHit`, `nitroBoost`)
/// and gracefully no-ops on simulators or devices without haptic hardware.
@MainActor
final class PhoneHapticsEngine {
    private let supportsHaptics: Bool
    private var engine: CHHapticEngine?
    private var isEngineRunning: Bool = false

    init() {
        self.supportsHaptics = CHHapticEngine.capabilitiesForHardware().supportsHaptics
    }

    func start() {
        guard supportsHaptics else { return }
        if engine == nil {
            do {
                let created = try CHHapticEngine()
                created.playsHapticsOnly = true
                created.stoppedHandler = { [weak self] _ in
                    Task { @MainActor [weak self] in
                        self?.isEngineRunning = false
                    }
                }
                created.resetHandler = { [weak self] in
                    Task { @MainActor [weak self] in
                        self?.isEngineRunning = false
                        self?.restartEngineIfNeeded()
                    }
                }
                engine = created
            } catch {
                return
            }
        }
        restartEngineIfNeeded()
    }

    func stop() {
        guard let engine, isEngineRunning else { return }
        engine.stop(completionHandler: nil)
        isEngineRunning = false
    }

    func play(_ cue: HapticCue, enabled: Bool) {
        guard enabled, supportsHaptics else { return }
        if engine == nil || !isEngineRunning {
            start()
        }
        guard let engine, isEngineRunning else { return }

        do {
            let pattern = try makePattern(for: cue)
            let player = try engine.makePlayer(with: pattern)
            try player.start(atTime: CHHapticTimeImmediate)
        } catch {
            isEngineRunning = false
        }
    }

    private func restartEngineIfNeeded() {
        guard let engine, !isEngineRunning else { return }
        do {
            try engine.start()
            isEngineRunning = true
        } catch {
            isEngineRunning = false
        }
    }

    private func makePattern(for cue: HapticCue) throws -> CHHapticPattern {
        let events: [CHHapticEvent]
        switch cue {
        case .slideTexture:
            events = [
                CHHapticEvent(
                    eventType: .hapticContinuous,
                    parameters: [
                        CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.28),
                        CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.22),
                    ],
                    relativeTime: 0,
                    duration: 0.085
                ),
            ]
        case .driftStart:
            events = [
                CHHapticEvent(
                    eventType: .hapticTransient,
                    parameters: [
                        CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.62),
                        CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.58),
                    ],
                    relativeTime: 0
                ),
                CHHapticEvent(
                    eventType: .hapticContinuous,
                    parameters: [
                        CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.34),
                        CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.30),
                    ],
                    relativeTime: 0.02,
                    duration: 0.07
                ),
            ]
        case .apexKiss:
            events = [
                CHHapticEvent(
                    eventType: .hapticTransient,
                    parameters: [
                        CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.78),
                        CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.88),
                    ],
                    relativeTime: 0
                ),
                CHHapticEvent(
                    eventType: .hapticTransient,
                    parameters: [
                        CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.56),
                        CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.92),
                    ],
                    relativeTime: 0.055
                ),
            ]
        case .wallHit:
            events = [
                CHHapticEvent(
                    eventType: .hapticTransient,
                    parameters: [
                        CHHapticEventParameter(parameterID: .hapticIntensity, value: 1.0),
                        CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.28),
                    ],
                    relativeTime: 0
                ),
                CHHapticEvent(
                    eventType: .hapticContinuous,
                    parameters: [
                        CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.72),
                        CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.18),
                    ],
                    relativeTime: 0.015,
                    duration: 0.09
                ),
            ]
        case .nitroBoost:
            events = [
                CHHapticEvent(
                    eventType: .hapticTransient,
                    parameters: [
                        CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.85),
                        CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.76),
                    ],
                    relativeTime: 0
                ),
                CHHapticEvent(
                    eventType: .hapticContinuous,
                    parameters: [
                        CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.75),
                        CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.68),
                    ],
                    relativeTime: 0.02,
                    duration: 0.18
                ),
            ]
        }
        return try CHHapticPattern(events: events, parameters: [])
    }
}
