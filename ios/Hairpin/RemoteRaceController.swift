import Foundation
import HairpinKit

/// Holds 60fps mutable simulation state for the unified landscape race screen outside SwiftUI invalidation.
/// Consumes any `RaceInputProvider` (`TouchRaceInputProvider`, `TiltRaceInputProvider`, or `WatchRemoteInputProvider`),
/// drives `PhoneHapticsEngine` (and Watch haptics/telemetry when in `.watchRemote` mode), and smoothly follows the track.
@MainActor
final class RemoteRaceController {
    var engine: RunEngine
    private(set) var inputProvider: any RaceInputProvider
    let haptics = PhoneHapticsEngine()

    var lastFrameDate: Date?
    var lastTelemetrySentAt: Date = .distantPast
    var didReportFinish: Bool = false

    // Live UI telemetry mirrored from the active provider for overlay rendering.
    var leftTouchActive: Bool = false
    var rightTouchActive: Bool = false
    var flickVisualTimer: Double = 0
    var flickVisualSide: Int = 0 // -1 left, +1 right, 0 none

    // Smooth track-up camera state (eliminates sudden tangent jumps and keeps car centered).
    var cameraPosition: Vec2
    var cameraWorldRotation: Double
    var cameraZoomNormalized: Double

    var inputSource: InputSource { inputProvider.inputSource }
    var currentSteering: Double { inputProvider.currentSteering }
    var currentTiltDegrees: Double? { inputProvider.currentTiltDegrees }
    var isHandbrakeActive: Bool { inputProvider.isHandbrakeActive }
    var isWatchConnected: Bool { inputProvider.isWatchConnected }

    var activeTiltMaxDegrees: Double {
        (inputProvider as? TiltRaceInputProvider)?.maxTiltDegrees
            ?? HairpinPreferences.defaultPhoneTiltMaxDegrees
    }

    init(
        track: DailyTouge,
        mode: ControlMode,
        inputSource: InputSource,
        preferences: HairpinPreferences,
        transport: any RemoteControlTransport,
        runMode: RunMode = .scoreAttack30s,
        starThresholds: StarThresholds? = nil,
        cameraMode: RemoteCameraMode = .close
    ) {
        let eng = RunEngine(
            track: track,
            mode: mode,
            inputSource: inputSource,
            runMode: runMode,
            scoreAttackDuration: preferences.scoreAttackDurationSeconds,
            starThresholds: starThresholds
        )
        self.engine = eng
        self.inputProvider = Self.makeProvider(
            for: inputSource,
            preferences: preferences,
            transport: transport
        )
        self.cameraPosition = eng.car.position
        self.cameraWorldRotation = Math2D.normalizeAngle(-.pi / 2.0 - eng.lastQuery.tangent.angle)
        self.cameraZoomNormalized = cameraMode == .overview ? 1.0 : 0.0
    }

    func reset(
        track: DailyTouge,
        mode: ControlMode,
        inputSource: InputSource,
        preferences: HairpinPreferences,
        transport: any RemoteControlTransport,
        runMode: RunMode = .scoreAttack30s,
        starThresholds: StarThresholds? = nil,
        cameraMode: RemoteCameraMode = .close
    ) {
        inputProvider.stop()
        let eng = RunEngine(
            track: track,
            mode: mode,
            inputSource: inputSource,
            runMode: runMode,
            scoreAttackDuration: preferences.scoreAttackDurationSeconds,
            starThresholds: starThresholds
        )
        self.engine = eng
        self.inputProvider = Self.makeProvider(
            for: inputSource,
            preferences: preferences,
            transport: transport
        )
        self.cameraPosition = eng.car.position
        self.cameraWorldRotation = Math2D.normalizeAngle(-.pi / 2.0 - eng.lastQuery.tangent.angle)
        self.cameraZoomNormalized = cameraMode == .overview ? 1.0 : 0.0
        self.lastFrameDate = nil
        self.lastTelemetrySentAt = .distantPast
        self.didReportFinish = false
        self.leftTouchActive = false
        self.rightTouchActive = false
        self.flickVisualTimer = 0
        self.flickVisualSide = 0
    }

