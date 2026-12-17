import HairpinKit
import SwiftUI

/// Holds mutable 60fps simulation state outside SwiftUI's `@Observable` invalidation graph
/// so `TimelineView(.animation)` + `Canvas` runs smoothly with zero per-frame view warnings.
@MainActor
final class RunSimulationController {
    var engine: RunEngine
    var crownFilter = CrownSteeringFilter()
    var rollFilter = RollSteeringFilter()
    var lastFrameDate: Date?
    var lastCrownValue: Double = 0
    var handbrakeActive: Bool = false
    var pendingNitroTrigger: Bool = false
    var autoTriggerNitro: Bool = false
    var didReportFinish: Bool = false

    init(
        track: DailyTouge,
        mode: ControlMode,
        runMode: RunMode = .scoreAttack30s,
        starThresholds: StarThresholds? = nil,
        neutralRoll: Double,
        crownSensitivityScale: Double = HairpinPreferences.defaultCrownSensitivityScale,
        rollMaxDegrees: Double = HairpinPreferences.defaultRollMaxDegrees,
        autoTriggerNitro: Bool = false
    ) {
        self.engine = RunEngine(
            track: track,
            mode: mode,
            runMode: runMode,
            starThresholds: starThresholds
        )
        self.crownFilter = CrownSteeringFilter(sensitivityScale: crownSensitivityScale)
        self.rollFilter = RollSteeringFilter(maxRollDegrees: rollMaxDegrees)
        self.autoTriggerNitro = autoTriggerNitro
        if mode == .roll {
            self.rollFilter.lockNeutral(rollRadians: neutralRoll)
        }
    }

    func resetFrameClock() {
        lastFrameDate = nil
        handbrakeActive = false
        pendingNitroTrigger = false
    }

    func triggerNitro() {
        if engine.isNitroReady {
            pendingNitroTrigger = true
        }
    }

