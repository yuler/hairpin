import HairpinKit
import SwiftUI

/// Two-step interactive Apple Watch onboarding & control calibration sandbox:
/// Step 1: Choose primary control mode (Crown Precision or One-Handed Roll).
/// Step 2: Hands-on practice & calibration (turn Crown or lock (0,0) + roll ±25° + feel drift haptic).
struct OnboardingView: View {
    private enum Step {
        case chooseMode
        case practice
    }

    @Environment(\.hpTheme) private var palette

    let initialMode: ControlMode
    let rollMonitor: WristRollMonitor
    let onSelectMode: (ControlMode) -> Void
    let onComplete: () -> Void

    @State private var step: Step = .chooseMode
    @State private var selectedMode: ControlMode
    @State private var crownValue: Double = 0
    @State private var practiceState = OnboardingPracticeState()
    @FocusState private var isCrownFocused: Bool

    init(
        initialMode: ControlMode,
        rollMonitor: WristRollMonitor,
        onSelectMode: @escaping (ControlMode) -> Void,
        onComplete: @escaping () -> Void
    ) {
        self.initialMode = initialMode
        self.rollMonitor = rollMonitor
        self.onSelectMode = onSelectMode
        self.onComplete = onComplete
        self._selectedMode = State(initialValue: initialMode)
    }

