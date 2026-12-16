import HairpinKit
import SwiftUI
import UIKit

/// Full-screen portrait Remote Control race experience on iPhone.
/// Simulation state lives in `RemoteRaceController.swift`; lobby/pause/result live in `RemoteRaceOverlays.swift`.
struct RemoteRaceView: View {
    let slot: TrackSlot
    let track: DailyTouge
    let store: CompanionStore
    let syncManager: PhoneSyncManager
    let onSelectNextLevel: ((Int) -> Void)?
    let onDismiss: () -> Void

    @State private var phase: RemoteSessionPhase = .lobby
    @State private var countdownValue: Int = 3
    @State private var countdownTask: Task<Void, Never>?
    @State private var isWatchReady: Bool = false
    @State private var isDisconnectedPause: Bool = false
    @State private var useDebugControls: Bool = false
    @State private var controller: RemoteRaceController
    @State private var finalSummary: RunSummary?
    @State private var isNewRemoteBest: Bool = false

    init(
        slot: TrackSlot,
        track: DailyTouge,
        store: CompanionStore,
        syncManager: PhoneSyncManager,
        onSelectNextLevel: ((Int) -> Void)? = nil,
        onDismiss: @escaping () -> Void
    ) {
        self.slot = slot
        self.track = track
        self.store = store
        self.syncManager = syncManager
        self.onSelectNextLevel = onSelectNextLevel
        self.onDismiss = onDismiss
        self._controller = State(
            initialValue: RemoteRaceController(
                track: track,
                mode: store.controlMode,
                runMode: slot.runMode,
                starThresholds: slot.campaignLevel?.starThresholds,
                cameraMode: store.remoteCameraMode
            )
        )
    }