    func advance(
        to now: Date,
        crownValue: Double,
        rollRadians: Double,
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

        let fireNitro = (pendingNitroTrigger || autoTriggerNitro) && engine.isNitroReady
        pendingNitroTrigger = false

        let baseInput: SteeringFrame
        switch engine.mode {
        case .crown:
            let delta = crownValue - lastCrownValue
            lastCrownValue = crownValue
            baseInput = crownFilter.update(crownDelta: delta, dt: dt, handbrake: handbrakeActive)
        case .roll:
            baseInput = rollFilter.update(rollRadians: rollRadians, dt: dt, handbrake: handbrakeActive)
        }
        let input = SteeringFrame(
            steering: baseInput.steering,
            flickImpulse: baseInput.flickImpulse,
            handbrake: baseInput.handbrake,
            nitroBoost: fireNitro
        )

        if let cue = engine.step(input: input, dt: dt) {
            WatchHaptics.play(cue)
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

struct RunView: View {
    private struct KeepAwakeTaskKey: Equatable {
        let enabled: Bool
        let token: Int
    }

    @Environment(\.hpTheme) private var palette
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.isLuminanceReduced) private var isLuminanceReduced

    let track: DailyTouge
    let mode: ControlMode
    let chapterTheme: ChapterTheme?
    let ghostRecording: GhostRecording?
    let cosmetics: CosmeticSelection
    let neutralRoll: Double
    let rollMonitor: WristRollMonitor
    let onRestart: () -> Void
    let onExit: () -> Void
    let onFinish: @MainActor (RunSummary) -> Void

    @State private var controller: RunSimulationController
    @State private var crownValue: Double = 0
    @State private var wakePolicy = ScreenWakePolicy()
    @State private var shouldRecalibrateOnResume = false
    @State private var showingKeepAwakeNudge = false
    @State private var touchActivityToken = 0
    @State private var handbrakeDelayTask: Task<Void, Never>?
    @FocusState private var isCrownFocused: Bool

    init(
        track: DailyTouge,
        mode: ControlMode,
        runMode: RunMode = .scoreAttack30s,
        starThresholds: StarThresholds? = nil,
        chapterTheme: ChapterTheme? = nil,
        ghostRecording: GhostRecording? = nil,
        cosmetics: CosmeticSelection = .default,
        neutralRoll: Double,
        crownSensitivityScale: Double = HairpinPreferences.defaultCrownSensitivityScale,
        rollMaxDegrees: Double = HairpinPreferences.defaultRollMaxDegrees,
        autoTriggerNitro: Bool = false,
        rollMonitor: WristRollMonitor,
        onRestart: @escaping () -> Void,
        onExit: @escaping () -> Void,
        onFinish: @escaping @MainActor (RunSummary) -> Void
    ) {
        self.track = track
        self.mode = mode
        self.chapterTheme = chapterTheme
        self.ghostRecording = ghostRecording
        self.cosmetics = cosmetics
        self.neutralRoll = neutralRoll
        self.rollMonitor = rollMonitor
        self.onRestart = onRestart
        self.onExit = onExit
        self.onFinish = onFinish
        self._controller = State(
            initialValue: RunSimulationController(
                track: track,
                mode: mode,
                runMode: runMode,
                starThresholds: starThresholds,
                neutralRoll: neutralRoll,
                crownSensitivityScale: crownSensitivityScale,
                rollMaxDegrees: rollMaxDegrees,
                autoTriggerNitro: autoTriggerNitro
            )
        )
    }

    private var shouldMonitorKeepAwake: Bool {
        mode == .roll && !wakePolicy.isSimulationPaused && !controller.engine.isFinished
    }

    var body: some View {
        ZStack {
            TimelineView(.animation(minimumInterval: 1.0 / 60.0, paused: wakePolicy.isSimulationPaused)) { timeline in
                let _ = advanceIfActive(at: timeline.date)
                let eng = controller.engine
                let isWallAlert = eng.wallAlertTimer > 0

                ZStack {
                    // Full-bleed 60fps Canvas stage (extends into top/bottom rounded watch bezel)
                    Canvas { context, size in
                        RunStageRenderer.drawStage(
                            context: context,
                            size: size,
                            engine: eng,
                            palette: palette,
                            chapterTheme: chapterTheme,
                            ghostRecording: ghostRecording,
                            cosmetics: cosmetics,
                            isHandbrakeActive: controller.handbrakeActive
                        )
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(palette.background)
                    .ignoresSafeArea()
                    .contentShape(Rectangle())
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { _ in
                                handleHandbrakePress()
                            }
                            .onEnded { _ in
                                releaseHandbrake()
                            }
                    )
                    .simultaneousGesture(
                        TapGesture(count: 2)
                            .onEnded {
                                guard !wakePolicy.isSimulationPaused else { return }
                                releaseHandbrake()
                                if controller.engine.isNitroReady {
                                    controller.triggerNitro()
                                    recordTouchActivity()
                                }
                            }
                    )

                    // Safe-area-respecting floating HUD & steering gauge
                    VStack(spacing: 0) {
                        topHudBar(engine: eng, isWallAlert: isWallAlert)

                        Spacer()

                        if eng.isNitroReady && !wakePolicy.isSimulationPaused {
                            watchNitroReadyPill
                                .padding(.bottom, 5)
                                .transition(.opacity.combined(with: .scale(scale: 0.92)))
                        } else if mode == .roll && showingKeepAwakeNudge && !wakePolicy.isSimulationPaused {
                            keepAwakeNudgePill
                                .padding(.bottom, 5)
                                .transition(.opacity)
                        }

                        steeringBar(
                            steering: eng.lastSteering,
                            isWallAlert: isWallAlert,
                            isSweet: eng.isInSweetSpot,
                            isNitroActive: eng.isNitroActive
                        )
                    }
                    .allowsHitTesting(false)
                }
            }

            if !wakePolicy.isSimulationPaused {
                compactPauseButton
            }

            if wakePolicy.isSimulationPaused {
                pauseOverlay
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .focusable(mode == .crown && !wakePolicy.isSimulationPaused)
        .focused($isCrownFocused)
        .digitalCrownRotation(
            $crownValue,
            from: -10_000,
            through: 10_000,
            sensitivity: .high,
            isContinuous: true,
            isHapticFeedbackEnabled: false
        )
        .onAppear {
            wakePolicy.markRunStarted()
            touchActivityToken &+= 1
            showingKeepAwakeNudge = false
            if mode == .roll {
                rollMonitor.start()
            } else {
                isCrownFocused = true
            }
        }
        .onDisappear {
            handbrakeDelayTask?.cancel()
            handbrakeDelayTask = nil
            if mode == .roll {
                rollMonitor.stop()
            }
        }
        .onChange(of: scenePhase) { _, _ in
            syncDisplayState()
        }
        .onChange(of: isLuminanceReduced) { _, _ in
            syncDisplayState()
        }
        .task(id: KeepAwakeTaskKey(enabled: shouldMonitorKeepAwake, token: touchActivityToken)) {
            guard shouldMonitorKeepAwake else {
                showingKeepAwakeNudge = false
                return
            }
            showingKeepAwakeNudge = false
            let delayNs = UInt64(max(0, wakePolicy.keepAwakeNudgeThreshold) * 1_000_000_000)
            try? await Task.sleep(nanoseconds: delayNs)
            guard !Task.isCancelled, shouldMonitorKeepAwake else { return }
            if wakePolicy.shouldShowKeepAwakeNudge() {
                withAnimation(.easeInOut(duration: 0.2)) {
                    showingKeepAwakeNudge = true
                }
            }
        }
    }

    private func advanceIfActive(at date: Date) {
        guard !wakePolicy.isSimulationPaused else { return }
        controller.advance(
            to: date,
            crownValue: crownValue,
            rollRadians: rollMonitor.currentRollRadians,
            onFinish: onFinish
        )
    }

    private func handleHandbrakePress() {
        guard !wakePolicy.isSimulationPaused, !wakePolicy.isWakeTapGuarded() else { return }
        guard !controller.handbrakeActive, handbrakeDelayTask == nil else { return }
        if controller.engine.isNitroReady {
            // Brief grace window when Nitro is ready so double-tapping to ignite doesn't blip handbrake.
            handbrakeDelayTask = Task {
                try? await Task.sleep(for: .milliseconds(140))
                guard !Task.isCancelled else { return }
                await MainActor.run {
                    handbrakeDelayTask = nil
                    guard !wakePolicy.isSimulationPaused else { return }
                    controller.handbrakeActive = true
                    WatchHaptics.play(.slideTexture)
                    recordTouchActivity()
                }
            }
        } else {
            controller.handbrakeActive = true
            WatchHaptics.play(.slideTexture)
            recordTouchActivity()
        }
    }

    private func releaseHandbrake() {
        handbrakeDelayTask?.cancel()
        handbrakeDelayTask = nil
        controller.handbrakeActive = false
    }

    private func recordTouchActivity() {
        wakePolicy.markTouchActivity()
        touchActivityToken &+= 1
        if showingKeepAwakeNudge {
            showingKeepAwakeNudge = false
        }
    }

    private func syncDisplayState() {
        let isActiveFullBrightness = scenePhase == .active && !isLuminanceReduced
        if isActiveFullBrightness {
            if wakePolicy.isDimmedOrBackgrounded {
                shouldRecalibrateOnResume = wakePolicy.markScreenLit()
                if mode == .roll {
                    rollMonitor.start()
                }
            }
        } else {
            wakePolicy.markPaused(isBackground: scenePhase == .background)
            controller.resetFrameClock()
            showingKeepAwakeNudge = false
            if mode == .roll {
                rollMonitor.stop()
            }
        }
    }

    private func pauseManually() {
        guard !wakePolicy.isSimulationPaused, !controller.engine.isFinished else { return }
        wakePolicy.markManualPause()
        controller.resetFrameClock()
        showingKeepAwakeNudge = false
        if mode == .roll {
            rollMonitor.stop()
        } else {
            isCrownFocused = false
        }
        WatchHaptics.play(.slideTexture)
    }

    private func resumeFromPause() {
        guard wakePolicy.confirmResumeTap() else { return }
        if mode == .roll {
            rollMonitor.start()
            if shouldRecalibrateOnResume {
                controller.rollFilter.lockNeutral(rollRadians: rollMonitor.currentRollRadians)
            }
        } else {
            isCrownFocused = true
        }
        shouldRecalibrateOnResume = false
        controller.resetFrameClock()
        touchActivityToken &+= 1
        showingKeepAwakeNudge = false
        WatchHaptics.play(.driftStart)
    }

    // MARK: - HUD & Overlays

    private func topHudBar(engine: RunEngine, isWallAlert: Bool) -> some View {
        let isBoost = engine.isApexBoostActive || engine.isNitroActive || engine.isBoostPadActive
        let rightTag: (text: String, color: Color) = {
            if isWallAlert {
                return ("x\(engine.combo)", palette.red)
            }
            if engine.isNitroActive || engine.isBoostPadActive {
                return ("⚡ BOOST", palette.cyan)
            }
            if engine.isNitroReady {
                return ("⚡ 100%", palette.cyan)
            }
            if engine.isApexBoostActive {
                return ("APEX+", palette.cyan)
            }
            if let surfCode = engine.activeSurface.watchShortCode {
                let surfColor: Color = switch engine.activeSurface {
                case .asphalt: palette.gold
                case .wet: Color(red: 0.34, green: 0.78, blue: 1.0)
                case .gravel: Color(red: 0.96, green: 0.76, blue: 0.44)
                case .ice: Color(red: 0.72, green: 0.95, blue: 1.0)
                }
                return (surfCode, surfColor)
            }
            return ("x\(engine.combo)", palette.gold)
        }()

        return HStack {
            if engine.runMode == .timeTrial {
                Text(HPFormat.lapTime(engine.elapsedTime))
                    .foregroundStyle(isBoost ? palette.cyan : palette.primaryText)
                Spacer()
                Text("\(Int((engine.lastQuery.progress * 100.0).rounded()))%")
                    .foregroundStyle(palette.gold)
                Spacer()
                Text(rightTag.text)
                    .foregroundStyle(rightTag.color)
            } else {
                Text(HPFormat.seconds(engine.remainingTime))
                    .foregroundStyle(palette.cyan)
                Spacer()
                Text(HPFormat.score(engine.score))
                    .foregroundStyle(palette.primaryText)
                Spacer()
                Text(rightTag.text)
                    .foregroundStyle(rightTag.color)
            }
        }
        .font(.system(size: 10, weight: .bold, design: .monospaced))
        .monospacedDigit()
        .padding(.horizontal, 12)
        .padding(.vertical, 4)
        .background(palette.barBackground.opacity(0.78))
        .overlay(alignment: .bottom) {
            Rectangle().fill(palette.hairline).frame(height: 1)
        }
    }

    private var watchNitroReadyPill: some View {
        Text("watch_nitro_double_tap_hint")
            .font(.system(size: 10, weight: .heavy, design: .rounded))
            .foregroundStyle(palette.cyan)
            .padding(.horizontal, 10)
            .padding(.vertical, 3.5)
            .background(palette.cyan.opacity(0.18), in: Capsule())
            .overlay(
                Capsule()
                    .stroke(palette.cyan.opacity(0.75), lineWidth: 1.1)
            )
            .shadow(color: palette.cyan.opacity(0.45), radius: 6)
    }

    private var keepAwakeNudgePill: some View {
        Text("roll_keep_awake_nudge")
            .font(.system(size: 10, weight: .semibold, design: .rounded))
            .foregroundStyle(palette.gold)
            .padding(.horizontal, 9)
            .padding(.vertical, 3)
            .background(palette.barBackground.opacity(0.88), in: Capsule())
            .overlay(
                Capsule()
                    .stroke(palette.gold.opacity(0.60), lineWidth: 1)
            )
    }

    private var compactPauseButton: some View {
        WatchGlassCompactButton(
            shape: .circle,
            strokeColor: palette.cardStroke,
            accessibilityKey: "nav_pause",
            action: pauseManually
        ) {
            Image(systemName: "pause.fill")
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(palette.primaryText)
        }
        .fixedSize()
        .padding(4)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding(.leading, 8)
        .padding(.top, 2)
        .ignoresSafeArea(.container, edges: .top)
    }

    private var pauseOverlay: some View {
        ZStack {
            Color.black.opacity(0.76)
                .ignoresSafeArea()

            if wakePolicy.isAwaitingResumeTap {
                VStack(spacing: 12) {
                    Text("run_paused_title")
                        .font(.system(size: 12.5, weight: .heavy, design: .rounded))
                        .foregroundStyle(palette.primaryText.opacity(0.92))

                    WatchGlassIconButton(
                        systemName: "play.fill",
                        iconSize: 20,
                        diameter: 54,
                        style: .prominent(tint: palette.gold, iconColor: palette.goldButtonInk),
                        accessibilityKey: "run_resume_cta",
                        action: resumeFromPause
                    )

                    HStack(spacing: 18) {
                        WatchGlassIconButton(
                            systemName: "arrow.counterclockwise",
                            iconSize: 15,
                            diameter: 44,
                            style: .glass(tint: nil, iconColor: palette.primaryText, strokeColor: palette.cardStroke),
                            accessibilityKey: "run_restart_cta"
                        ) {
                            WatchHaptics.play(.slideTexture)
                            rollMonitor.stop()
                            onRestart()
                        }

                        WatchGlassIconButton(
                            systemName: "xmark",
                            iconSize: 15,
                            diameter: 44,
                            style: .glass(tint: palette.red, iconColor: palette.red, strokeColor: palette.red.opacity(0.45)),
                            accessibilityKey: "run_exit_cta"
                        ) {
                            WatchHaptics.play(.slideTexture)
                            rollMonitor.stop()
                            onExit()
                        }
                    }
                }
                .padding(.horizontal, 14)
            }
        }
    }

    private func steeringBar(steering: Double, isWallAlert: Bool, isSweet: Bool, isNitroActive: Bool) -> some View {
        HStack(spacing: 6) {
            Text("L")
            GeometryReader { geo in
                let w = max(20, geo.size.width)
                let thumbX = w * CGFloat((steering + 1.0) * 0.5)
                let sweetWidth = w * 0.24
                let sweetOffset = steering >= 0 ? w * 0.62 : w * 0.14

                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(isNitroActive ? palette.cyan.opacity(0.28) : palette.trackTrackBg)
                        .frame(height: 5)

                    // Golden 20°-55° sweet-spot highlight zone
                    Capsule()
                        .fill(palette.gold.opacity(isSweet ? 0.70 : 0.40))
                        .frame(width: sweetWidth, height: 5)
                        .offset(x: sweetOffset)

                    Circle()
                        .fill(isWallAlert ? palette.red : (isNitroActive ? palette.cyan : palette.gold))
                        .shadow(color: isWallAlert ? palette.red : (isNitroActive ? palette.cyan : palette.gold), radius: 4)
                        .frame(width: 9, height: 9)
                        .offset(x: min(max(0, thumbX - 4.5), w - 9))
                }
                .frame(maxHeight: .infinity)
            }
            .frame(height: 12)
            Text("R")
        }
        .font(.system(size: 9, weight: .bold, design: .monospaced))
        .foregroundStyle(palette.sub)
        .padding(.horizontal, 14)
        .padding(.vertical, 4)
        .background(palette.barBackground.opacity(0.78))
        .overlay(alignment: .top) {
            Rectangle().fill(palette.hairline).frame(height: 1)
        }
    }

    // 60fps Canvas renderer moved to sibling file: RunStageRenderer.swift
}
