import Foundation
import HairpinKit

/// Drives a Host-Authoritative 60Hz 1v1 PK session outside SwiftUI view invalidation.
/// - Host runs the single authoritative `PKHostSession` (`MatchEngine`) and broadcasts 30Hz snapshots.
/// - Guest runs `PKGuestSession` (0ms local prediction + smooth reconciliation + Host-authoritative HUD/result).
@MainActor
final class PKRaceController {
    private enum RoleSession {
        case host(PKHostSession)
        case guest(PKGuestSession)
    }

    private var roleSession: RoleSession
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

    let localSlot: PKPlayerSlot

    var track: DailyTouge {
        switch roleSession {
        case .host(let s): s.engine.track
        case .guest(let s): s.track
        }
    }

    var winMode: PKWinMode {
        switch roleSession {
        case .host(let s): s.engine.winMode
        case .guest(let s): s.winMode
        }
    }

    var localEngine: RunEngine {
        switch roleSession {
        case .host(let s): s.engine.host
        case .guest(let s): s.localEngine
        }
    }

    var opponentEngine: RunEngine {
        switch roleSession {
        case .host(let s): s.engine.guest
        case .guest(let s): s.opponentEngine
        }
    }

    var currentMatchResult: PKMatchResult? {
        switch roleSession {
        case .host(let s): s.engine.matchResult
        case .guest(let s): s.authoritativeResult
        }
    }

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
        self.localSlot = config.localSlot
        let track = config.stageSlot.generateTrack(durationSeconds: RunEngine.runDuration)
        self.roleSession = Self.makeSession(slot: config.localSlot, track: track, winMode: config.winMode)
        self.inputProvider = Self.makeLocalProvider(preferences: preferences)

        let local: RunEngine
        switch self.roleSession {
        case .host(let s): local = s.engine.host
        case .guest(let s): local = s.localEngine
        }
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
        let track = config.stageSlot.generateTrack(durationSeconds: RunEngine.runDuration)
        self.roleSession = Self.makeSession(slot: config.localSlot, track: track, winMode: config.winMode)
        self.accumulator.reset()
        self.inputProvider = Self.makeLocalProvider(preferences: preferences)

        let local = localEngine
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

    // MARK: - Network Ingestion

    func ingestGuestInput(_ packet: PKGuestInputPacket) {
        guard case .host(var hostSession) = roleSession else { return }
        hostSession.receiveGuestInput(packet)
        roleSession = .host(hostSession)
    }

    func ingestHostSnapshot(
        _ snapshot: PKStateSnapshotPacket,
        hapticsEnabled: Bool,
        onFinish: @escaping @MainActor (PKMatchResult) -> Void
    ) {
        guard case .guest(var guestSession) = roleSession else { return }
        let effect = guestSession.receiveHostSnapshot(snapshot)
        roleSession = .guest(guestSession)

        if let contact = effect.collisionPoint {
            collisionCalloutTimer = 0.85
            spawnCollisionSparks(at: contact, normalAngle: localEngine.car.velocityAngle, impactSpeed: 75)
            haptics.play(.wallHit, enabled: hapticsEnabled)
        }
        if let result = effect.finalResult {
            reportFinishIfNeeded(result, onFinish: onFinish)
        }
    }

    func ingestFinalResult(
        _ result: PKMatchResult,
        onFinish: @escaping @MainActor (PKMatchResult) -> Void
    ) {
        if case .guest(var guestSession) = roleSession {
            guestSession.receiveFinalResult(result)
            roleSession = .guest(guestSession)
        }
        reportFinishIfNeeded(result, onFinish: onFinish)
    }

    // MARK: - Frame Advance