    private var palette: CompanionPalette { CompanionPalette(isDark: store.theme == .dark) }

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
                    onExit: exitRemoteSession,
                    onStartRemote: {
                        useDebugControls = false
                        startCountdown(notifyWatch: true)
                    },
                    onStartDebug: {
                        useDebugControls = true
                        startCountdown(notifyWatch: false)
                    }
                )
            case .countdown, .running, .paused:
                raceStageView
            case .finished:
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
                    palette: palette,
                    summary: finalSummary,
                    isNewRemoteBest: isNewRemoteBest,
                    onExit: exitRemoteSession,
                    onNextLevel: nextLevelAction,
                    onPlayAgain: {
                        restartRun(notifyWatch: !useDebugControls)
                    }
                )
            }
        }
        .statusBarHidden(phase == .running || phase == .countdown)
        .onAppear {
            UIApplication.shared.isIdleTimerDisabled = true
            attachRemoteHandlers()
            syncManager.sendRemoteCommand(.openLobby(slotID: slot.id, trackTag: slot.shortTag))
        }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = false
            countdownTask?.cancel()
            syncManager.setActiveRemoteHandlers(onPacket: nil, onCommand: nil)
        }
        .onChange(of: slot) { _, newSlot in
            handleSlotTransition(to: newSlot)
        }
    }

    // MARK: - Live Stage (Countdown + Running + Paused Overlay)

    private var raceStageView: some View {
        let darkStagePalette = CompanionPalette(isDark: true)

        return ZStack {
            // Edge-to-edge full-bleed dark asphalt background (zero white bars in Light/Dark mode).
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

                    VStack {
                        topHUD(engine: eng)
                        Spacer()
                        if useDebugControls && phase == .running {
                            debugVirtualPad(isNitroReady: eng.isNitroReady)
                        }
                        if phase == .running {
                            bottomTelemetryHUD(engine: eng)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .padding(.bottom, 12)
                }
            }

            if phase == .countdown {
                countdownOverlay
            } else if phase == .paused {
                RemotePausedOverlay(
                    palette: darkStagePalette,
                    isDisconnectedPause: isDisconnectedPause,
                    onResume: { resumeRun(notifyWatch: true) },
                    onDebugContinue: {
                        useDebugControls = true
                        resumeRun(notifyWatch: false)
                    },
                    onRestart: { restartRun(notifyWatch: true) },
                    onExit: exitRemoteSession
                )
            }
        }
    }

    private func topHUD(engine: RunEngine) -> some View {
        HStack {
            if phase == .countdown {
                PhoneGlassCircleButton(
                    systemName: "chevron.left",
                    iconSize: 15,
                    diameter: 38,
                    forceDarkSurface: true,
                    accessibilityKey: "remote_back"
                ) {
                    exitRemoteSession()
                }
            } else {
                HStack(spacing: 8) {
                    PhoneGlassCircleButton(
                        systemName: "pause",
                        iconSize: 14,
                        diameter: 36,
                        forceDarkSurface: true,
                        accessibilityKey: "remote_paused_title"
                    ) {
                        pauseRun(disconnected: false, notifyWatch: true)
                    }

                    PhoneGlassCapsuleButton(
                        forceDarkSurface: true,
                        strokeColor: store.remoteCameraMode == .overview ? palette.accentGold.opacity(0.65) : nil,
                        accessibilityKey: "settings_camera_mode"
                    ) {
                        store.setRemoteCameraMode(store.remoteCameraMode.toggled)
                    } content: {
                        Image(
                            systemName: store.remoteCameraMode == .close
                                ? "arrow.down.right.and.arrow.up.left"
                                : "arrow.up.left.and.arrow.down.right"
                        )
                        .font(.system(size: 11, weight: .bold))
                        Text(store.remoteCameraMode == .close ? "camera_close_short" : "camera_overview_short")
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .lineLimit(1)
                    }
                    .foregroundStyle(store.remoteCameraMode == .overview ? palette.accentGold : .white)
                }
            }

            Spacer()

            if phase == .countdown {
                PhoneGlassCapsule(forceDarkSurface: true) {
                    Circle()
                        .fill(palette.accentGreen)
                        .frame(width: 7, height: 7)
                    Text("remote_syncing_badge")
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                }
            } else {
                PhoneGlassCapsule(forceDarkSurface: true) {
                    if engine.runMode == .timeTrial {
                        Text(String(format: "%.2fs", engine.elapsedTime))
                            .font(.system(size: 17, weight: .heavy, design: .monospaced))
                            .monospacedDigit()
                            .foregroundStyle(engine.isNitroActive || engine.isApexBoostActive ? palette.accentCyan : .white)
                    } else {
                        Text(String(format: "%.1fs", engine.remainingTime))
                            .font(.system(size: 17, weight: .heavy, design: .monospaced))
                            .monospacedDigit()
                            .foregroundStyle(engine.isNitroActive ? palette.accentCyan : .white)
                    }
                }
            }

            Spacer()

            if phase == .countdown {
                Color.clear.frame(width: 38, height: 38)
            } else {
                PhoneGlassCapsule(
                    forceDarkSurface: true,
                    strokeColor: engine.isNitroActive ? palette.accentCyan.opacity(0.75) : nil
                ) {
                    if engine.isNitroActive {
                        Text("⚡ BOOST")
                            .font(.system(size: 13, weight: .black, design: .monospaced))
                            .foregroundStyle(palette.accentCyan)
                    } else if engine.isApexBoostActive {
                        Text("APEX+")
                            .font(.system(size: 13, weight: .black, design: .monospaced))
                            .foregroundStyle(palette.accentCyan)
                    } else if controller.isHandbrakeActive {
                        Text("BRAKE")
                            .font(.system(size: 13, weight: .black, design: .monospaced))
                            .foregroundStyle(palette.accentRed)
                    } else if engine.runMode == .timeTrial {
                        Text("\(Int((engine.lastQuery.progress * 100.0).rounded()))%")
                            .font(.system(size: 14, weight: .heavy, design: .monospaced))
                            .monospacedDigit()
                            .foregroundStyle(palette.accentGold)
                    } else {
                        Text(engine.score.formatted(.number.grouping(.automatic)))
                            .font(.system(size: 14, weight: .heavy, design: .monospaced))
                            .monospacedDigit()
                            .foregroundStyle(palette.accentGold)
                        if engine.combo > 1 {
                            Text("x\(engine.combo)")
                                .font(.system(size: 12, weight: .black, design: .monospaced))
                                .foregroundStyle(palette.accentGold)
                        }
                    }
                }
            }
        }
    }

    private func bottomTelemetryHUD(engine: RunEngine) -> some View {
        let isCrown = store.controlMode == .crown

        return VStack(spacing: 8) {
            HStack(spacing: 8) {
                HStack(spacing: 4) {
                    Image(systemName: "bolt.fill")
                        .font(.system(size: 11, weight: .bold))
                    Text(engine.isNitroActive ? "remote_nitro_active" : (engine.isNitroReady ? "remote_nitro_ready" : "remote_nitro_charging"))
                        .font(.system(size: 11, weight: .heavy, design: .rounded))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
                .foregroundStyle(engine.isNitroActive || engine.isNitroReady ? palette.accentCyan : .white.opacity(0.75))

                Spacer(minLength: 4)

                // Live Control Mode pill (Crown vs Wrist Roll) — tap to switch and sync immediately to Watch
                Button {
                    store.setControlMode(store.controlMode.toggled)
                    syncManager.push(store.makeSyncPayload())
                } label: {
                    HStack(spacing: 4) {
                        if isCrown {
                            Image(systemName: "digitalcrown.arrow.clockwise")
                                .font(.system(size: 11, weight: .bold))
                        } else {
                            WristRollIcon(lineWidth: 2.0)
                                .frame(width: 14, height: 14)
                        }
                        Text(isCrown ? "mode_crown_short" : "mode_roll_short")
                            .font(.system(size: 10.5, weight: .bold, design: .rounded))
                            .lineLimit(1)
                    }
                    .foregroundStyle(isCrown ? palette.accentCyan : palette.accentGold)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3.5)
                    .background(
                        (isCrown ? palette.accentCyan : palette.accentGold).opacity(0.14),
                        in: Capsule()
                    )
                    .overlay(
                        Capsule().stroke(
                            (isCrown ? palette.accentCyan : palette.accentGold).opacity(0.55),
                            lineWidth: 1
                        )
                    )
                }
                .buttonStyle(.plain)

                Spacer(minLength: 4)

                Text(controller.isHandbrakeActive ? "BRAKE" : (engine.isInSweetSpot ? "SWEET" : "\(Int(engine.car.absSlipDegrees))°"))
                    .font(.system(size: 11, weight: .heavy, design: .monospaced))
                    .foregroundStyle(controller.isHandbrakeActive ? palette.accentRed : (engine.isInSweetSpot ? palette.accentGold : .white.opacity(0.7)))
            }

            GeometryReader { geo in
                let fillRatio = engine.isNitroActive
                    ? (engine.nitroRemaining / RunEngine.nitroDuration)
                    : engine.nitroCharge
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.14))
                    Capsule()
                        .fill(engine.isNitroActive ? palette.accentCyan : palette.accentGold)
                        .frame(width: max(0, geo.size.width * CGFloat(Math2D.clamp(fillRatio, min: 0, max: 1))))
                }
            }
            .frame(height: 7)

            GeometryReader { geo in
                let norm = CGFloat((engine.lastSteering + 1.0) * 0.5)
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.14))
                    Circle()
                        .fill(engine.isInSweetSpot ? palette.accentGold : Color.white)
                        .frame(width: 12, height: 12)
                        .offset(x: max(0, min(geo.size.width - 12, norm * (geo.size.width - 12))))
                }
            }
            .frame(height: 12)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(Color.black.opacity(0.74), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(
                    engine.isNitroActive ? palette.accentCyan.opacity(0.8) :
                        (controller.isHandbrakeActive ? palette.accentRed.opacity(0.7) : Color.white.opacity(0.14)),
                    lineWidth: 1.2
                )
        )
    }

    private func debugVirtualPad(isNitroReady: Bool) -> some View {
        HStack(spacing: 10) {
            debugHoldButton("◀") { pressed in
                controller.debugSteer = pressed ? -0.85 : 0
            }
            debugHoldButton("BRAKE", tint: palette.accentRed) { pressed in
                controller.debugHandbrake = pressed
            }
            Button {
                controller.debugNitroQueued = true
            } label: {
                Text("⚡ NITRO")
                    .font(.system(size: 12, weight: .heavy, design: .rounded))
                    .foregroundStyle(isNitroReady ? .black : .white.opacity(0.6))
                    .frame(maxWidth: .infinity)
                    .frame(height: 44)
                    .background(isNitroReady ? palette.accentCyan : Color.white.opacity(0.14), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
            .buttonStyle(.plain)
            debugHoldButton("▶") { pressed in
                controller.debugSteer = pressed ? 0.85 : 0
            }
        }
        .padding(8)
        .background(Color.black.opacity(0.55), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private func debugHoldButton(_ title: String, tint: Color = .white, onChange: @escaping (Bool) -> Void) -> some View {
        Text(title)
            .font(.system(size: 13, weight: .heavy, design: .rounded))
            .foregroundStyle(tint)
            .frame(maxWidth: .infinity)
            .frame(height: 44)
            .background(Color.white.opacity(0.14), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in onChange(true) }
                    .onEnded { _ in onChange(false) }
            )
    }

    private var countdownOverlay: some View {
        ZStack {
            Color.black.opacity(0.45).ignoresSafeArea()
            VStack(spacing: 10) {
                Text("\(countdownValue)")
                    .font(.system(size: 86, weight: .black, design: .monospaced))
                    .foregroundStyle(palette.accentGold)
                Text("remote_countdown_hint")
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
            }
        }
    }

    // MARK: - Actions & Sync

    private func attachRemoteHandlers() {
        syncManager.setActiveRemoteHandlers(
            onPacket: { packet in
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
            if phase == .lobby || phase == .finished {
                useDebugControls = false
                startCountdown(notifyWatch: false)
            }
        case .pause:
            if phase == .running {
                pauseRun(disconnected: false, notifyWatch: false)
            }
        case .resume:
            if phase == .paused {
                resumeRun(notifyWatch: false)
            }
        case .restart:
            restartRun(notifyWatch: false)
        case .exit:
            onDismiss()
        default:
            break
        }
    }

    private func stepIfRunning(at date: Date) {
        guard phase == .running else { return }
        controller.advance(
            to: date,
            cameraMode: store.remoteCameraMode,
            useDebugControls: useDebugControls,
            transport: syncManager,
            onDisconnect: {
                pauseRun(disconnected: true, notifyWatch: false)
            },
            onFinish: { summary in
                let newBest: Bool
                if case .campaign(let levelNum) = slot {
                    let outcome = store.recordRemoteCampaignRun(levelNumber: levelNum, summary: summary)
                    newBest = outcome.isNewBestTime
                    syncManager.push(store.makeSyncPayload())
                } else {
                    newBest = store.recordRemoteRun(slotID: slot.id, summary: summary)
                }
                finalSummary = summary
                isNewRemoteBest = newBest
                phase = .finished
                if !useDebugControls {
                    syncManager.sendRemoteCommand(
                        .finish(
                            score: summary.score,
                            maxCombo: summary.maxCombo,
                            nitroCount: summary.nitroCount,
                            isNewBest: newBest
                        )
                    )
                }
            }
        )
    }

    private func handleSlotTransition(to newSlot: TrackSlot) {
        countdownTask?.cancel()
        if useDebugControls {
            startCountdown(notifyWatch: false)
        } else if syncManager.isReachable {
            startCountdown(notifyWatch: true)
        } else {
            controller.reset(
                track: track,
                mode: store.controlMode,
                runMode: newSlot.runMode,
                starThresholds: newSlot.campaignLevel?.starThresholds,
                cameraMode: store.remoteCameraMode
            )
            finalSummary = nil
            isNewRemoteBest = false
            isDisconnectedPause = false
            isWatchReady = false
            phase = .lobby
            syncManager.sendRemoteCommand(.openLobby(slotID: newSlot.id, trackTag: newSlot.shortTag))
        }
    }

    private func startCountdown(notifyWatch: Bool) {
        countdownTask?.cancel()
        controller.reset(
            track: track,
            mode: store.controlMode,
            runMode: slot.runMode,
            starThresholds: slot.campaignLevel?.starThresholds,
            cameraMode: store.remoteCameraMode
        )
        finalSummary = nil
        isNewRemoteBest = false
        isDisconnectedPause = false
        countdownValue = 3
        phase = .countdown
        if notifyWatch {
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
                controller.lastFrameDate = nil
                controller.lastPacketReceivedAt = .now
                phase = .running
                if !useDebugControls {
                    syncManager.sendRemoteCommand(.beginRun)
                }
            }
        }
    }

    private func pauseRun(disconnected: Bool, notifyWatch: Bool) {
        guard phase == .running else { return }
        isDisconnectedPause = disconnected
        phase = .paused
        if notifyWatch && !useDebugControls {
            syncManager.sendRemoteCommand(.pause)
        }
    }

    private func resumeRun(notifyWatch: Bool) {
        guard phase == .paused else { return }
        isDisconnectedPause = false
        controller.lastFrameDate = nil
        controller.lastPacketReceivedAt = .now
        phase = .running
        if notifyWatch && !useDebugControls {
            syncManager.sendRemoteCommand(.resume)
        }
    }

    private func restartRun(notifyWatch: Bool) {
        startCountdown(notifyWatch: notifyWatch && !useDebugControls)
    }

    private func exitRemoteSession() {
        countdownTask?.cancel()
        if !useDebugControls {
            syncManager.sendRemoteCommand(.exit)
        }
        onDismiss()
    }
}
