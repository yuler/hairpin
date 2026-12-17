import HairpinKit
import SwiftUI

/// Pure OLED Apple Watch Remote Controller view paired with iPhone's `RemoteRaceView`.
/// Streaming filter & gesture state lives in sibling file `WatchRemoteStreamController.swift`.
struct RemoteControllerView: View {
    @Environment(\.hpTheme) private var palette

    let initialSlotID: String
    let mode: ControlMode
    let crownSensitivityScale: Double
    let rollMaxDegrees: Double
    let rollMonitor: WristRollMonitor
    let syncManager: WatchSyncManager
    let onExit: () -> Void

    @State private var currentSlotID: String
    @State private var phase: RemoteSessionPhase = .lobby
    @State private var stream: WatchRemoteStreamController
    @State private var crownValue: Double = 0
    @State private var countdownTick: Int = 3
    @State private var countdownTask: Task<Void, Never>?
    @State private var telemetry = RemoteTelemetrySnapshot(
        remainingTime: RunEngine.runDuration,
        score: 0,
        combo: 1,
        nitroCharge: 0,
        isNitroActive: false,
        isInSweetSpot: false,
        isHandbrakeActive: false,
        steering: 0
    )
    @State private var finishResult: (score: Int, maxCombo: Int, nitroCount: Int, isNewBest: Bool)?
    @State private var nitroFlashUntil: Date = .distantPast
    @FocusState private var isCrownFocused: Bool

    init(
        initialSlotID: String,
        mode: ControlMode,
        crownSensitivityScale: Double,
        rollMaxDegrees: Double,
        rollMonitor: WristRollMonitor,
        syncManager: WatchSyncManager,
        onExit: @escaping () -> Void
    ) {
        self.initialSlotID = initialSlotID
        self.mode = mode
        self.crownSensitivityScale = crownSensitivityScale
        self.rollMaxDegrees = rollMaxDegrees
        self.rollMonitor = rollMonitor
        self.syncManager = syncManager
        self.onExit = onExit
        self._currentSlotID = State(initialValue: initialSlotID)
        self._stream = State(
            initialValue: WatchRemoteStreamController(
                crownSensitivityScale: crownSensitivityScale,
                rollMaxDegrees: rollMaxDegrees
            )
        )
    }

