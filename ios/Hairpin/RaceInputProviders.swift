import CoreMotion
import Foundation
import HairpinKit
import UIKit

/// Standardized steering input source consumed by the unified landscape race screen.
@MainActor
protocol RaceInputProvider: AnyObject {
    var inputSource: InputSource { get }
    var currentSteering: Double { get }
    var currentTiltDegrees: Double? { get }
    var isHandbrakeActive: Bool { get }
    var isWatchConnected: Bool { get }
    var isCalibrated: Bool { get }

    func start()
    func stop()
    func recalibrate()
    func nextFrame(dt: Double) -> SteeringFrame
}

// MARK: - Touch Provider (Left/Right 36% Hot Zones + Dual-Hold Handbrake + Short-Tap Flick)

@MainActor
final class TouchRaceInputProvider: RaceInputProvider {
    let inputSource: InputSource = .phoneTouch

    private var filter: TouchSteeringFilter
    private var leftPressed: Bool = false
    private var rightPressed: Bool = false
    private var brakeButtonPressed: Bool = false
    private var pendingNitro: Bool = false

    private(set) var currentSteering: Double = 0
    var currentTiltDegrees: Double? { nil }
    private(set) var isHandbrakeActive: Bool = false
    var isWatchConnected: Bool { false }
    var isCalibrated: Bool { true }

    init(sensitivityScale: Double) {
        self.filter = TouchSteeringFilter(sensitivityScale: sensitivityScale)
    }

    func updateSensitivity(_ scale: Double) {
        let clamped = HairpinPreferences.clampedPhoneTouchSensitivity(scale)
        filter.steerRate = TouchSteeringFilter.baseSteerRate * clamped
    }

    func setZones(left: Bool, right: Bool) {
        leftPressed = left
        rightPressed = right
    }

    func setBrakeButton(_ pressed: Bool) {
        brakeButtonPressed = pressed
    }

    func triggerNitro() {
        pendingNitro = true
    }

    func start() {
        resetState()
    }

    func stop() {
        resetState()
    }

    func recalibrate() {
        resetState()
    }

    func nextFrame(dt: Double) -> SteeringFrame {
        let nitro = pendingNitro
        pendingNitro = false
        let baseFrame = filter.update(
            leftPressed: leftPressed,
            rightPressed: rightPressed,
            dt: dt,
            nitroBoost: nitro
        )
        let combinedHandbrake = baseFrame.handbrake || brakeButtonPressed
        let frame = SteeringFrame(
            steering: baseFrame.steering,
            flickImpulse: baseFrame.flickImpulse,
            handbrake: combinedHandbrake,
            nitroBoost: baseFrame.nitroBoost
        )
        currentSteering = frame.steering
        isHandbrakeActive = frame.handbrake
        return frame
    }

    private func resetState() {
        filter.reset()
        leftPressed = false
        rightPressed = false
        brakeButtonPressed = false
        pendingNitro = false
        currentSteering = 0
        isHandbrakeActive = false
    }
}

// MARK: - Landscape Tilt Provider (CoreMotion Single-Axis Steering Wheel ±25° + Touch-Anywhere Handbrake)

@MainActor
final class TiltRaceInputProvider: RaceInputProvider {
    let inputSource: InputSource = .phoneTilt

    private let motionManager = CMMotionManager()
    private var filter: LandscapeTiltSteeringFilter
    private var latestTiltRadians: Double?
    private var handbrakePressed: Bool = false
    private var brakeButtonPressed: Bool = false
    private var pendingNitro: Bool = false
    private var isRunning: Bool = false

    private(set) var currentSteering: Double = 0
    private(set) var currentTiltDegrees: Double? = 0
    private(set) var isHandbrakeActive: Bool = false
    var isWatchConnected: Bool { false }
    var isCalibrated: Bool { filter.isCalibrated }
    var maxTiltDegrees: Double { filter.maxTiltDegrees }

    init(maxTiltDegrees: Double) {
        self.filter = LandscapeTiltSteeringFilter(maxTiltDegrees: maxTiltDegrees)
    }

    func updateMaxTiltDegrees(_ degrees: Double) {
        filter.maxTiltDegrees = HairpinPreferences.nearestPhoneTiltMaxDegrees(degrees)
    }

    func setHandbrake(_ pressed: Bool) {
        handbrakePressed = pressed
    }

    func setBrakeButton(_ pressed: Bool) {
        brakeButtonPressed = pressed
    }

    func triggerNitro() {
        pendingNitro = true
    }

    func start() {
        guard !isRunning else { return }
        isRunning = true
        handbrakePressed = false
        brakeButtonPressed = false
        pendingNitro = false
        filter.resetCalibration()

        guard motionManager.isDeviceMotionAvailable else {
            filter.lockNeutral(tiltRadians: 0)
            currentTiltDegrees = 0
            return
        }

        motionManager.deviceMotionUpdateInterval = 1.0 / 60.0
        motionManager.startDeviceMotionUpdates(to: .main) { [weak self] motion, _ in
            guard let motion else { return }
            let gravity = motion.gravity
            Task { @MainActor [weak self] in
                self?.ingestGravity(x: gravity.x, y: gravity.y, z: gravity.z)
            }
        }
    }

    func stop() {
        if isRunning {
            motionManager.stopDeviceMotionUpdates()
            isRunning = false
        }
        handbrakePressed = false
        brakeButtonPressed = false
        pendingNitro = false
        isHandbrakeActive = false
        currentSteering = 0
    }

