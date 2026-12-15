import HairpinKit
import SwiftUI

struct ReadyView: View {
    private struct ReadyTaskKey: Equatable {
        let mode: ControlMode
        let resetToken: Int
    }

    @Environment(\.hpTheme) private var palette

    let mode: ControlMode
    let crownSensitivityScale: Double
    let rollMaxDegrees: Double
    let rollMonitor: WristRollMonitor
    let onStepCrownSensitivity: (Int) -> Void
    let onStepRollSensitivity: (Int) -> Void
    let onLaunch: (Double) -> Void

    @State private var countdown: Int = 3
    @State private var rollFilter: RollSteeringFilter
    @State private var normalizedRollOffset: Double = 0
    @State private var isLocked: Bool = false
    @State private var hasLaunched: Bool = false
    @State private var resetToken: Int = 0

    init(
        mode: ControlMode,
        crownSensitivityScale: Double,
        rollMaxDegrees: Double,
        rollMonitor: WristRollMonitor,
        onStepCrownSensitivity: @escaping (Int) -> Void,
        onStepRollSensitivity: @escaping (Int) -> Void,
        onLaunch: @escaping (Double) -> Void
    ) {
        self.mode = mode
        self.crownSensitivityScale = crownSensitivityScale
        self.rollMaxDegrees = rollMaxDegrees
        self.rollMonitor = rollMonitor
        self.onStepCrownSensitivity = onStepCrownSensitivity
        self.onStepRollSensitivity = onStepRollSensitivity
        self.onLaunch = onLaunch
        self._rollFilter = State(initialValue: RollSteeringFilter(maxRollDegrees: rollMaxDegrees))
    }

    private var rollDegreesInt: Int {
        Int(rollMaxDegrees.rounded())
    }

    private var crownProgress: Double {
        HairpinPreferences(crownSensitivityScale: crownSensitivityScale).crownSensitivityProgress
    }

    private var rollProgress: Double {
        HairpinPreferences(rollMaxDegrees: rollMaxDegrees).rollSensitivityProgress
    }

    private var canDecreaseCrown: Bool {
        crownSensitivityScale > HairpinPreferences.crownSensitivityRange.lowerBound + 0.01
    }

    private var canIncreaseCrown: Bool {
        crownSensitivityScale < HairpinPreferences.crownSensitivityRange.upperBound - 0.01
    }

    private var canDecreaseRollSensitivity: Bool {
        rollMaxDegrees < (HairpinPreferences.rollMaxDegreesSteps.first ?? 33.0) - 0.1
    }

    private var canIncreaseRollSensitivity: Bool {
        rollMaxDegrees > (HairpinPreferences.rollMaxDegreesSteps.last ?? 18.0) + 0.1
    }

    var body: some View {
        VStack(spacing: 0) {
            // Fixed top bar below watchOS system clock safe area
            HStack {
                Text(mode == .crown ? "mode_crown" : "mode_roll")
                    .font(.system(size: 10, weight: .bold, design: .rounded))
                    .foregroundStyle(mode == .crown ? palette.cyan : palette.gold)
                Spacer()
                Text(mode == .crown ? "30.0s" : "±\(rollDegreesInt)°")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(palette.dim)
            }
            .padding(.horizontal, 12)
            .padding(.top, 4)
            .padding(.bottom, 5)
            .background(palette.barBackground)
            .overlay(alignment: .bottom) {
                Rectangle().fill(palette.hairline).frame(height: 1)
            }

            if mode == .crown {
                crownReadyBody
            } else {
                rollReadyBody
            }

            sensitivityControlBar
                .padding(.horizontal, 10)
                .padding(.bottom, 8)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(palette.background)
        .onChange(of: rollMaxDegrees) { _, newDegrees in
            rollFilter.maxRollDegrees = newDegrees
        }
        .task(id: ReadyTaskKey(mode: mode, resetToken: resetToken)) {
            if mode == .crown {
                await runCrownCountdown()
            } else {
                await runRollCalibration(delayBeforeLock: resetToken > 0 ? 0.45 : 0)
            }
        }
    }

    private var crownReadyBody: some View {
        VStack(spacing: 4) {
            Spacer(minLength: 2)

            Text("\(countdown)")
                .font(.system(size: 36, weight: .heavy, design: .monospaced))
                .monospacedDigit()
                .foregroundStyle(palette.gold)

            Text("crown_hint")
                .font(.system(size: 9.5, weight: .semibold, design: .rounded))
                .foregroundStyle(palette.cyanLight)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(palette.cyan.opacity(0.12), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .stroke(palette.cyan.opacity(0.35), lineWidth: 1)
                )

            Text("crown_sub")
                .font(.system(size: 9, weight: .regular, design: .rounded))
                .foregroundStyle(palette.sub)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.85)

            Spacer(minLength: 2)
        }
        .padding(.horizontal, 10)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(Rectangle())
        .onTapGesture {
            launchNow(neutralRoll: 0)
        }
    }

