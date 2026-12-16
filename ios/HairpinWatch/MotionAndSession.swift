import CoreMotion
import Foundation
import HairpinKit
import Observation
import WatchKit

/// Streams single-axis wrist roll (`CMDeviceMotion.attitude.roll`) at 60Hz.
/// Pitch and yaw are intentionally ignored to prevent arm fatigue and accidental screen-off.
@MainActor
@Observable
final class WristRollMonitor {
    private let manager = CMMotionManager()
    private(set) var currentRollRadians: Double = 0
    private(set) var isAvailable: Bool = false
    private(set) var isActive: Bool = false

    func start() {
        isAvailable = manager.isDeviceMotionAvailable
        guard isAvailable, !isActive else { return }
        manager.deviceMotionUpdateInterval = 1.0 / 60.0
        manager.startDeviceMotionUpdates(to: .main) { [weak self] motion, _ in
            guard let motion else { return }
            let roll = motion.attitude.roll
            Task { @MainActor [weak self] in
                self?.currentRollRadians = roll
            }
        }
        isActive = true
    }

    func stop() {
        guard isActive else { return }
        manager.stopDeviceMotionUpdates()
        isActive = false
    }
}

/// Maps `HairpinKit`'s throttled semantic cues to discrete watchOS Taptic Engine pulses.
@MainActor
enum WatchHaptics {
    static func play(_ cue: HapticCue) {
        let device = WKInterfaceDevice.current()
        switch cue {
        case .nitroBoost:
            device.play(.directionUp)
        case .wallHit:
            device.play(.failure)
        case .apexKiss:
            device.play(.success)
        case .driftStart:
            device.play(.start)
        case .slideTexture:
            device.play(.click)
        }
    }
}