    /// Re-locks `(0, 0)` neutral attitude immediately from the latest sample (or on the next sample).
    func recalibrate() {
        filter.resetCalibration()
        if let latest = latestTiltRadians {
            filter.lockNeutral(tiltRadians: latest)
        }
        currentSteering = 0
        currentTiltDegrees = 0
    }

    func nextFrame(dt: Double) -> SteeringFrame {
        let nitro = pendingNitro
        pendingNitro = false
        let tilt = latestTiltRadians ?? filter.neutralTilt
        let frame = filter.update(
            tiltRadians: tilt,
            dt: dt,
            handbrake: handbrakePressed || brakeButtonPressed,
            nitroBoost: nitro
        )
        let deltaDeg = Math2D.radiansToDegrees(Math2D.normalizeAngle(tilt - filter.neutralTilt))
        currentTiltDegrees = Math2D.clamp(deltaDeg, min: -filter.maxTiltDegrees, max: filter.maxTiltDegrees)
        currentSteering = frame.steering
        isHandbrakeActive = frame.handbrake
        return frame
    }

    private func ingestGravity(x: Double, y: Double, z: Double) {
        let planeMag = hypot(x, z)
        guard planeMag > 0.15 else { return }

        // Single-axis landscape steering wheel angle:
        // landscapeRight (camera/notch left): g.x > 0, turning clockwise (right) makes g.y negative -> sign = -1.
        // landscapeLeft  (camera/notch right): g.x < 0, turning clockwise (right) makes g.y positive -> sign = +1.
        let sign = landscapeSteeringSign(gravityX: x)
        let tiltRad = sign * atan2(y, planeMag)
        latestTiltRadians = tiltRad

        if !filter.isCalibrated {
            filter.lockNeutral(tiltRadians: tiltRad)
        }
        let deltaDeg = Math2D.radiansToDegrees(Math2D.normalizeAngle(tiltRad - filter.neutralTilt))
        currentTiltDegrees = Math2D.clamp(deltaDeg, min: -filter.maxTiltDegrees, max: filter.maxTiltDegrees)
    }

    private func landscapeSteeringSign(gravityX: Double) -> Double {
        let scene = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first(where: { $0.activationState == .foregroundActive })
            ?? UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first

        switch scene?.interfaceOrientation {
        case .landscapeLeft:
            return 1.0
        case .landscapeRight:
            return -1.0
        default:
            return gravityX >= 0 ? -1.0 : 1.0
        }
    }
}

// MARK: - Watch Remote Provider (16-Byte RemoteControlPacket Stream)

@MainActor
final class WatchRemoteInputProvider: RaceInputProvider {
    static let disconnectTimeout: TimeInterval = 0.85

    let inputSource: InputSource = .watchRemote

    private let transport: any RemoteControlTransport
    private var lastPacketSequence: UInt32 = 0
    private(set) var lastPacketReceivedAt: Date?

    private var targetSteering: Double = 0
    private var smoothedSteering: Double = 0
    private var pendingFlickImpulse: Double = 0
    private var pendingNitroTrigger: Bool = false

    private(set) var currentSteering: Double = 0
    var currentTiltDegrees: Double? { nil }
    private(set) var isHandbrakeActive: Bool = false
    var isWatchConnected: Bool { transport.isRemoteReachable }
    var isCalibrated: Bool { true }

    init(transport: any RemoteControlTransport) {
        self.transport = transport
    }

    func start() {
        recalibrate()
        lastPacketReceivedAt = .now
    }

    func stop() {
        recalibrate()
    }

    func recalibrate() {
        lastPacketSequence = 0
        lastPacketReceivedAt = nil
        targetSteering = 0
        smoothedSteering = 0
        pendingFlickImpulse = 0
        pendingNitroTrigger = false
        currentSteering = 0
        isHandbrakeActive = false
    }

    func markAlive(at now: Date = .now) {
        lastPacketReceivedAt = now
    }

    func ingestPacket(_ packet: RemoteControlPacket, at now: Date = .now) {
        if packet.sequence > 0
            && packet.sequence < lastPacketSequence
            && (lastPacketSequence - packet.sequence) < 10_000 {
            return
        }
        lastPacketSequence = packet.sequence
        lastPacketReceivedAt = now
        targetSteering = packet.steering
        if abs(packet.flickImpulse) > 0.1 {
            pendingFlickImpulse = packet.flickImpulse
        }
        isHandbrakeActive = packet.handbrake
        if packet.nitroTrigger {
            pendingNitroTrigger = true
        }
    }

    func isTimedOut(at now: Date, elapsedTime: Double) -> Bool {
        if let lastSeen = lastPacketReceivedAt,
           now.timeIntervalSince(lastSeen) > Self.disconnectTimeout {
            return true
        }
        if !transport.isRemoteReachable && elapsedTime > 0.4 {
            return true
        }
        return false
    }

    func nextFrame(dt: Double) -> SteeringFrame {
        // Light low-pass smoothing bridges 25–30Hz Watch packets cleanly at 60fps.
        let alpha = min(1.0, 22.0 * dt)
        smoothedSteering += (targetSteering - smoothedSteering) * alpha
        currentSteering = smoothedSteering

        let flick = pendingFlickImpulse
        pendingFlickImpulse = 0
        let nitro = pendingNitroTrigger
        pendingNitroTrigger = false

        return SteeringFrame(
            steering: smoothedSteering,
            flickImpulse: flick,
            handbrake: isHandbrakeActive,
            nitroBoost: nitro
        )
    }
}