    var body: some View {
        NavigationStack {
            ZStack {
                palette.background.ignoresSafeArea()

                switch phase {
                case .idle, .lobby:
                    lobbyBody
                case .countdown:
                    countdownBody
                case .running:
                    runningBody
                case .paused:
                    pausedBody
                case .finished:
                    resultBody
                }
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    if phase == .running {
                        Button {
                            phase = .paused
                            syncManager.sendRemoteCommand(.pause)
                        } label: {
                            Image(systemName: "pause.fill")
                                .font(.system(size: 12, weight: .bold))
                        }
                        .accessibilityLabel(Text("pause_button_a11y"))
                    } else {
                        Button {
                            WatchHaptics.play(.slideTexture)
                            exitRemote()
                        } label: {
                            Image(systemName: "chevron.left")
                                .font(.system(size: 13, weight: .bold))
                        }
                        .accessibilityLabel(Text("remote_exit_a11y"))
                    }
                }
            }
        }
        .onAppear {
            if mode == .roll {
                rollMonitor.start()
            }
            attachHandlers()
            syncManager.sendRemoteCommand(.watchReady(mode: mode))
            isCrownFocused = true
        }
        .onDisappear {
            countdownTask?.cancel()
            if mode == .roll {
                rollMonitor.stop()
            }
        }
        .onChange(of: syncManager.isReachable) { _, reachable in
            if reachable && phase == .lobby {
                syncManager.sendRemoteCommand(.watchReady(mode: mode))
            }
        }
        .onChange(of: mode) { _, newMode in
            if newMode == .roll {
                rollMonitor.start()
                stream.rollFilter.lockNeutral(rollRadians: rollMonitor.currentRollRadians)
            } else {
                rollMonitor.stop()
                crownValue = 0
                stream.lastCrownValue = 0
                stream.crownFilter.reset()
                isCrownFocused = true
            }
        }
    }

    // MARK: - Lobby

    private var lobbyBody: some View {
        VStack(spacing: 8) {
            HStack(spacing: 5) {
                Circle()
                    .fill(syncManager.isReachable ? palette.green : palette.gold)
                    .frame(width: 7, height: 7)
                Text(syncManager.isReachable ? "remote_watch_connected" : "remote_watch_waiting")
                    .font(.system(size: 10, weight: .bold, design: .rounded))
                    .foregroundStyle(syncManager.isReachable ? palette.green : palette.gold)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(Color.white.opacity(0.08), in: Capsule())

            Text("remote_controller_title")
                .font(.system(size: 13, weight: .heavy, design: .rounded))
                .foregroundStyle(palette.primaryText)

            Text("remote_controller_hint")
                .font(.system(size: 10, weight: .medium, design: .rounded))
                .foregroundStyle(palette.dim)
                .multilineTextAlignment(.center)
                .lineLimit(3)

            Spacer(minLength: 2)

            Button {
                startLocalCountdown(notifyPhone: true)
            } label: {
                Text("remote_start_cta")
                    .font(.system(size: 12, weight: .heavy, design: .rounded))
                    .foregroundStyle(.black)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 9)
                    .background(palette.gold, in: Capsule())
            }
            .buttonStyle(.plain)
            .disabled(!syncManager.isReachable)
            .opacity(syncManager.isReachable ? 1 : 0.45)
        }
        .padding(.horizontal, 10)
        .padding(.bottom, 8)
    }

    // MARK: - Countdown

    private var countdownBody: some View {
        VStack(spacing: 6) {
            Text("remote_syncing_badge")
                .font(.system(size: 10, weight: .bold, design: .rounded))
                .foregroundStyle(palette.cyan)
            Text("\(countdownTick)")
                .font(.system(size: 46, weight: .black, design: .monospaced))
                .foregroundStyle(palette.gold)
            Text(mode == .roll ? "remote_hold_neutral_roll" : "remote_ready_crown")
                .font(.system(size: 10, weight: .medium, design: .rounded))
                .foregroundStyle(palette.dim)
                .multilineTextAlignment(.center)
        }
        .padding(.horizontal, 10)
    }

    // MARK: - Running RC Pad

    private var runningBody: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: phase != .running)) { timeline in
            let _ = stream.stepAndSendIfDue(
                now: timeline.date,
                mode: mode,
                crownValue: crownValue,
                rollRadians: rollMonitor.currentRollRadians,
                transport: syncManager
            )
            let isNitroVisual = telemetry.isNitroActive || timeline.date < nitroFlashUntil
            let isBrakeVisual = stream.handbrakeActive

            VStack(spacing: 6) {
                // Full-area blind touch pad: hold = brake, double tap = nitro.
                ZStack {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(
                            isNitroVisual ? palette.cyan.opacity(0.24) :
                                (isBrakeVisual ? palette.red.opacity(0.24) : Color.white.opacity(0.06))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .stroke(
                                    isNitroVisual ? palette.cyan :
                                        (isBrakeVisual ? palette.red : Color.white.opacity(0.14)),
                                    lineWidth: 1.4
                                )
                        )

                    VStack(spacing: 4) {
                        Text(
                            isNitroVisual ? "NITRO!" :
                                (isBrakeVisual ? "BRAKE" : (telemetry.isInSweetSpot ? "SWEET x\(telemetry.combo)" : "x\(telemetry.combo)"))
                        )
                        .font(.system(size: 11, weight: .heavy, design: .monospaced))
                        .foregroundStyle(
                            isNitroVisual ? palette.cyan :
                                (isBrakeVisual ? palette.red : (telemetry.isInSweetSpot ? palette.gold : palette.dim))
                        )

                        Text(String(format: "%.1fs", telemetry.remainingTime))
                            .font(.system(size: 22, weight: .black, design: .monospaced))
                            .monospacedDigit()
                            .foregroundStyle(.white)

                        Text(telemetry.nitroCharge >= 1.0 ? "remote_nitro_double_tap" : "remote_pad_hint")
                            .font(.system(size: 9, weight: .semibold, design: .rounded))
                            .foregroundStyle(telemetry.nitroCharge >= 1.0 ? palette.cyan : palette.dim)
                            .lineLimit(1)
                    }
                    .padding(6)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { _ in
                            stream.handleTouchChanged()
                        }
                        .onEnded { _ in
                            if stream.handleTouchEnded() {
                                triggerNitroFeedback()
                            }
                        }
                )

                // Nitro charge bar
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.white.opacity(0.14))
                        Capsule()
                            .fill(isNitroVisual || telemetry.nitroCharge >= 1.0 ? palette.cyan : palette.gold)
                            .frame(width: max(0, geo.size.width * CGFloat(Math2D.clamp(telemetry.nitroCharge, min: 0, max: 1))))
                    }
                }
                .frame(height: 6)

                // Steering bar
                GeometryReader { geo in
                    let norm = CGFloat((stream.currentSteering + 1.0) * 0.5)
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.white.opacity(0.14))
                        Circle()
                            .fill(telemetry.isInSweetSpot ? palette.gold : .white)
                            .frame(width: 10, height: 10)
                            .offset(x: max(0, min(geo.size.width - 10, norm * (geo.size.width - 10))))
                    }
                }
                .frame(height: 10)
            }
            .padding(.horizontal, 8)
            .padding(.bottom, 6)
            .overlay(alignment: .bottomTrailing) {
                hardwareDoubleTapTrigger
            }
            .overlay {
                if !syncManager.isReachable {
                    watchDisconnectedOverlay
                }
            }
        }
        .focusable(mode == .crown)
        .digitalCrownRotation(
            $crownValue,
            from: -10_000,
            through: 10_000,
            sensitivity: .high,
            isContinuous: true,
            isHapticFeedbackEnabled: false
        )
    }

    @ViewBuilder
    private var hardwareDoubleTapTrigger: some View {
        if #available(watchOS 11.0, *) {
            Button {
                stream.queueHardwareDoubleTapNitro()
                triggerNitroFeedback()
            } label: {
                Color.clear.frame(width: 1, height: 1)
            }
            .buttonStyle(.plain)
            .handGestureShortcut(.primaryAction)
            .accessibilityHidden(true)
        }
    }

    // MARK: - Paused & Disconnected (1:1 aligned with 01-mvp Liquid Glass pure icons)

    private var pausedBody: some View {
        VStack(spacing: 10) {
            Text("remote_paused_title")
                .font(.system(size: 12, weight: .heavy, design: .rounded))
                .foregroundStyle(.white.opacity(0.92))

            WatchGlassIconButton(
                systemName: "play",
                iconSize: 18,
                diameter: 46,
                style: .prominent(tint: palette.gold, iconColor: palette.gold),
                accessibilityKey: "remote_resume"
            ) {
                phase = .running
                syncManager.sendRemoteCommand(.resume)
            }

            HStack(spacing: 16) {
                WatchGlassIconButton(
                    systemName: "arrow.counterclockwise",
                    iconSize: 15,
                    diameter: 38,
                    style: .glass(tint: nil, iconColor: .white, strokeColor: Color.white.opacity(0.28)),
                    accessibilityKey: "remote_restart"
                ) {
                    startLocalCountdown(notifyPhone: true)
                }

                WatchGlassIconButton(
                    systemName: "xmark",
                    iconSize: 15,
                    diameter: 38,
                    style: .glass(tint: palette.red, iconColor: palette.redLight, strokeColor: palette.red.opacity(0.48)),
                    accessibilityKey: "remote_exit"
                ) {
                    exitRemote()
                }
            }
        }
        .padding(.horizontal, 10)
    }

    private var watchDisconnectedOverlay: some View {
        ZStack {
            Color.black.opacity(0.82).ignoresSafeArea()
            VStack(spacing: 10) {
                Image(systemName: "applewatch.slash")
                    .font(.system(size: 24, weight: .semibold))
                    .foregroundStyle(palette.redLight)

                Text("remote_reconnecting")
                    .font(.system(size: 11, weight: .heavy, design: .rounded))
                    .foregroundStyle(palette.redLight)

                HStack(spacing: 16) {
                    WatchGlassIconButton(
                        systemName: "arrow.counterclockwise",
                        iconSize: 15,
                        diameter: 38,
                        style: .glass(tint: nil, iconColor: .white, strokeColor: Color.white.opacity(0.28)),
                        accessibilityKey: "remote_restart"
                    ) {
                        syncManager.sendRemoteCommand(.watchReady(mode: mode))
                    }

                    WatchGlassIconButton(
                        systemName: "xmark",
                        iconSize: 15,
                        diameter: 38,
                        style: .glass(tint: palette.red, iconColor: palette.redLight, strokeColor: palette.red.opacity(0.48)),
                        accessibilityKey: "remote_exit"
                    ) {
                        exitRemote()
                    }
                }
            }
            .padding(12)
        }
    }

    private var resultBody: some View {
        VStack(spacing: 6) {
            if let res = finishResult {
                if res.isNewBest {
                    Text("remote_new_best")
                        .font(.system(size: 10, weight: .heavy, design: .rounded))
                        .foregroundStyle(palette.gold)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(palette.gold.opacity(0.18), in: Capsule())
                }
                Text(HPFormat.score(res.score))
                    .font(.system(size: 24, weight: .black, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(palette.gold)
                Text("MAX x\(res.maxCombo) · ⚡ \(res.nitroCount)")
                    .font(.system(size: 10, weight: .semibold, design: .monospaced))
                    .foregroundStyle(palette.dim)
            }

            Spacer(minLength: 2)

            Button {
                startLocalCountdown(notifyPhone: true)
            } label: {
                Text("remote_play_again")
                    .font(.system(size: 12, weight: .heavy, design: .rounded))
                    .foregroundStyle(.black)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background(palette.cyan, in: Capsule())
            }
            .buttonStyle(.plain)

            Button {
                exitRemote()
            } label: {
                Text("remote_exit")
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .foregroundStyle(palette.dim)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 10)
        .padding(.bottom, 8)
    }

    // MARK: - Sync & Helpers

    private func triggerNitroFeedback() {
        if telemetry.nitroCharge >= 1.0 {
            nitroFlashUntil = Date().addingTimeInterval(0.35)
            WatchHaptics.play(.nitroBoost)
        }
    }

    private func attachHandlers() {
        syncManager.setRemoteCommandHandler { command in
            switch command {
            case .openLobby(let slotID, _):
                countdownTask?.cancel()
                currentSlotID = slotID
                finishResult = nil
                phase = .lobby
                syncManager.sendRemoteCommand(.watchReady(mode: mode))
            case .startCountdown(let slotID):
                currentSlotID = slotID
                startLocalCountdown(notifyPhone: false)
            case .beginRun:
                beginStreaming()
            case .pause:
                if phase == .running {
                    phase = .paused
                }
            case .resume:
                if phase == .paused {
                    phase = .running
                }
            case .restart:
                startLocalCountdown(notifyPhone: false)
            case .exit:
                onExit()
            case .telemetry(let snapshot):
                telemetry = snapshot
            case .haptic(let cue):
                WatchHaptics.play(cue)
            case .finish(let score, let maxCombo, let nitroCount, let isNewBest):
                finishResult = (score, maxCombo, nitroCount, isNewBest)
                phase = .finished
            case .watchReady, .launchStandalone:
                break
            }
        }
    }

    private func startLocalCountdown(notifyPhone: Bool) {
        countdownTask?.cancel()
        finishResult = nil
        countdownTick = 3
        phase = .countdown
        if notifyPhone {
            syncManager.sendRemoteCommand(.startCountdown(slotID: currentSlotID))
        }
        countdownTask = Task {
            for tick in [3, 2, 1] {
                guard !Task.isCancelled else { return }
                await MainActor.run { countdownTick = tick }
                try? await Task.sleep(for: .seconds(1))
            }
        }
    }

    private func beginStreaming() {
        countdownTask?.cancel()
        crownValue = 0
        stream.lastCrownValue = 0
        stream.reset(neutralRoll: rollMonitor.currentRollRadians, mode: mode)
        phase = .running
        isCrownFocused = true
        WatchHaptics.play(.driftStart)
    }

    private func exitRemote() {
        countdownTask?.cancel()
        syncManager.sendRemoteCommand(.exit)
        onExit()
    }
}