    func advance(
        to now: Date,
        cameraMode: RemoteCameraMode,
        hapticsEnabled: Bool,
        autoTriggerNitro: Bool,
        onSendSnapshot: (PKStateSnapshotPacket) -> Void,
        onSendGuestInput: (PKGuestInputPacket) -> Void,
        onSendFinalResult: (PKMatchResult) -> Void,
        onFinish: @escaping @MainActor (PKMatchResult) -> Void
    ) {
        let dt: Double
        if let prev = lastFrameDate {
            dt = Math2D.clamp(now.timeIntervalSince(prev), min: 1.0 / 120.0, max: 1.0 / 15.0)
        } else {
            dt = FixedTimestep.stepDt
        }
        lastFrameDate = now

        if let finishedResult = currentMatchResult {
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
            guard currentMatchResult == nil else { return }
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

            switch roleSession {
            case .host(var hostSession):
                let out = hostSession.advanceTick(hostInput: input)
                roleSession = .host(hostSession)
                if let snapshot = out.outboundSnapshot {
                    onSendSnapshot(snapshot)
                }
                if let finalResult = out.outboundFinalResult {
                    onSendFinalResult(finalResult)
                }
                if let cue = out.stepEvents.haptic(for: .host) {
                    haptics.play(cue, enabled: hapticsEnabled)
                }
                if let collision = out.stepEvents.collision {
                    collisionCalloutTimer = 0.85
                    spawnCollisionSparks(
                        at: collision.contactPoint,
                        normalAngle: collision.normal.angle,
                        impactSpeed: collision.impactSpeed
                    )
                    haptics.play(.wallHit, enabled: hapticsEnabled)
                }

            case .guest(var guestSession):
                let out = guestSession.advanceLocalTick(input: input)
                roleSession = .guest(guestSession)
                onSendGuestInput(out.outboundInput)
                if let cue = out.localHaptic {
                    haptics.play(cue, enabled: hapticsEnabled)
                }
            }
        }

        updateCollisionSparks(dt: dt)

        // Smooth track-up camera follow anchored to local car.
        let local = localEngine
        let aheadSample = track.sample(atDistance: local.lastQuery.distanceAlongTrack + 52.0)
        let blendedTangent = Math2D.lerp(local.lastQuery.tangent, aheadSample.tangent, t: 0.45).normalized
        let targetRotation = Math2D.normalizeAngle(-.pi / 2.0 - blendedTangent.angle)
        let rotDelta = Math2D.normalizeAngle(targetRotation - cameraWorldRotation)
        cameraWorldRotation = Math2D.normalizeAngle(cameraWorldRotation + rotDelta * min(1.0, 5.2 * dt))
        cameraPosition = Math2D.lerp(cameraPosition, local.car.position, t: min(1.0, 14.0 * dt))
        let targetZoom: Double = cameraMode == .overview ? 1.0 : 0.0
        cameraZoomNormalized += (targetZoom - cameraZoomNormalized) * min(1.0, 6.5 * dt)

        if let finishedResult = currentMatchResult {
            reportFinishIfNeeded(finishedResult, onFinish: onFinish)
        }
    }

    // MARK: - Private Helpers

    private static func makeSession(slot: PKPlayerSlot, track: DailyTouge, winMode: PKWinMode) -> RoleSession {
        switch slot {
        case .host:
            return .host(PKHostSession(engine: MatchEngine(track: track, winMode: winMode)))
        case .guest:
            return .guest(PKGuestSession(track: track, winMode: winMode))
        }
    }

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

    private func spawnCollisionSparks(at contactPoint: Vec2, normalAngle: Double, impactSpeed: Double) {
        let speedScale = Math2D.clamp(45.0 + impactSpeed * 0.9, min: 50.0, max: 140.0)
        for index in 0..<10 {
            let spread = (Double(index) / 9.0 - 0.5) * .pi * 1.4
            let angle = normalAngle + spread + (index % 2 == 0 ? 0.0 : .pi)
            let speed = speedScale * (0.55 + Double((index * 37) % 10) * 0.06)
            let life = 0.24 + Double((index * 19) % 7) * 0.025
            collisionSparks.append(
                PKCollisionSpark(
                    position: contactPoint,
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
