import Foundation
import HairpinKit

/// Drives a deterministic 60Hz 1v1 PK `RollbackSession` outside SwiftUI view invalidation.
/// Supports iPhone local inputs only (Touch or Tilt), spawns collision sparks & heavy haptics,
/// and smoothly tracks the local car in landscape view.
@MainActor
final class PKRaceController {
    private(set) var session: RollbackSession
    private var accumulator = FixedTimestepAccumulator()
    private(set) var inputProvider: any RaceInputProvider
    let haptics = PhoneHapticsEngine()

    private(set) var collisionSparks: [PKCollisionSpark] = []
    var lastFrameDate: Date?
    var didReportFinish: Bool = false

    // Live UI telemetry mirrored from local touch zones & collision callout.
    var leftTouchActive: Bool = false
    var rightTouchActive: Bool = false
    var flickVisualTimer: Double = 0
    var flickVisualSide: Int = 0
    var collisionCalloutTimer: Double = 0

    // Smooth track-up camera state following local car.
    var cameraPosition: Vec2
    var cameraWorldRotation: Double
    var cameraZoomNormalized: Double

    var localSlot: PKPlayerSlot { session.localSlot }
    var localEngine: RunEngine { session.engine.engine(for: session.localSlot) }
    var opponentEngine: RunEngine { session.engine.engine(for: session.localSlot.opponent) }
    var inputSource: InputSource { inputProvider.inputSource }
    var currentSteering: Double { inputProvider.currentSteering }
    var currentTiltDegrees: Double? { inputProvider.currentTiltDegrees }
    var isHandbrakeActive: Bool { inputProvider.isHandbrakeActive }

    var activeTiltMaxDegrees: Double {
        (inputProvider as? TiltRaceInputProvider)?.maxTiltDegrees
            ?? HairpinPreferences.defaultPhoneTiltMaxDegrees
    }

    init(
        config: PKMatchLaunchConfig,
        preferences: HairpinPreferences,
        cameraMode: RemoteCameraMode = .close
    ) {
        let engine = MatchEngine(trackSlot: config.stageSlot, winMode: config.winMode)
        let session = RollbackSession(engine: engine, localSlot: config.localSlot)
        self.session = session
        self.inputProvider = Self.makeLocalProvider(preferences: preferences)

        let local = engine.engine(for: config.localSlot)
        self.cameraPosition = local.car.position
        self.cameraWorldRotation = Math2D.normalizeAngle(-.pi / 2.0 - local.lastQuery.tangent.angle)
        self.cameraZoomNormalized = cameraMode == .overview ? 1.0 : 0.0
    }

    func resetForRematch(
        config: PKMatchLaunchConfig,
        preferences: HairpinPreferences,
        cameraMode: RemoteCameraMode
    ) {
        inputProvider.stop()
        let engine = MatchEngine(trackSlot: config.stageSlot, winMode: config.winMode)
        self.session = RollbackSession(engine: engine, localSlot: config.localSlot)
        self.accumulator.reset()
        self.inputProvider = Self.makeLocalProvider(preferences: preferences)

        let local = engine.engine(for: config.localSlot)
        self.cameraPosition = local.car.position
        self.cameraWorldRotation = Math2D.normalizeAngle(-.pi / 2.0 - local.lastQuery.tangent.angle)
        self.cameraZoomNormalized = cameraMode == .overview ? 1.0 : 0.0
        self.collisionSparks.removeAll()
        self.lastFrameDate = nil
        self.didReportFinish = false
        self.leftTouchActive = false
        self.rightTouchActive = false
        self.flickVisualTimer = 0
        self.flickVisualSide = 0
        self.collisionCalloutTimer = 0
    }

    func startInput() {
        inputProvider.start()
        haptics.start()
    }

    func stopInput() {
        inputProvider.stop()
        haptics.stop()
        leftTouchActive = false
        rightTouchActive = false
    }

    func recalibrateInput() {
        inputProvider.recalibrate()
    }

    func updateTouchZones(left: Bool, right: Bool) {
        leftTouchActive = left
        rightTouchActive = right
        if let touch = inputProvider as? TouchRaceInputProvider {
            touch.setZones(left: left, right: right)
        }
    }

    func updateTiltHandbrake(_ pressed: Bool) {
        if let tilt = inputProvider as? TiltRaceInputProvider {
            tilt.setHandbrake(pressed)
        }
    }

    func updateBrakeButton(_ pressed: Bool) {
        if let touch = inputProvider as? TouchRaceInputProvider {
            touch.setBrakeButton(pressed)
        } else if let tilt = inputProvider as? TiltRaceInputProvider {
            tilt.setBrakeButton(pressed)
        }
    }

    func triggerLocalNitro() {
        if let touch = inputProvider as? TouchRaceInputProvider {
            touch.triggerNitro()
        } else if let tilt = inputProvider as? TiltRaceInputProvider {
            tilt.triggerNitro()
        }
    }

    func ingestRemoteBundle(
        _ bundle: PKInputBundlePacket,
        onSendChecksum: (UInt32, UInt64) -> Void
    ) {
        let result = session.receiveRemoteBundle(bundle)
        if let checksum = result.outboundChecksum {
            onSendChecksum(checksum.tick, checksum.value)
        }
    }

    func ingestRemoteChecksum(tick: UInt32, value: UInt64) {
        _ = session.receiveRemoteChecksum(tick: tick, value: value)
    }