    private var rollReadyBody: some View {
        VStack(spacing: 3) {
            Spacer(minLength: 2)

            Text("(0, 0)")
                .font(.system(size: 26, weight: .heavy, design: .monospaced))
                .monospacedDigit()
                .foregroundStyle(palette.green)

            Text("roll_sub_cal")
                .font(.system(size: 9, weight: .regular, design: .rounded))
                .foregroundStyle(palette.sub)
                .multilineTextAlignment(.center)
                .lineLimit(1)
                .minimumScaleFactor(0.8)

            // Live calibration gauge
            ZStack {
                Capsule()
                    .fill(palette.statBackground)
                    .overlay(Capsule().stroke(palette.cardStroke, lineWidth: 1))

                Capsule()
                    .fill(palette.green.opacity(0.30))
                    .overlay(Capsule().stroke(palette.green, lineWidth: 1))
                    .frame(width: 40, height: 5)

                Circle()
                    .fill(palette.green)
                    .shadow(color: palette.green, radius: 4)
                    .frame(width: 7, height: 7)
                    .offset(x: CGFloat(normalizedRollOffset) * 48)
            }
            .frame(width: 120, height: 14)
            .padding(.top, 1)

            HStack {
                Text("-\(rollDegreesInt)°")
                    .foregroundStyle(palette.dim)
                Spacer()
                if isLocked {
                    Text("roll_locked")
                        .foregroundStyle(palette.green)
                } else {
                    Text("\(Int(rollFilter.calibrationProgress * 100))%")
                        .foregroundStyle(palette.green)
                }
                Spacer()
                Text("+\(rollDegreesInt)°")
                    .foregroundStyle(palette.dim)
            }
            .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
            .monospacedDigit()
            .frame(width: 120)

            Spacer(minLength: 2)
        }
        .padding(.horizontal, 10)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(Rectangle())
        .onTapGesture {
            launchNow(neutralRoll: rollMonitor.currentRollRadians)
        }
    }

    private var sensitivityControlBar: some View {
        let isCrown = (mode == .crown)
        let accent = isCrown ? palette.cyan : palette.gold
        let valueLabel = isCrown
            ? String(format: "%.1fx", crownSensitivityScale)
            : "±\(rollDegreesInt)°"
        let fillRatio = isCrown ? crownProgress : rollProgress
        let canDec = isCrown ? canDecreaseCrown : canDecreaseRollSensitivity
        let canInc = isCrown ? canIncreaseCrown : canIncreaseRollSensitivity

        return VStack(spacing: 4) {
            HStack {
                Text(isCrown ? "sensitivity_crown_label" : "sensitivity_roll_label")
                    .font(.system(size: 9, weight: .semibold, design: .rounded))
                    .foregroundStyle(palette.sub)
                    .lineLimit(1)
                Spacer(minLength: 4)
                Text(valueLabel)
                    .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(accent)
            }

            HStack(spacing: 6) {
                stepButton(symbol: "−", enabled: canDec) {
                    adjustSensitivity(by: -1)
                }

                GeometryReader { geo in
                    let w = max(8, geo.size.width)
                    let minFill = w * 0.14
                    let fillW = minFill + (w - minFill) * CGFloat(fillRatio)

                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(palette.trackTrackBg)
                            .frame(height: 5)
                        Capsule()
                            .fill(accent)
                            .frame(width: min(w, fillW), height: 5)
                    }
                    .frame(maxHeight: .infinity)
                }
                .frame(height: 18)

                stepButton(symbol: "+", enabled: canInc) {
                    adjustSensitivity(by: 1)
                }
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .background(palette.statBackground, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .stroke(palette.cardStroke, lineWidth: 1)
        )
    }

    private func stepButton(
        symbol: String,
        enabled: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Text(symbol)
                .font(.system(size: 12, weight: .bold, design: .monospaced))
                .foregroundStyle(enabled ? palette.primaryText : palette.dim.opacity(0.45))
                .frame(width: 24, height: 20)
                .background(palette.ghostBackground, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .stroke(palette.cardStroke, lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
    }

    private func adjustSensitivity(by delta: Int) {
        WatchHaptics.play(.slideTexture)
        if mode == .crown {
            onStepCrownSensitivity(delta)
            countdown = 3
        } else {
            onStepRollSensitivity(delta)
            rollFilter.resetCalibration()
            isLocked = false
        }
        resetToken &+= 1
    }

    private func runCrownCountdown() async {
        countdown = 3
        for beat in [3, 2, 1] {
            guard !Task.isCancelled, !hasLaunched else { return }
            countdown = beat
            WatchHaptics.play(.slideTexture)
            try? await Task.sleep(for: .milliseconds(700))
        }
        guard !Task.isCancelled, !hasLaunched else { return }
        launchNow(neutralRoll: 0)
    }

    private func runRollCalibration(delayBeforeLock: Double) async {
        rollMonitor.start()
        rollFilter.maxRollDegrees = rollMaxDegrees
        rollFilter.resetCalibration()
        isLocked = false

        if delayBeforeLock > 0 {
            try? await Task.sleep(for: .milliseconds(Int(delayBeforeLock * 1000)))
            guard !Task.isCancelled, !hasLaunched else { return }
        }

        let stepNs: UInt64 = 33_333_333 // ~30Hz UI calibration sampling
        var elapsed = 0.0
        while !Task.isCancelled && !hasLaunched {
            let sample = rollMonitor.isAvailable ? rollMonitor.currentRollRadians : 0
            normalizedRollOffset = rollFilter.updateCalibration(rollRadians: sample, dt: 1.0 / 30.0)
            elapsed += 1.0 / 30.0

            if rollFilter.isCalibrated || (!rollMonitor.isAvailable && elapsed >= 1.1) {
                isLocked = true
                WatchHaptics.play(.apexKiss)
                try? await Task.sleep(for: .milliseconds(250))
                guard !Task.isCancelled, !hasLaunched else { return }
                launchNow(neutralRoll: rollFilter.neutralRoll)
                return
            }
            try? await Task.sleep(nanoseconds: stepNs)
        }
    }

    private func launchNow(neutralRoll: Double) {
        guard !hasLaunched else { return }
        hasLaunched = true
        WatchHaptics.play(.driftStart)
        onLaunch(neutralRoll)
    }
}
