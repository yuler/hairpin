import HairpinKit
import SwiftUI
import UIKit

/// Full-screen landscape 1v1 real-time PK race view driven by `PKRaceController` & `PKMatchManager`.
/// Locks orientation to `.landscape` on appear and restores `.portrait` on exit.
struct PKRaceView: View {
    private enum RacePhase: Equatable {
        case countdown
        case running
        case finished
    }

    let matchManager: PKMatchManager
    let store: CompanionStore
    let onExit: () -> Void

    @State private var config: PKMatchLaunchConfig
    @State private var controller: PKRaceController
    @State private var phase: RacePhase = .countdown
    @State private var countdownValue: Int = 3
    @State private var countdownTask: Task<Void, Never>?
    @State private var hintFadeTask: Task<Void, Never>?
    @State private var showOnboardingHints: Bool = false
    @State private var finalResult: PKMatchResult?
    @State private var opponentForfeited: Bool = false
    @State private var miniMapData: LiveMiniMapData

    init(
        initialConfig: PKMatchLaunchConfig,
        matchManager: PKMatchManager,
        store: CompanionStore,
        onExit: @escaping () -> Void
    ) {
        self.matchManager = matchManager
        self.store = store
        self.onExit = onExit
        let ctrl = PKRaceController(
            config: initialConfig,
            preferences: store.preferences,
            cameraMode: store.remoteCameraMode
        )
        self._config = State(initialValue: initialConfig)
        self._miniMapData = State(initialValue: ctrl.localEngine.track.makeLiveMiniMapData())
        self._controller = State(initialValue: ctrl)
    }

    private var darkPalette: CompanionPalette { CompanionPalette(isDark: true) }

    private var isSimulationPaused: Bool {
        phase != .running || matchManager.isDisconnectProtectionActive
    }

    private var touchCaptureMode: RaceTouchCaptureMode {
        guard (phase == .running || phase == .countdown), !matchManager.isDisconnectProtectionActive else {
            return .disabled
        }
        return controller.inputSource == .phoneTilt ? .tiltHandbrake : .touchZones
    }

