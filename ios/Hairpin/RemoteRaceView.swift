import HairpinKit
import SwiftUI
import UIKit

/// Unified full-screen landscape race experience on iPhone supporting:
/// - Native Touch (left/right 36% hot zones + dual-hold handbrake + short-tap flick)
/// - Native Landscape Tilt (CoreMotion single-axis ±25° steering wheel + touch-anywhere handbrake)
/// - Apple Watch Remote Control (16-byte `RemoteControlPacket` stream, with Touch fallback on disconnect)
struct RemoteRaceView: View {
    private static let seenTouchHintsKey = "hairpin.ios.hasSeenTouchHints.v1"

    let slot: TrackSlot
    let track: DailyTouge
    let store: CompanionStore
    let syncManager: PhoneSyncManager
    let initialInputSource: InputSource
    let onSelectNextLevel: ((Int) -> Void)?
    let onDismiss: () -> Void

    @State private var activeInputSource: InputSource
    @State private var phase: RemoteSessionPhase
    @State private var countdownValue: Int = 3
    @State private var countdownTask: Task<Void, Never>?
    @State private var hintFadeTask: Task<Void, Never>?
    @State private var showOnboardingHints: Bool = false
    @State private var isWatchReady: Bool = false
    @State private var isDisconnectedPause: Bool = false
    @State private var controller: RemoteRaceController
    @State private var finalSummary: RunSummary?
    @State private var isNewBest: Bool = false
    @State private var miniMapData: LiveMiniMapData

    init(
        slot: TrackSlot,
        track: DailyTouge,
        store: CompanionStore,
        syncManager: PhoneSyncManager,
        initialInputSource: InputSource = .watchRemote,
        onSelectNextLevel: ((Int) -> Void)? = nil,
        onDismiss: @escaping () -> Void
    ) {
        self.slot = slot
        self.track = track
        self.store = store
        self.syncManager = syncManager
        self.initialInputSource = initialInputSource
        self.onSelectNextLevel = onSelectNextLevel
        self.onDismiss = onDismiss
        self._activeInputSource = State(initialValue: initialInputSource)
        self._phase = State(initialValue: initialInputSource.isPhoneNative ? .countdown : .lobby)
        self._miniMapData = State(initialValue: track.makeLiveMiniMapData())
        self._controller = State(
            initialValue: RemoteRaceController(
                track: track,
                mode: store.controlMode,
                inputSource: initialInputSource,
                preferences: store.preferences,
                transport: syncManager,
                runMode: slot.runMode,
                starThresholds: slot.campaignLevel?.starThresholds,
                cameraMode: store.remoteCameraMode
            )
        )
    }

    private var palette: CompanionPalette { CompanionPalette(isDark: store.theme == .dark) }

    private var touchCaptureMode: RaceTouchCaptureMode {
        guard phase == .running || phase == .countdown else { return .disabled }
        switch activeInputSource {
        case .phoneTouch:
            return .touchZones
        case .phoneTilt:
            return .tiltHandbrake
        case .watchRemote, .watchCrown, .watchRoll:
            return .disabled
        }
    }