    /// Hot-switches the active `RaceInputProvider` mid-session (e.g., Pause Touch <-> Tilt, or Watch disconnect -> Touch).
    /// Switching into `.phoneTilt` starts motion updates and re-locks `(0, 0)` neutral automatically.
    func switchInputSource(
        to newSource: InputSource,
        preferences: HairpinPreferences,
        transport: any RemoteControlTransport
    ) {
        guard inputProvider.inputSource != newSource else {
            if newSource == .phoneTilt {
                inputProvider.recalibrate()
            }
            return
        }
        inputProvider.stop()
        leftTouchActive = false
        rightTouchActive = false
        let next = Self.makeProvider(for: newSource, preferences: preferences, transport: transport)
        inputProvider = next
        next.start()
        if newSource == .phoneTilt {
            next.recalibrate()
        }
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

    func triggerPhoneNitro() {
        if let touch = inputProvider as? TouchRaceInputProvider {
            touch.triggerNitro()
        } else if let tilt = inputProvider as? TiltRaceInputProvider {
            tilt.triggerNitro()
        }
    }

    func ingestWatchPacket(_ packet: RemoteControlPacket, at now: Date = .now) {
        if let watch = inputProvider as? WatchRemoteInputProvider {
            watch.ingestPacket(packet, at: now)
        }
    }

    func markWatchAlive(at now: Date = .now) {
        if let watch = inputProvider as? WatchRemoteInputProvider {
            watch.markAlive(at: now)
        }
    }

    func advance(
        to now: Date,
        cameraMode: RemoteCameraMode,
        hapticsEnabled: Bool,
        autoTriggerNitro: Bool,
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

        if let watchProvider = inputProvider as? WatchRemoteInputProvider,
           watchProvider.isTimedOut(at: now, elapsedTime: engine.elapsedTime) {
            onDisconnect()
            return
        }

        var input = inputProvider.nextFrame(dt: dt)
        if autoTriggerNitro && engine.isNitroReady && !input.nitroBoost {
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
        } else if flickVisualTimer > 0 {
            flickVisualTimer = max(0, flickVisualTimer - dt)
            if flickVisualTimer == 0 {
                flickVisualSide = 0
            }
        }

        if let cue = engine.step(input: input, dt: dt) {
            haptics.play(cue, enabled: hapticsEnabled)
            if inputSource == .watchRemote {
                transport.sendRemoteCommand(.haptic(cue))
            }
        }

        // Smooth track-up camera follow: rotate smoothly along upcoming track tangent
        // and keep the car anchored cleanly in the center-lower sweet spot.
        let aheadSample = engine.track.sample(atDistance: engine.lastQuery.distanceAlongTrack + 52.0)
        let blendedTangent = Math2D.lerp(engine.lastQuery.tangent, aheadSample.tangent, t: 0.45).normalized
        let targetRotation = Math2D.normalizeAngle(-.pi / 2.0 - blendedTangent.angle)
        let rotDelta = Math2D.normalizeAngle(targetRotation - cameraWorldRotation)
        cameraWorldRotation = Math2D.normalizeAngle(cameraWorldRotation + rotDelta * min(1.0, 5.2 * dt))
        cameraPosition = Math2D.lerp(cameraPosition, engine.car.position, t: min(1.0, 14.0 * dt))
        let targetZoom: Double = cameraMode == .overview ? 1.0 : 0.0
        cameraZoomNormalized += (targetZoom - cameraZoomNormalized) * min(1.0, 6.5 * dt)

        // Stream ~10Hz telemetry back to Watch RC dashboard when controlled by Watch.
        if inputSource == .watchRemote && now.timeIntervalSince(lastTelemetrySentAt) >= 0.10 {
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
        let baseSummary = engine.makeSummary()
        let activeSource = inputProvider.inputSource
        let finalSummary: RunSummary
        if baseSummary.inputSource == activeSource {
            finalSummary = baseSummary
        } else {
            finalSummary = RunSummary(
                seed: baseSummary.seed,
                score: baseSummary.score,
                maxCombo: baseSummary.maxCombo,
                maxSlipDegrees: baseSummary.maxSlipDegrees,
                apexCount: baseSummary.apexCount,
                wallTapCount: baseSummary.wallTapCount,
                driftChainCount: baseSummary.driftChainCount,
                wallHitCount: baseSummary.wallHitCount,
                nitroCount: baseSummary.nitroCount,
                mode: baseSummary.mode,
                inputSource: activeSource,
                runMode: baseSummary.runMode,
                elapsedTime: baseSummary.elapsedTime,
                starsEarned: baseSummary.starsEarned,
                trace: baseSummary.trace,
                ghost: baseSummary.ghost
            )
        }
        Task { @MainActor in
            onFinish(finalSummary)
        }
    }

    private static func makeProvider(
        for source: InputSource,
        preferences: HairpinPreferences,
        transport: any RemoteControlTransport
    ) -> any RaceInputProvider {
        switch source {
        case .phoneTouch:
            return TouchRaceInputProvider(sensitivityScale: preferences.phoneTouchSensitivityScale)
        case .phoneTilt:
            return TiltRaceInputProvider(maxTiltDegrees: preferences.phoneTiltMaxDegrees)
        case .watchRemote, .watchCrown, .watchRoll:
            return WatchRemoteInputProvider(transport: transport)
        }
    }
}
