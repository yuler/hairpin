import Foundation
import HairpinKit

/// Holds 60fps mutable simulation state for iPhone Remote Control runs outside SwiftUI invalidation.
@MainActor
final class RemoteRaceController {
    static let disconnectTimeout: TimeInterval = 0.85

    var engine: RunEngine
    var lastFrameDate: Date?
    var lastTelemetrySentAt: Date = .distantPast
    var lastPacketReceivedAt: Date?
    var lastPacketSequence: UInt32 = 0

    // Latest Watch steering state (smoothed each frame).
    var targetSteering: Double = 0
    var smoothedSteering: Double = 0
    var pendingFlickImpulse: Double = 0
    var pendingNitroTrigger: Bool = false
    var isHandbrakeActive: Bool = false
    var didReportFinish: Bool = false

    // Smooth track-up camera state (eliminates sudden tangent jumps and keeps car centered).
    var cameraPosition: Vec2
    var cameraWorldRotation: Double
    var cameraZoomNormalized: Double

    // DEBUG virtual fallback state (when no Watch is connected).
    var debugSteer: Double = 0
    var debugHandbrake: Bool = false
    var debugNitroQueued: Bool = false

    init(
        track: DailyTouge,
        mode: ControlMode,
        runMode: RunMode = .scoreAttack30s,
        starThresholds: StarThresholds? = nil,
        cameraMode: RemoteCameraMode = .close
    ) {
        let eng = RunEngine(
            track: track,
            mode: mode,
            inputSource: .watchRemote,
            runMode: runMode,
            starThresholds: starThresholds
        )
        self.engine = eng
        self.cameraPosition = eng.car.position
        self.cameraWorldRotation = Math2D.normalizeAngle(-.pi / 2.0 - eng.lastQuery.tangent.angle)
        self.cameraZoomNormalized = cameraMode == .overview ? 1.0 : 0.0
    }

    func reset(
        track: DailyTouge,
        mode: ControlMode,
        runMode: RunMode = .scoreAttack30s,
        starThresholds: StarThresholds? = nil,
        cameraMode: RemoteCameraMode = .close
    ) {
        let eng = RunEngine(
            track: track,
            mode: mode,
            inputSource: .watchRemote,
            runMode: runMode,
            starThresholds: starThresholds
        )
        self.engine = eng
        self.cameraPosition = eng.car.position
        self.cameraWorldRotation = Math2D.normalizeAngle(-.pi / 2.0 - eng.lastQuery.tangent.angle)
        self.cameraZoomNormalized = cameraMode == .overview ? 1.0 : 0.0
        self.lastFrameDate = nil
        self.lastTelemetrySentAt = .distantPast
        self.lastPacketReceivedAt = nil
        self.lastPacketSequence = 0
        self.targetSteering = 0
        self.smoothedSteering = 0
        self.pendingFlickImpulse = 0
        self.pendingNitroTrigger = false
        self.isHandbrakeActive = false
        self.didReportFinish = false
        self.debugSteer = 0
        self.debugHandbrake = false
        self.debugNitroQueued = false
    }

    func ingestWatchPacket(_ packet: RemoteControlPacket, at now: Date = .now) {
        if packet.sequence > 0 && packet.sequence < lastPacketSequence && (lastPacketSequence - packet.sequence) < 10_000 {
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

    func advance(
        to now: Date,
        cameraMode: RemoteCameraMode,
        useDebugControls: Bool,
        transport: any RemoteControlTransport,
        onDisconnect: @escaping @MainActor () -> Void,
        onFinish: @escaping @MainActor (RunSummary) -> Void
    ) {
        let dt: Double
        if let prev = lastFrameDate {
            dt = Math2D.clamp(now.timeIntervalSince(prev), min: 1.0 / 120.0, max: 1.0 / 20.0)
        } else {
            dt = 1.0 / 60.0
        }
        lastFrameDate = now

        guard !engine.isFinished else {
            finishIfNeeded(onFinish: onFinish)
            return
        }

        if !useDebugControls {
            if let lastSeen = lastPacketReceivedAt,
               now.timeIntervalSince(lastSeen) > Self.disconnectTimeout {
                onDisconnect()
                return
            }
            if !transport.isRemoteReachable && engine.elapsedTime > 0.4 {
                onDisconnect()
                return
            }
        }

        let input: SteeringFrame
        if useDebugControls {
            let nitro = debugNitroQueued
            debugNitroQueued = false
            smoothedSteering = debugSteer
            isHandbrakeActive = debugHandbrake
            input = SteeringFrame(
                steering: debugSteer,
                flickImpulse: 0,
                handbrake: debugHandbrake,
                nitroBoost: nitro
            )
        } else {
            // Light low-pass smoothing bridges 25–30Hz Watch packets cleanly at 60fps.
            let alpha = min(1.0, 22.0 * dt)
            smoothedSteering += (targetSteering - smoothedSteering) * alpha
            let flick = pendingFlickImpulse
            pendingFlickImpulse = 0
            let nitro = pendingNitroTrigger
            pendingNitroTrigger = false
            input = SteeringFrame(
                steering: smoothedSteering,
                flickImpulse: flick,
                handbrake: isHandbrakeActive,
                nitroBoost: nitro
            )
        }

        if let cue = engine.step(input: input, dt: dt) {
            transport.sendRemoteCommand(.haptic(cue))
        }

        // Smooth track-up camera follow: rotate smoothly along upcoming track tangent (never jerky on drifts)
        // and keep the car anchored cleanly in the center-lower sweet spot.
        let aheadSample = engine.track.sample(atDistance: engine.lastQuery.distanceAlongTrack + 52.0)
        let blendedTangent = Math2D.lerp(engine.lastQuery.tangent, aheadSample.tangent, t: 0.45).normalized
        let targetRotation = Math2D.normalizeAngle(-.pi / 2.0 - blendedTangent.angle)
        let rotDelta = Math2D.normalizeAngle(targetRotation - cameraWorldRotation)
        cameraWorldRotation = Math2D.normalizeAngle(cameraWorldRotation + rotDelta * min(1.0, 5.2 * dt))
        cameraPosition = Math2D.lerp(cameraPosition, engine.car.position, t: min(1.0, 14.0 * dt))
        let targetZoom: Double = cameraMode == .overview ? 1.0 : 0.0
        cameraZoomNormalized += (targetZoom - cameraZoomNormalized) * min(1.0, 6.5 * dt)

        // Stream ~10Hz telemetry back to Watch RC dashboard.
        if !useDebugControls && now.timeIntervalSince(lastTelemetrySentAt) >= 0.10 {
            lastTelemetrySentAt = now
            let snapshot = RemoteTelemetrySnapshot(
                remainingTime: engine.remainingTime,
                score: engine.score,
                combo: engine.combo,
                nitroCharge: engine.nitroCharge,
                isNitroActive: engine.isNitroActive,
                isInSweetSpot: engine.isInSweetSpot,
                isHandbrakeActive: isHandbrakeActive,
                steering: engine.lastSteering
            )
            transport.sendRemoteCommand(.telemetry(snapshot))
        }

        if engine.isFinished {
            finishIfNeeded(onFinish: onFinish)
        }
    }

    private func finishIfNeeded(onFinish: @escaping @MainActor (RunSummary) -> Void) {
        guard !didReportFinish else { return }
        didReportFinish = true
        let summary = engine.makeSummary()
        Task { @MainActor in
            onFinish(summary)
        }
    }
}
