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
    var didReportFinish: Bool = false

    init(
        track: DailyTouge,
        mode: ControlMode,
        neutralRoll: Double,
        crownSensitivityScale: Double = HairpinPreferences.defaultCrownSensitivityScale,
        rollMaxDegrees: Double = HairpinPreferences.defaultRollMaxDegrees
    ) {
        self.engine = RunEngine(track: track, mode: mode)
        self.crownFilter = CrownSteeringFilter(sensitivityScale: crownSensitivityScale)
        self.rollFilter = RollSteeringFilter(maxRollDegrees: rollMaxDegrees)
        if mode == .roll {
            self.rollFilter.lockNeutral(rollRadians: neutralRoll)
        }
    }

    func resetFrameClock() {
        lastFrameDate = nil
        handbrakeActive = false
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

        let input: SteeringFrame
        switch engine.mode {
        case .crown:
            let delta = crownValue - lastCrownValue
            lastCrownValue = crownValue
            input = crownFilter.update(crownDelta: delta, dt: dt, handbrake: handbrakeActive)
        case .roll:
            input = rollFilter.update(rollRadians: rollRadians, dt: dt, handbrake: handbrakeActive)
        }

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
    @FocusState private var isCrownFocused: Bool

    init(
        track: DailyTouge,
        mode: ControlMode,
        neutralRoll: Double,
        crownSensitivityScale: Double = HairpinPreferences.defaultCrownSensitivityScale,
        rollMaxDegrees: Double = HairpinPreferences.defaultRollMaxDegrees,
        rollMonitor: WristRollMonitor,
        onRestart: @escaping () -> Void,
        onExit: @escaping () -> Void,
        onFinish: @escaping @MainActor (RunSummary) -> Void
    ) {
        self.track = track
        self.mode = mode
        self.neutralRoll = neutralRoll
        self.rollMonitor = rollMonitor
        self.onRestart = onRestart
        self.onExit = onExit
        self.onFinish = onFinish
        self._controller = State(
            initialValue: RunSimulationController(
                track: track,
                mode: mode,
                neutralRoll: neutralRoll,
                crownSensitivityScale: crownSensitivityScale,
                rollMaxDegrees: rollMaxDegrees
            )
        )
    }

    private var shouldMonitorKeepAwake: Bool {
        mode == .roll && !wakePolicy.isSimulationPaused && !controller.engine.isFinished
    }

    var body: some View {
        NavigationStack {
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
                                    controller.handbrakeActive = false
                                }
                        )

                        // Safe-area-respecting floating HUD & steering gauge
                        VStack(spacing: 0) {
                            topHudBar(engine: eng, isWallAlert: isWallAlert)

                            Spacer()

                            if mode == .roll && showingKeepAwakeNudge && !wakePolicy.isSimulationPaused {
                                keepAwakeNudgePill
                                    .padding(.bottom, 5)
                                    .transition(.opacity)
                            }

                            steeringBar(
                                steering: eng.lastSteering,
                                isWallAlert: isWallAlert,
                                isSweet: eng.isInSweetSpot
                            )
                        }
                        .allowsHitTesting(false)
                    }
                }

                if wakePolicy.isSimulationPaused {
                    pauseOverlay
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .toolbar {
                if !wakePolicy.isSimulationPaused {
                    ToolbarItem(placement: .topBarLeading) {
                        Button(action: pauseManually) {
                            Image(systemName: "pause.fill")
                                .font(.system(size: 11, weight: .bold))
                        }
                        .accessibilityLabel(Text("nav_pause"))
                    }
                }
            }
        }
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
        if !controller.handbrakeActive {
            controller.handbrakeActive = true
            WatchHaptics.play(.slideTexture)
            recordTouchActivity()
        }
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
        HStack {
            Text(HPFormat.seconds(engine.remainingTime))
                .foregroundStyle(palette.cyan)
            Spacer()
            Text(HPFormat.score(engine.score))
                .foregroundStyle(palette.primaryText)
            Spacer()
            Text("x\(engine.combo)")
                .foregroundStyle(isWallAlert ? palette.red : palette.gold)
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

    private var pauseOverlay: some View {
        ZStack {
            Color.black.opacity(0.74)
                .ignoresSafeArea()

            if wakePolicy.isAwaitingResumeTap {
                VStack(spacing: 10) {
                    Text("run_paused_title")
                        .font(.system(size: 13, weight: .heavy, design: .rounded))
                        .foregroundStyle(.white)

                    VStack(spacing: 7) {
                        Button(action: resumeFromPause) {
                            Text("run_resume_cta")
                                .font(.system(size: 11.5, weight: .heavy, design: .rounded))
                                .foregroundStyle(palette.goldButtonInk)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 8)
                                .background(palette.gold, in: Capsule())
                        }
                        .buttonStyle(.plain)

                        HStack(spacing: 6) {
                            Button {
                                WatchHaptics.play(.slideTexture)
                                rollMonitor.stop()
                                onRestart()
                            } label: {
                                HStack(spacing: 3) {
                                    Text("↻")
                                    Text("run_restart_cta")
                                }
                                .font(.system(size: 10.5, weight: .bold, design: .rounded))
                                .foregroundStyle(palette.primaryText)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 7)
                                .background(palette.ghostBackground, in: Capsule())
                                .overlay(Capsule().stroke(palette.cardStroke, lineWidth: 1))
                            }
                            .buttonStyle(.plain)

                            Button {
                                WatchHaptics.play(.slideTexture)
                                rollMonitor.stop()
                                onExit()
                            } label: {
                                Text("run_exit_cta")
                                    .font(.system(size: 10.5, weight: .bold, design: .rounded))
                                    .foregroundStyle(palette.red)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 7)
                                    .background(palette.red.opacity(0.14), in: Capsule())
                                    .overlay(Capsule().stroke(palette.red.opacity(0.35), lineWidth: 1))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(.horizontal, 14)
            }
        }
    }

    private func steeringBar(steering: Double, isWallAlert: Bool, isSweet: Bool) -> some View {
        HStack(spacing: 6) {
            Text("L")
            GeometryReader { geo in
                let w = max(20, geo.size.width)
                let thumbX = w * CGFloat((steering + 1.0) * 0.5)
                let sweetWidth = w * 0.24
                let sweetOffset = steering >= 0 ? w * 0.62 : w * 0.14

                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(palette.trackTrackBg)
                        .frame(height: 5)

                    // Golden 20°-55° sweet-spot highlight zone
                    Capsule()
                        .fill(palette.gold.opacity(isSweet ? 0.70 : 0.40))
                        .frame(width: sweetWidth, height: 5)
                        .offset(x: sweetOffset)

                    Circle()
                        .fill(isWallAlert ? palette.red : palette.gold)
                        .shadow(color: isWallAlert ? palette.red : palette.gold, radius: 4)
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
