import Foundation
import HairpinKit

/// Holds 25–30Hz steering filter & gesture timing state outside SwiftUI's view invalidation graph.
@MainActor
final class WatchRemoteStreamController {
    static let sendInterval: TimeInterval = 0.04 // 25Hz binary packets
    static let holdBrakeDelay: TimeInterval = 0.12
    static let shortTapMaxDuration: TimeInterval = 0.24
    static let doubleTapMaxGap: TimeInterval = 0.34

    var crownFilter: CrownSteeringFilter
    var rollFilter: RollSteeringFilter
    var lastFrameDate: Date?
    var lastPacketSentAt: Date = .distantPast
    var lastCrownValue: Double = 0
    var sequence: UInt32 = 0

    var touchDownAt: Date?
    var lastShortTapAt: Date?
    var handbrakeActive: Bool = false
    var nitroTriggerQueued: Bool = false
    var currentSteering: Double = 0

    init(
        crownSensitivityScale: Double,
        rollMaxDegrees: Double
    ) {
        self.crownFilter = CrownSteeringFilter(sensitivityScale: crownSensitivityScale)
        self.rollFilter = RollSteeringFilter(maxRollDegrees: rollMaxDegrees)
    }

    func reset(neutralRoll: Double, mode: ControlMode) {
        lastFrameDate = nil
        lastPacketSentAt = .distantPast
        sequence = 0
        touchDownAt = nil
        lastShortTapAt = nil
        handbrakeActive = false
        nitroTriggerQueued = false
        currentSteering = 0
        crownFilter.reset()
        if mode == .roll {
            rollFilter.lockNeutral(rollRadians: neutralRoll)
        }
    }

    func handleTouchChanged(at now: Date = .now) {
        if touchDownAt == nil {
            touchDownAt = now
        }
        if let downAt = touchDownAt, now.timeIntervalSince(downAt) >= Self.holdBrakeDelay {
            handbrakeActive = true
        }
    }

    func handleTouchEnded(at now: Date = .now) -> Bool {
        defer {
            touchDownAt = nil
            handbrakeActive = false
        }
        guard let downAt = touchDownAt else { return false }
        let held = now.timeIntervalSince(downAt)
        if held <= Self.shortTapMaxDuration {
            if let prevTap = lastShortTapAt, now.timeIntervalSince(prevTap) <= Self.doubleTapMaxGap {
                lastShortTapAt = nil
                nitroTriggerQueued = true
                return true
            } else {
                lastShortTapAt = now
            }
        }
        return false
    }

    func queueHardwareDoubleTapNitro() {
        nitroTriggerQueued = true
    }

    func stepAndSendIfDue(
        now: Date,
        mode: ControlMode,
        crownValue: Double,
        rollRadians: Double,
        transport: any RemoteControlTransport
    ) {
        let dt: Double
        if let prev = lastFrameDate {
            dt = Math2D.clamp(now.timeIntervalSince(prev), min: 1.0 / 120.0, max: 1.0 / 15.0)
        } else {
            dt = 1.0 / 30.0
        }
        lastFrameDate = now

        if let downAt = touchDownAt, !handbrakeActive, now.timeIntervalSince(downAt) >= Self.holdBrakeDelay {
            handbrakeActive = true
        }

        let frame: SteeringFrame
        switch mode {
        case .crown:
            let delta = crownValue - lastCrownValue
            lastCrownValue = crownValue
            frame = crownFilter.update(crownDelta: delta, dt: dt, handbrake: handbrakeActive)
        case .roll:
            frame = rollFilter.update(rollRadians: rollRadians, dt: dt, handbrake: handbrakeActive)
        }
        currentSteering = frame.steering

        guard now.timeIntervalSince(lastPacketSentAt) >= Self.sendInterval || nitroTriggerQueued else {
            return
        }
        lastPacketSentAt = now
        sequence &+= 1
        let nitro = nitroTriggerQueued
        nitroTriggerQueued = false

        let packet = RemoteControlPacket(
            sequence: sequence,
            steering: frame.steering,
            flickImpulse: frame.flickImpulse,
            handbrake: frame.handbrake,
            nitroTrigger: nitro,
            mode: mode
        )
        transport.sendControlPacket(packet)
    }
}