    var body: some View {
        ZStack {
            darkPalette.bgColor.ignoresSafeArea()

            TimelineView(.animation(minimumInterval: 1.0 / 60.0, paused: isSimulationPaused)) { timeline in
                let _ = advanceIfRunning(now: timeline.date)

                ZStack {
                    Canvas { context, size in
                        PKStageRenderer.drawPKStage(
                            context: context,
                            size: size,
                            track: controller.track,
                            winMode: controller.winMode,
                            localEngine: controller.localEngine,
                            opponentEngine: controller.opponentEngine,
                            palette: darkPalette,
                            chapterTheme: config.stageSlot.campaignLevel.map { ChapterTheme.theme(for: $0.chapter) },
                            isLocalHandbrakeActive: controller.isHandbrakeActive,
                            collisionSparks: controller.collisionSparks,
                            cameraPosition: controller.cameraPosition,
                            cameraWorldRotation: controller.cameraWorldRotation,
                            cameraZoomNormalized: controller.cameraZoomNormalized
                        )
                    }
                    .ignoresSafeArea()

                    TouchZoneVisualOverlay(
                        inputSource: controller.inputSource,
                        leftPressed: controller.leftTouchActive,
                        rightPressed: controller.rightTouchActive,
                        isHandbrakeActive: controller.isHandbrakeActive,
                        flickSide: controller.flickVisualSide,
                        showOnboardingHints: showOnboardingHints,
                        palette: darkPalette
                    )
                    .ignoresSafeArea()

                    if controller.collisionCalloutTimer > 0 && phase == .running {
                        VStack {
                            Spacer()
                            Text("pk_bump_callout")
                                .font(.system(size: 13, weight: .black, design: .rounded))
                                .foregroundStyle(darkPalette.accentGold)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 5)
                                .background(Color.black.opacity(0.72), in: Capsule())
                                .overlay(Capsule().stroke(darkPalette.accentGold.opacity(0.8), lineWidth: 1.3))
                                .shadow(color: darkPalette.accentGold.opacity(0.45), radius: 10)
                                .padding(.bottom, 110)
                        }
                        .allowsHitTesting(false)
                        .transition(.scale(scale: 0.8).combined(with: .opacity))
                    }

                    RaceMultiTouchPad(
                        mode: touchCaptureMode,
                        onTouchZonesChanged: { left, right in
                            controller.updateTouchZones(left: left, right: right)
                        },
                        onTiltHandbrakeChanged: { pressed in
                            controller.updateTiltHandbrake(pressed)
                        }
                    )
                    .ignoresSafeArea()

                    VStack {
                        PKTopHUD(
                            isCountingDown: phase == .countdown,
                            winMode: config.winMode,
                            localEngine: controller.localEngine,
                            opponentEngine: controller.opponentEngine,
                            opponentName: config.opponentName,
                            opponentPhoto: nil,
                            transportKind: matchManager.activeTransportKind,
                            rttMs: matchManager.currentRttMs,
                            connectionQuality: matchManager.connectionQuality,
                            cameraMode: store.remoteCameraMode,
                            palette: darkPalette,
                            onToggleCamera: {
                                store.setRemoteCameraMode(store.remoteCameraMode.toggled)
                            },
                            onExit: handleExit
                        )
                        .padding(.horizontal, 18)
                        .padding(.top, 10)

                        Spacer()

                        if phase == .running {
                            RaceBottomTelemetryHUD(
                                engine: controller.localEngine,
                                inputSource: controller.inputSource,
                                steering: controller.currentSteering,
                                tiltDegrees: controller.currentTiltDegrees,
                                maxTiltDegrees: controller.activeTiltMaxDegrees,
                                isHandbrakeActive: controller.isHandbrakeActive,
                                palette: darkPalette,
                                onBrakeChanged: { pressed in
                                    controller.updateBrakeButton(pressed)
                                },
                                onTriggerNitro: {
                                    controller.triggerLocalNitro()
                                }
                            )
                            .padding(.bottom, 12)
                        }
                    }

                    if store.showMiniMap && (phase == .running || phase == .countdown) {
                        VStack {
                            HStack {
                                Spacer()
                                RaceMiniMapView(
                                    data: miniMapData,
                                    playerWorldPosition: controller.localEngine.car.position,
                                    progress: controller.localEngine.lastQuery.progress,
                                    isCountdown: phase == .countdown,
                                    opponentWorldPosition: controller.opponentEngine.car.position
                                )
                            }
                            Spacer()
                        }
                        .padding(.top, 56)
                        .padding(.trailing, 18)
                        .allowsHitTesting(false)
                    }
                }
            }

            if phase == .countdown {
                countdownOverlay
            }

            if matchManager.isDisconnectProtectionActive && phase != .finished {
                PKDisconnectProtectionOverlay(
                    isOpponentDisconnected: matchManager.isOpponentDisconnected,
                    rttMs: matchManager.currentRttMs,
                    palette: darkPalette,
                    onExit: handleExit
                )
            }

            if phase == .finished {
                PKResultOverlay(
                    result: finalResult,
                    opponentForfeited: opponentForfeited,
                    localSlot: config.localSlot,
                    opponentName: config.opponentName,
                    localDisplayName: matchManager.localDisplayName,
                    localPhoto: nil,
                    opponentPhoto: nil,
                    localRematchReady: matchManager.localRematchReady,
                    remoteRematchReady: matchManager.remoteRematchReady,
                    isOpponentDisconnected: matchManager.isOpponentDisconnected,
                    palette: darkPalette,
                    onRematch: {
                        matchManager.requestRematch()
                    },
                    onExit: handleExit
                )
            }
        }
        .statusBarHidden(true)
        .persistentSystemOverlays(phase == .running ? .hidden : .automatic)
        .onChange(of: matchManager.isDisconnectProtectionActive) { _, paused in
            if !paused {
                controller.lastFrameDate = .now
            }
        }
        .onAppear {
            UIApplication.shared.isIdleTimerDisabled = true
            OrientationLock.lock(.landscape, preferred: .landscapeRight)
            attachMatchCallbacks()
            startCountdown()
        }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = false
            countdownTask?.cancel()
            hintFadeTask?.cancel()
            controller.stopInput()
            detachMatchCallbacks()
            OrientationLock.lock(.portrait)
        }
    }

    // MARK: - Countdown Overlay

    private var countdownOverlay: some View {
        VStack(spacing: 10) {
            Text(countdownValue > 0 ? "\(countdownValue)" : "GO!")
                .font(.system(size: 74, weight: .black, design: .rounded))
                .foregroundStyle(countdownValue > 0 ? .white : darkPalette.accentCyan)
                .shadow(color: .black.opacity(0.65), radius: 14)

            HStack(spacing: 14) {
                HStack(spacing: 5) {
                    PKPlayerAvatar(
                        photo: nil,
                        initial: PKPlayerAvatar.initial(of: matchManager.localDisplayName, fallback: "Y"),
                        tint: darkPalette.accentGold,
                        size: 20
                    )
                    Text("pk_you_label")
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                }
                Text("VS")
                    .font(.system(size: 11, weight: .black, design: .monospaced))
                    .foregroundStyle(darkPalette.accentGold)
                HStack(spacing: 5) {
                    PKPlayerAvatar(
                        photo: nil,
                        initial: PKPlayerAvatar.initial(of: config.opponentName, fallback: "P"),
                        tint: darkPalette.accentCyan,
                        size: 20
                    )
                    Text(config.opponentName)
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(darkPalette.accentCyan)
                        .lineLimit(1)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 6)
            .background(Color.black.opacity(0.55), in: Capsule())
        }
        .allowsHitTesting(false)
    }

    // MARK: - Match Lifecycle & Callbacks

    private func advanceIfRunning(now: Date) {
        guard phase == .running, !matchManager.isDisconnectProtectionActive else { return }
        controller.advance(
            to: now,
            cameraMode: store.remoteCameraMode,
            hapticsEnabled: store.preferences.phoneHapticsEnabled,
            autoTriggerNitro: store.autoTriggerNitro,
            onSendSnapshot: { snapshot in
                matchManager.send(.stateSnapshot(snapshot))
            },
            onSendGuestInput: { inputPacket in
                matchManager.send(.guestInput(inputPacket))
            },
            onSendFinalResult: { result in
                matchManager.send(.matchFinalResult(result))
            },
            onFinish: { result in
                finalResult = result
                phase = .finished
                controller.stopInput()
            }
        )
    }

    private func startCountdown() {
        countdownTask?.cancel()
        hintFadeTask?.cancel()
        phase = .countdown
        countdownValue = 3
        finalResult = nil
        opponentForfeited = false

        controller.startInput()
        controller.recalibrateInput()

        showOnboardingHints = store.preferences.showTouchZoneHints
        let stepMs = max(300, matchManager.launchCountdownMs / 3)

        countdownTask = Task {
            for step in [3, 2, 1] {
                guard !Task.isCancelled else { return }
                await MainActor.run {
                    countdownValue = step
                }
                try? await Task.sleep(for: .milliseconds(stepMs))
            }
            guard !Task.isCancelled else { return }
            await MainActor.run {
                countdownValue = 0
                controller.recalibrateInput()
                controller.lastFrameDate = .now
                phase = .running
                scheduleHintFadeIfNeeded()
            }
        }
    }

    private func scheduleHintFadeIfNeeded() {
        guard showOnboardingHints else { return }
        hintFadeTask?.cancel()
        hintFadeTask = Task {
            try? await Task.sleep(for: .seconds(2.0))
            guard !Task.isCancelled else { return }
            await MainActor.run {
                showOnboardingHints = false
            }
        }
    }

    private func attachMatchCallbacks() {
        matchManager.onStateSnapshot = { snapshot in
            controller.ingestHostSnapshot(
                snapshot,
                hapticsEnabled: store.preferences.phoneHapticsEnabled,
                onFinish: { result in
                    finalResult = result
                    phase = .finished
                    controller.stopInput()
                }
            )
        }
        matchManager.onGuestInput = { packet in
            controller.ingestGuestInput(packet)
        }
        matchManager.onFinalResult = { result in
            controller.ingestFinalResult(result) { resolved in
                finalResult = resolved
                phase = .finished
                controller.stopInput()
            }
        }
        matchManager.onOpponentForfeit = {
            guard phase != .finished else { return }
            opponentForfeited = true
            finalResult = controller.currentMatchResult
            phase = .finished
            controller.stopInput()
        }
        matchManager.onRematchStart = { nextConfig in
            config = nextConfig
            controller.resetForRematch(
                config: nextConfig,
                preferences: store.preferences,
                cameraMode: store.remoteCameraMode
            )
            miniMapData = controller.localEngine.track.makeLiveMiniMapData()
            startCountdown()
        }
    }

    private func detachMatchCallbacks() {
        matchManager.onStateSnapshot = nil
        matchManager.onGuestInput = nil
        matchManager.onFinalResult = nil
        matchManager.onOpponentForfeit = nil
        matchManager.onRematchStart = nil
    }

    private func handleExit() {
        countdownTask?.cancel()
        hintFadeTask?.cancel()
        controller.stopInput()
        detachMatchCallbacks()
        onExit()
    }
}