    var body: some View {
        ZStack {
            palette.bgColor.ignoresSafeArea()

            switch phase {
            case .idle, .lobby:
                RemoteLobbyView(
                    slot: slot,
                    track: track,
                    palette: palette,
                    isReachable: syncManager.isReachable,
                    isWatchReady: isWatchReady,
                    onExit: exitSession,
                    onStartRemote: {
                        activeInputSource = .watchRemote
                        startCountdown(notifyWatch: true)
                    },
                    onStartPhoneTouch: {
                        activeInputSource = .phoneTouch
                        startCountdown(notifyWatch: false)
                    }
                )
            case .countdown, .running, .paused, .finished:
                raceStageView
            }
        }
        .statusBarHidden(phase == .running || phase == .countdown)
        .persistentSystemOverlays(phase == .running ? .hidden : .automatic)
        .onAppear {
            UIApplication.shared.isIdleTimerDisabled = true
            OrientationLock.lock(.landscape, preferred: .landscapeRight)
            attachRemoteHandlers()
            if initialInputSource.isPhoneNative {
                startCountdown(notifyWatch: false)
            } else {
                syncManager.sendRemoteCommand(.openLobby(slotID: slot.id, trackTag: slot.shortTag))
            }
        }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = false
            countdownTask?.cancel()
            hintFadeTask?.cancel()
            controller.stopInput()
            syncManager.setActiveRemoteHandlers(onPacket: nil, onCommand: nil)
            OrientationLock.lock(.portrait)
        }
        .onChange(of: slot) { _, newSlot in
            handleSlotTransition(to: newSlot)
        }
    }

    private func handleSlotTransition(to newSlot: TrackSlot) {
        countdownTask?.cancel()
        miniMapData = track.makeLiveMiniMapData()
        if activeInputSource.isPhoneNative {
            startCountdown(notifyWatch: false)
        } else if syncManager.isReachable {
            startCountdown(notifyWatch: true)
        } else {
            controller.reset(
                track: track,
                mode: store.controlMode,
                inputSource: activeInputSource,
                preferences: store.preferences,
                transport: syncManager,
                runMode: newSlot.runMode,
                starThresholds: newSlot.campaignLevel?.starThresholds,
                cameraMode: store.remoteCameraMode
            )
            finalSummary = nil
            isNewBest = false
            isDisconnectedPause = false
            isWatchReady = false
            phase = .lobby
            syncManager.sendRemoteCommand(.openLobby(slotID: newSlot.id, trackTag: newSlot.shortTag))
        }
    }

    // MARK: - Live Stage (Countdown + Running + Paused Overlay)

    private func ghostWorldPosition(at elapsedTime: Double) -> Vec2? {
        slot.campaignLevel
            .flatMap { store.campaignProgress.records[$0.number]?.bestGhost }
            .flatMap { $0.sample(at: elapsedTime)?.position }
    }

    private var raceStageView: some View {
        let darkStagePalette = CompanionPalette(isDark: true)

        return ZStack {
            // Edge-to-edge full-bleed dark asphalt background.
            Color(red: 5 / 255, green: 5 / 255, blue: 7 / 255)
                .ignoresSafeArea()

            TimelineView(.animation(minimumInterval: 1.0 / 60.0, paused: phase != .running)) { timeline in
                let _ = stepIfRunning(at: timeline.date)
                let eng = controller.engine

                ZStack {
                    Canvas { context, size in
                        PhoneStageRenderer.drawStage(
                            context: context,
                            size: size,
                            engine: eng,
                            palette: darkStagePalette,
                            chapterTheme: slot.campaignLevel.map { ChapterTheme.theme(for: $0.chapter) },
                            ghostRecording: slot.campaignLevel.flatMap { store.campaignProgress.records[$0.number]?.bestGhost },
                            cosmetics: store.preferences.cosmetics,
                            isHandbrakeActive: controller.isHandbrakeActive,
                            cameraPosition: controller.cameraPosition,
                            cameraWorldRotation: controller.cameraWorldRotation,
                            cameraZoomNormalized: controller.cameraZoomNormalized
                        )
                    }
                    .ignoresSafeArea()

                    if phase == .running || phase == .countdown {
                        TouchZoneVisualOverlay(
                            inputSource: activeInputSource,
                            leftPressed: controller.leftTouchActive,
                            rightPressed: controller.rightTouchActive,
                            isHandbrakeActive: controller.isHandbrakeActive,
                            flickSide: controller.flickVisualSide,
                            showOnboardingHints: showOnboardingHints,
                            palette: darkStagePalette
                        )
                        .ignoresSafeArea()
                    }

                    // Multi-touch capture layer sits beneath top HUD buttons so HUD taps never trigger steering.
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

                    if phase != .finished {
                        VStack {
                            RaceTopHUD(
                                phase: phase,
                                engine: eng,
                                inputSource: activeInputSource,
                                isWatchConnected: syncManager.isReachable,
                                isHandbrakeActive: controller.isHandbrakeActive,
                                cameraMode: store.remoteCameraMode,
                                palette: darkStagePalette,
                                onToggleCamera: {
                                    store.setRemoteCameraMode(store.remoteCameraMode.toggled)
                                },
                                onPause: {
                                    pauseRun(disconnected: false, notifyWatch: activeInputSource == .watchRemote)
                                },
                                onBackFromCountdown: exitSession
                            )

                            Spacer()

                            if phase == .running {
                                RaceBottomTelemetryHUD(
                                    engine: eng,
                                    inputSource: activeInputSource,
                                    steering: controller.currentSteering,
                                    tiltDegrees: controller.currentTiltDegrees,
                                    maxTiltDegrees: controller.activeTiltMaxDegrees,
                                    isHandbrakeActive: controller.isHandbrakeActive,
                                    palette: darkStagePalette,
                                    onBrakeChanged: activeInputSource.isPhoneNative
                                        ? { controller.updateBrakeButton($0) }
                                        : nil,
                                    onTriggerNitro: activeInputSource.isPhoneNative
                                        ? { controller.triggerPhoneNitro() }
                                        : nil
                                )
                            }
                        }
                        .padding(.horizontal, 18)
                        .padding(.top, 10)
                        .padding(.bottom, 10)

                        if store.showMiniMap && (phase == .running || phase == .countdown) {
                            VStack {
                                HStack {
                                    Spacer()
                                    RaceMiniMapView(
                                        data: miniMapData,
                                        playerWorldPosition: eng.car.position,
                                        progress: eng.lastQuery.progress,
                                        isCountdown: phase == .countdown,
                                        ghostWorldPosition: ghostWorldPosition(at: eng.elapsedTime)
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
            }

            if phase == .countdown {
                RaceCountdownOverlay(
                    countdownValue: countdownValue,
                    inputSource: activeInputSource,
                    palette: darkStagePalette
                )
            } else if phase == .paused {
                RemotePausedOverlay(
                    palette: darkStagePalette,
                    inputSource: activeInputSource,
                    isDisconnectedPause: isDisconnectedPause,
                    onResume: { resumeRun(notifyWatch: activeInputSource == .watchRemote) },
                    onSwitchToPhoneMode: { newMode in
                        switchPhoneControlMode(newMode)
                    },
                    onFallbackToTouch: {
                        fallbackWatchDisconnectToTouch()
                    },
                    onRestart: { restartRun(notifyWatch: activeInputSource == .watchRemote) },
                    onExit: exitSession
                )
            } else if phase == .finished {
                let nextLevelAction: (() -> Void)? = {
                    guard case .campaign(let num) = slot,
                          num < CampaignCatalog.totalLevels,
                          store.campaignProgress.isUnlocked(num + 1),
                          let onSelectNextLevel else {
                        return nil
                    }
                    return { onSelectNextLevel(num + 1) }
                }()
                RemoteResultView(
                    palette: darkStagePalette,
                    summary: finalSummary,
                    isNewRemoteBest: isNewBest,
                    onExit: exitSession,
                    onNextLevel: nextLevelAction,
                    onPlayAgain: {
                        restartRun(notifyWatch: activeInputSource == .watchRemote)
                    }
                )
            }
        }
    }

    // MARK: - Actions & Sync

    private func attachRemoteHandlers() {
        syncManager.setActiveRemoteHandlers(
            onPacket: { packet in
                guard activeInputSource == .watchRemote else { return }
                controller.ingestWatchPacket(packet)
                if phase == .paused && isDisconnectedPause {
                    isDisconnectedPause = false
                    controller.lastFrameDate = nil
                    phase = .running
                }
            },
            onCommand: { command in
                handleRemoteCommand(command)
            }
        )
    }

    private func handleRemoteCommand(_ command: RemoteControlCommand) {
        switch command {
        case .watchReady:
            isWatchReady = true
        case .startCountdown:
            if activeInputSource == .watchRemote && (phase == .lobby || phase == .finished) {
                startCountdown(notifyWatch: false)
            }
        case .pause:
            if activeInputSource == .watchRemote && phase == .running {
                pauseRun(disconnected: false, notifyWatch: false)
            }
        case .resume:
            if activeInputSource == .watchRemote && phase == .paused {
                resumeRun(notifyWatch: false)
            }
        case .restart:
            if activeInputSource == .watchRemote {
                restartRun(notifyWatch: false)
            }
        case .exit:
            if activeInputSource == .watchRemote {
                onDismiss()
            }
        default:
            break
        }
    }

    private func stepIfRunning(at date: Date) {
        guard phase == .running else { return }
        controller.advance(
            to: date,
            cameraMode: store.remoteCameraMode,
            hapticsEnabled: store.preferences.phoneHapticsEnabled,
            autoTriggerNitro: store.autoTriggerNitro,
            transport: syncManager,
            onDisconnect: {
                pauseRun(disconnected: true, notifyWatch: false)
            },
            onFinish: { summary in
                let recordedNewBest: Bool
                if case .campaign(let levelNum) = slot {
                    let outcome = store.recordRemoteCampaignRun(levelNumber: levelNum, summary: summary)
                    recordedNewBest = outcome.isNewBestTime
                } else {
                    let pbKey = slot.scoreAttackStorageKey(durationMinutes: store.scoreAttackDurationMinutes)
                    recordedNewBest = store.recordRun(slotID: pbKey, summary: summary)
                }
                syncManager.push(store.makeSyncPayload())
                finalSummary = summary
                isNewBest = recordedNewBest
                controller.stopInput()
                phase = .finished
                if activeInputSource == .watchRemote {
                    syncManager.sendRemoteCommand(
                        .finish(
                            score: summary.score,
                            maxCombo: summary.maxCombo,
                            nitroCount: summary.nitroCount,
                            isNewBest: recordedNewBest
                        )
                    )
                }
            }
        )
    }

    private func startCountdown(notifyWatch: Bool) {
        countdownTask?.cancel()
        hintFadeTask?.cancel()
        controller.reset(
            track: track,
            mode: store.controlMode,
            inputSource: activeInputSource,
            preferences: store.preferences,
            transport: syncManager,
            runMode: slot.runMode,
            starThresholds: slot.campaignLevel?.starThresholds,
            cameraMode: store.remoteCameraMode
        )
        controller.startInput()
        if activeInputSource == .phoneTilt {
            controller.recalibrateInput()
        }

        finalSummary = nil
        isNewBest = false
        isDisconnectedPause = false
        countdownValue = 3
        prepareOnboardingHints()
        phase = .countdown

        if notifyWatch && activeInputSource == .watchRemote {
            syncManager.sendRemoteCommand(.startCountdown(slotID: slot.id))
        }

        countdownTask = Task {
            for tick in [3, 2, 1] {
                guard !Task.isCancelled else { return }
                await MainActor.run { countdownValue = tick }
                try? await Task.sleep(for: .seconds(1))
            }
            guard !Task.isCancelled else { return }
            await MainActor.run {
                if activeInputSource == .phoneTilt {
                    controller.recalibrateInput()
                }
                controller.lastFrameDate = nil
                controller.markWatchAlive()
                phase = .running
                scheduleHintFadeOut()
                if activeInputSource == .watchRemote {
                    syncManager.sendRemoteCommand(.beginRun)
                }
            }
        }
    }

    private func prepareOnboardingHints() {
        guard activeInputSource.isPhoneNative else {
            showOnboardingHints = false
            return
        }
        let hasSeen = UserDefaults.standard.bool(forKey: Self.seenTouchHintsKey)
        showOnboardingHints = store.preferences.showTouchZoneHints || !hasSeen
        if !hasSeen {
            UserDefaults.standard.set(true, forKey: Self.seenTouchHintsKey)
        }
    }

    private func scheduleHintFadeOut() {
        hintFadeTask?.cancel()
        guard showOnboardingHints else { return }
        hintFadeTask = Task {
            try? await Task.sleep(for: .seconds(2))
            guard !Task.isCancelled else { return }
            await MainActor.run {
                withAnimation(.easeOut(duration: 0.45)) {
                    showOnboardingHints = false
                }
            }
        }
    }

    private func pauseRun(disconnected: Bool, notifyWatch: Bool) {
        guard phase == .running else { return }
        isDisconnectedPause = disconnected
        controller.updateTouchZones(left: false, right: false)
        controller.updateTiltHandbrake(false)
        controller.updateBrakeButton(false)
        phase = .paused
        if notifyWatch && activeInputSource == .watchRemote {
            syncManager.sendRemoteCommand(.pause)
        }
    }

    private func resumeRun(notifyWatch: Bool) {
        guard phase == .paused else { return }
        isDisconnectedPause = false
        if activeInputSource == .phoneTilt {
            controller.recalibrateInput()
        }
        controller.lastFrameDate = nil
        controller.markWatchAlive()
        phase = .running
        if notifyWatch && activeInputSource == .watchRemote {
            syncManager.sendRemoteCommand(.resume)
        }
    }

    private func switchPhoneControlMode(_ mode: PhoneControlMode) {
        let newSource = InputSource.phoneNative(mode: mode)
        store.setPhoneControlMode(mode)
        syncManager.push(store.makeSyncPayload())
        activeInputSource = newSource
        controller.switchInputSource(
            to: newSource,
            preferences: store.preferences,
            transport: syncManager
        )
    }

    private func fallbackWatchDisconnectToTouch() {
        activeInputSource = .phoneTouch
        isDisconnectedPause = false
        controller.switchInputSource(
            to: .phoneTouch,
            preferences: store.preferences,
            transport: syncManager
        )
        controller.lastFrameDate = nil
        prepareOnboardingHints()
        phase = .running
        scheduleHintFadeOut()
    }

    private func restartRun(notifyWatch: Bool) {
        startCountdown(notifyWatch: notifyWatch && activeInputSource == .watchRemote)
    }

    private func exitSession() {
        countdownTask?.cancel()
        hintFadeTask?.cancel()
        controller.stopInput()
        if activeInputSource == .watchRemote {
            syncManager.sendRemoteCommand(.exit)
        }
        onDismiss()
    }
}