    var body: some View {
        VStack(spacing: 0) {
            // Compact top bar with step indicator & Skip
            HStack {
                Text(step == .chooseMode ? "1/2" : "2/2")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(palette.cyan)

                Spacer()

                Button(action: finishGuide) {
                    Text("onboarding_skip")
                        .font(.system(size: 10, weight: .semibold, design: .rounded))
                        .foregroundStyle(palette.dim)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 12)
            .padding(.top, 4)
            .padding(.bottom, 5)
            .background(palette.barBackground)
            .overlay(alignment: .bottom) {
                Rectangle().fill(palette.hairline).frame(height: 1)
            }

            if step == .chooseMode {
                chooseModeStep
            } else {
                practiceStep
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(palette.background)
        .onDisappear {
            rollMonitor.stop()
        }
    }

    // MARK: - Step 1: Choose Control Mode

    private var chooseModeStep: some View {
        VStack(spacing: 7) {
            Text("onboarding_choose_title")
                .font(.system(size: 12, weight: .heavy, design: .rounded))
                .foregroundStyle(palette.primaryText)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, 4)

            modeChoiceCard(
                mode: .crown,
                title: "mode_crown",
                subtitle: "onboarding_crown_desc",
                accent: palette.cyan
            )

            modeChoiceCard(
                mode: .roll,
                title: "mode_roll",
                subtitle: "onboarding_roll_desc",
                accent: palette.gold
            )

            Spacer(minLength: 2)

            Button {
                WatchHaptics.play(.driftStart)
                onSelectMode(selectedMode)
                practiceState.reset(for: selectedMode)
                step = .practice
            } label: {
                Text("onboarding_next")
                    .font(.system(size: 11, weight: .heavy, design: .rounded))
                    .foregroundStyle(palette.cyanButtonInk)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background(palette.cyan, in: Capsule())
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 12)
        .padding(.bottom, 10)
    }

    private func modeChoiceCard(
        mode: ControlMode,
        title: LocalizedStringKey,
        subtitle: LocalizedStringKey,
        accent: Color
    ) -> some View {
        let isSelected = (selectedMode == mode)
        return Button {
            WatchHaptics.play(.slideTexture)
            selectedMode = mode
            onSelectMode(mode)
        } label: {
            VStack(alignment: .leading, spacing: 2) {
                HStack {
                    Text(title)
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundStyle(isSelected ? accent : palette.primaryText)
                    Spacer()
                    if isSelected {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 11))
                            .foregroundStyle(accent)
                    }
                }
                Text(subtitle)
                    .font(.system(size: 9, weight: .regular, design: .rounded))
                    .foregroundStyle(palette.sub)
                    .lineLimit(2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 9)
            .padding(.vertical, 7)
            .background(
                isSelected ? accent.opacity(0.15) : palette.statBackground,
                in: RoundedRectangle(cornerRadius: 10, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .stroke(isSelected ? accent.opacity(0.65) : palette.cardStroke, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Step 2: Interactive Practice & Calibration

    private var practiceStep: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: false)) { timeline in
            let _ = practiceState.advance(
                to: timeline.date,
                mode: selectedMode,
                crownValue: crownValue,
                rollRadians: rollMonitor.isAvailable ? rollMonitor.currentRollRadians : 0,
                rollAvailable: rollMonitor.isAvailable
            )

            VStack(spacing: 6) {
                // Mode header + quick switch to try the other control mode
                HStack(spacing: 4) {
                    Text(selectedMode == .crown ? "mode_crown" : "mode_roll")
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundStyle(selectedMode == .crown ? palette.cyan : palette.gold)

                    Spacer()

                    Button {
                        let next = selectedMode.toggled
                        selectedMode = next
                        onSelectMode(next)
                        crownValue = 0
                        practiceState.reset(for: next)
                        if next == .roll {
                            isCrownFocused = false
                            rollMonitor.start()
                        } else {
                            rollMonitor.stop()
                            isCrownFocused = true
                        }
                    } label: {
                        Text(selectedMode == .crown ? "switch_to_roll" : "switch_to_crown")
                            .font(.system(size: 9, weight: .semibold, design: .rounded))
                            .foregroundStyle(palette.dim)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.top, 4)

                Spacer(minLength: 2)

                if selectedMode == .roll && !practiceState.isRollCalibrated {
                    // Sub-phase A: Hold comfortable pose to lock (0, 0)
                    Text("(0, 0)")
                        .font(.system(size: 28, weight: .heavy, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(palette.green)

                    Text("roll_sub_cal")
                        .font(.system(size: 9, weight: .regular, design: .rounded))
                        .foregroundStyle(palette.sub)
                        .multilineTextAlignment(.center)

                    ProgressView(value: practiceState.calibrationProgress)
                        .tint(palette.green)
                        .padding(.horizontal, 10)
                } else {
                    // Live interactive steering & flick feedback gauge
                    liveSteeringGauge(
                        steering: practiceState.steering,
                        flickFlash: practiceState.flickFlashTimer > 0
                    )

                    HStack(spacing: 6) {
                        checkBadge(label: "L", active: practiceState.testedLeft)
                        checkBadge(label: "R", active: practiceState.testedRight)
                        checkBadge(label: "onboarding_flick_tag", active: practiceState.testedFlick)
                    }

                    Text(selectedMode == .crown ? "onboarding_crown_try" : "onboarding_roll_try")
                        .font(.system(size: 9, weight: .regular, design: .rounded))
                        .foregroundStyle(palette.sub)
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                }

                Spacer(minLength: 2)

                HStack(spacing: 6) {
                    if selectedMode == .roll && practiceState.isRollCalibrated {
                        Button {
                            WatchHaptics.play(.slideTexture)
                            practiceState.reset(for: .roll)
                        } label: {
                            Image(systemName: "arrow.counterclockwise")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(palette.primaryText)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 8)
                                .background(palette.ghostBackground, in: Capsule())
                                .overlay(Capsule().stroke(palette.cardStroke, lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                    }

                    Button(action: finishGuide) {
                        Text("onboarding_done")
                            .font(.system(size: 11, weight: .heavy, design: .rounded))
                            .foregroundStyle(palette.goldButtonInk)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(palette.gold, in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 12)
            .padding(.bottom, 10)
        }
        .focusable(selectedMode == .crown)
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
            crownValue = 0
            practiceState.reset(for: selectedMode)
            if selectedMode == .roll {
                rollMonitor.start()
            } else {
                isCrownFocused = true
            }
        }
    }

    private func liveSteeringGauge(steering: Double, flickFlash: Bool) -> some View {
        VStack(spacing: 4) {
            GeometryReader { geo in
                let w = max(20, geo.size.width)
                let thumbX = w * CGFloat((steering + 1.0) * 0.5)
                let sweetWidth = w * 0.24
                let sweetOffset = steering >= 0 ? w * 0.62 : w * 0.14

                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(palette.trackTrackBg)
                        .frame(height: 8)

                    Capsule()
                        .fill(palette.gold.opacity(0.45))
                        .frame(width: sweetWidth, height: 8)
                        .offset(x: sweetOffset)

                    Circle()
                        .fill(flickFlash ? palette.cyan : palette.gold)
                        .shadow(color: flickFlash ? palette.cyan : palette.gold, radius: 4)
                        .frame(width: 12, height: 12)
                        .offset(x: min(max(0, thumbX - 6), w - 12))
                }
                .frame(maxHeight: .infinity)
            }
            .frame(height: 16)

            HStack {
                Text(selectedMode == .roll ? "-25°" : "L")
                Spacer()
                Text(selectedMode == .roll ? "0°" : "C")
                Spacer()
                Text(selectedMode == .roll ? "+25°" : "R")
            }
            .font(.system(size: 8, weight: .semibold, design: .monospaced))
            .foregroundStyle(palette.dim)
        }
    }

    private func checkBadge(label: LocalizedStringKey, active: Bool) -> some View {
        HStack(spacing: 3) {
            Circle()
                .fill(active ? palette.green : palette.trackTrackBg)
                .frame(width: 6, height: 6)
            Text(label)
                .font(.system(size: 9, weight: .bold, design: .rounded))
                .foregroundStyle(active ? palette.green : palette.dim)
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 3)
        .background(palette.statBackground, in: Capsule())
    }

    private func finishGuide() {
        rollMonitor.stop()
        WatchHaptics.play(.apexKiss)
        onComplete()
    }
}

/// Holds mutable 30fps sandbox filter state outside SwiftUI's `@Observable` graph.
@MainActor
private final class OnboardingPracticeState {
    var crownFilter = CrownSteeringFilter()
    var rollFilter = RollSteeringFilter()
    var lastDate: Date?
    var lastCrownValue: Double = 0
    var calibrationElapsed: Double = 0
    var isRollCalibrated: Bool = false
    var calibrationProgress: Double = 0
    var steering: Double = 0
    var testedLeft: Bool = false
    var testedRight: Bool = false
    var testedFlick: Bool = false
    var flickFlashTimer: Double = 0
    var hapticCooldown: Double = 0

    func reset(for mode: ControlMode) {
        crownFilter = CrownSteeringFilter()
        rollFilter = RollSteeringFilter()
        rollFilter.resetCalibration()
        lastDate = nil
        lastCrownValue = 0
        calibrationElapsed = 0
        isRollCalibrated = (mode == .crown)
        calibrationProgress = 0
        steering = 0
        testedLeft = false
        testedRight = false
        testedFlick = false
        flickFlashTimer = 0
        hapticCooldown = 0
    }

    func advance(
        to now: Date,
        mode: ControlMode,
        crownValue: Double,
        rollRadians: Double,
        rollAvailable: Bool
    ) {
        let dt: Double
        if let prev = lastDate {
            dt = Math2D.clamp(now.timeIntervalSince(prev), min: 1.0 / 120.0, max: 1.0 / 20.0)
        } else {
            dt = 1.0 / 30.0
        }
        lastDate = now
        flickFlashTimer = max(0, flickFlashTimer - dt)
        hapticCooldown = max(0, hapticCooldown - dt)

        switch mode {
        case .crown:
            let delta = crownValue - lastCrownValue
            lastCrownValue = crownValue
            let frame = crownFilter.update(crownDelta: delta, dt: dt, handbrake: false)
            applyFeedback(frame: frame)

        case .roll:
            if !isRollCalibrated {
                _ = rollFilter.updateCalibration(rollRadians: rollRadians, dt: dt)
                calibrationElapsed += dt
                calibrationProgress = rollAvailable ? rollFilter.calibrationProgress : min(1.0, calibrationElapsed / 1.0)
                if rollFilter.isCalibrated || (!rollAvailable && calibrationElapsed >= 1.0) {
                    isRollCalibrated = true
                    WatchHaptics.play(.apexKiss)
                }
                return
            }
            let frame = rollFilter.update(rollRadians: rollRadians, dt: dt)
            applyFeedback(frame: frame)
        }
    }

    private func applyFeedback(frame: SteeringFrame) {
        steering = frame.steering
        if frame.steering <= -0.35 && !testedLeft {
            testedLeft = true
            playThrottled(.slideTexture)
        }
        if frame.steering >= 0.35 && !testedRight {
            testedRight = true
            playThrottled(.slideTexture)
        }
        if abs(frame.flickImpulse) > 0.15 {
            testedFlick = true
            flickFlashTimer = 0.45
            playThrottled(.driftStart)
        }
    }

    private func playThrottled(_ cue: HapticCue) {
        guard hapticCooldown <= 0 else { return }
        hapticCooldown = 0.14
        WatchHaptics.play(cue)
    }
}