    func advance(
        to now: Date,
        cameraMode: RemoteCameraMode,
        hapticsEnabled: Bool,
        autoTriggerNitro: Bool,
        onSendInput: (PKInputBundlePacket) -> Void,
        onSendChecksum: (UInt32, UInt64) -> Void,
        onFinish: @escaping @MainActor (PKMatchResult) -> Void
    ) {
        let dt: Double
        if let prev = lastFrameDate {
            dt = Math2D.clamp(now.timeIntervalSince(prev), min: 1.0 / 120.0, max: 1.0 / 15.0)
        } else {
            dt = FixedTimestep.stepDt
        }
        lastFrameDate = now

        if let finishedResult = session.engine.matchResult {
            updateCollisionSparks(dt: dt)
            reportFinishIfNeeded(finishedResult, onFinish: onFinish)
            return
        }

        if collisionCalloutTimer > 0 {
            collisionCalloutTimer = max(0, collisionCalloutTimer - dt)
        }
        if flickVisualTimer > 0 {
            flickVisualTimer = max(0, flickVisualTimer - dt)
            if flickVisualTimer == 0 {
                flickVisualSide = 0
            }
        }

        accumulator.advance(deltaTime: dt) { stepDt in
            guard !session.engine.isFinished else { return }
            var input = inputProvider.nextFrame(dt: stepDt)
            if autoTriggerNitro && localEngine.isNitroReady && !input.nitroBoost {
                input = SteeringFrame(
                    steering: input.steering,
                    flickImpulse: input.flickImpulse,
                    handbrake: input.handbrake,
                    nitroBoost: true
                )
            }
            if abs(input.flickImpulse) > 0.1 {
                flickVisualSide = input.flickImpulse < 0 ? -1 : 1
                flickVisualTimer = 0.55
            }
            let tickResult = session.advanceLocalTick(input: input)
            onSendInput(tickResult.outboundInputPacket)

            if let checksum = tickResult.outboundChecksum {
                onSendChecksum(checksum.tick, checksum.value)
            }
            if let cue = tickResult.stepEvents.haptic(for: localSlot) {
                haptics.play(cue, enabled: hapticsEnabled)
            }
            if let collision = tickResult.stepEvents.collision {
                collisionCalloutTimer = 0.85
                spawnCollisionSparks(for: collision)
                haptics.play(.wallHit, enabled: hapticsEnabled)
            }
        }

        updateCollisionSparks(dt: dt)

        // Smooth track-up camera follow anchored to local car.
        let local = localEngine
        let aheadSample = session.engine.track.sample(atDistance: local.lastQuery.distanceAlongTrack + 52.0)
        let blendedTangent = Math2D.lerp(local.lastQuery.tangent, aheadSample.tangent, t: 0.45).normalized
        let targetRotation = Math2D.normalizeAngle(-.pi / 2.0 - blendedTangent.angle)
        let rotDelta = Math2D.normalizeAngle(targetRotation - cameraWorldRotation)
        cameraWorldRotation = Math2D.normalizeAngle(cameraWorldRotation + rotDelta * min(1.0, 5.2 * dt))
        cameraPosition = Math2D.lerp(cameraPosition, local.car.position, t: min(1.0, 14.0 * dt))
        let targetZoom: Double = cameraMode == .overview ? 1.0 : 0.0
        cameraZoomNormalized += (targetZoom - cameraZoomNormalized) * min(1.0, 6.5 * dt)

        if let finishedResult = session.engine.matchResult {
            reportFinishIfNeeded(finishedResult, onFinish: onFinish)
        }
    }

    // MARK: - Private Helpers

    private func reportFinishIfNeeded(
        _ result: PKMatchResult,
        onFinish: @escaping @MainActor (PKMatchResult) -> Void
    ) {
        guard !didReportFinish else { return }
        didReportFinish = true
        Task { @MainActor in
            onFinish(result)
        }
    }

    private func spawnCollisionSparks(for event: CarCollisionEvent) {
        let baseAngle = event.normal.angle
        let speedScale = Math2D.clamp(45.0 + event.impactSpeed * 0.9, min: 50.0, max: 140.0)
        for index in 0..<10 {
            let spread = (Double(index) / 9.0 - 0.5) * .pi * 1.4
            let angle = baseAngle + spread + (index % 2 == 0 ? 0.0 : .pi)
            let speed = speedScale * (0.55 + Double((index * 37) % 10) * 0.06)
            let life = 0.24 + Double((index * 19) % 7) * 0.025
            collisionSparks.append(
                PKCollisionSpark(
                    position: event.contactPoint,
                    velocity: Vec2(x: cos(angle) * speed, y: sin(angle) * speed),
                    remainingLife: life,
                    maxLife: life,
                    isWhiteHot: index % 3 == 0
                )
            )
        }
        if collisionSparks.count > 48 {
            collisionSparks.removeFirst(collisionSparks.count - 48)
        }
    }

    private func updateCollisionSparks(dt: Double) {
        guard !collisionSparks.isEmpty else { return }
        let damping = max(0.0, 1.0 - 3.6 * dt)
        for idx in collisionSparks.indices {
            collisionSparks[idx].position = collisionSparks[idx].position + collisionSparks[idx].velocity * dt
            collisionSparks[idx].velocity = collisionSparks[idx].velocity * damping
            collisionSparks[idx].remainingLife -= dt
        }
        collisionSparks.removeAll { $0.remainingLife <= 0 }
    }

    private static func makeLocalProvider(preferences: HairpinPreferences) -> any RaceInputProvider {
        switch preferences.phoneControlMode {
        case .touch:
            return TouchRaceInputProvider(sensitivityScale: preferences.phoneTouchSensitivityScale)
        case .tilt:
            return TiltRaceInputProvider(maxTiltDegrees: preferences.phoneTiltMaxDegrees)
        }
    }
}
