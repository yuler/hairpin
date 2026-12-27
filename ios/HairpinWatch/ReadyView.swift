import HairpinKit
import SwiftUI

struct ReadyView: View {
    @Environment(\.hpTheme) private var palette

    let mode: ControlMode
    let rollMaxDegrees: Double
    let rollMonitor: WristRollMonitor
    let slot: TrackSlot
    let scoreAttackDurationMinutes: Int
    let onBack: () -> Void
    let onLaunch: (Double) -> Void

    @State private var countdown: Int = 3
    @State private var rollFilter: RollSteeringFilter
    @State private var normalizedRollOffset: Double = 0
    @State private var isLocked: Bool = false
    @State private var hasLaunched: Bool = false

    init(
        mode: ControlMode,
        rollMaxDegrees: Double,
        rollMonitor: WristRollMonitor,
        slot: TrackSlot,
        scoreAttackDurationMinutes: Int = HairpinPreferences.defaultScoreAttackDurationMinutes,
        onBack: @escaping () -> Void,
        onLaunch: @escaping (Double) -> Void
    ) {
        self.mode = mode
        self.rollMaxDegrees = rollMaxDegrees
        self.rollMonitor = rollMonitor
        self.slot = slot
        self.scoreAttackDurationMinutes = scoreAttackDurationMinutes
        self.onBack = onBack
        self.onLaunch = onLaunch
        self._rollFilter = State(initialValue: RollSteeringFilter(maxRollDegrees: rollMaxDegrees))
    }

    private var rollDegreesInt: Int {
        Int(rollMaxDegrees.rounded())
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Compact mode / duration bar below native watchOS top bar
                HStack {
                    Text(slot.isCampaign ? slot.shortTag : (mode == .crown ? "mode_crown" : "mode_roll"))
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                        .foregroundStyle(mode == .crown ? palette.cyan : palette.gold)
                    Spacer()
                    Text(slot.isCampaign ? "TIME TRIAL" : (mode == .crown ? "\(scoreAttackDurationMinutes):00" : "±\(rollDegreesInt)°"))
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

                countdownReadyBody
            }
            .padding(.top, 12)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(palette.background)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        WatchHaptics.play(.slideTexture)
                        rollMonitor.stop()
                        onBack()
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 13, weight: .bold))
                    }
                    .accessibilityLabel(Text("nav_back"))
                }
            }
            .task(id: mode) {
                if mode == .roll {
                    rollMonitor.start()
                }
                await runInstantCountdown()
            }
        }
    }

    private var countdownReadyBody: some View {
        VStack(spacing: 7) {
            Spacer(minLength: 4)

            Text("\(countdown)")
                .font(.system(size: 46, weight: .heavy, design: .monospaced))
                .monospacedDigit()
                .foregroundStyle(palette.gold)

            if let hintKey = slot.campaignLevel?.hintKey {
                Text(LocalizedStringKey(hintKey))
                    .font(.system(size: 10.5, weight: .bold, design: .rounded))
                    .foregroundStyle(palette.cyanLight)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
                    .background(palette.cyan.opacity(0.14), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .stroke(palette.cyan.opacity(0.40), lineWidth: 1)
                    )
            } else {
                Text(mode == .crown ? "crown_hint" : "roll_instant_hint")
                    .font(.system(size: 10, weight: .semibold, design: .rounded))
                    .foregroundStyle(mode == .crown ? palette.cyanLight : palette.gold)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background((mode == .crown ? palette.cyan : palette.gold).opacity(0.12), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .stroke((mode == .crown ? palette.cyan : palette.gold).opacity(0.35), lineWidth: 1)
                    )

                Text(mode == .crown ? "crown_sub" : "roll_instant_sub")
                    .font(.system(size: 9.5, weight: .regular, design: .rounded))
                    .foregroundStyle(palette.sub)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.85)
            }

            Spacer(minLength: 6)
        }
        .padding(.horizontal, 12)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(Rectangle())
        .onTapGesture {
            launchNow(neutralRoll: mode == .roll ? rollMonitor.currentRollRadians : 0)
        }
    }

    @MainActor
    private func runInstantCountdown() async {
        hasLaunched = false
        for tick in [3, 2, 1] {
            guard !Task.isCancelled, !hasLaunched else { return }
            countdown = tick
            WatchHaptics.play(.slideTexture)
            try? await Task.sleep(for: .milliseconds(650))
        }
        guard !Task.isCancelled, !hasLaunched else { return }
        launchNow(neutralRoll: mode == .roll ? rollMonitor.currentRollRadians : 0)
    }

    private var rollReadyBody: some View {
        VStack(spacing: 6) {
            Spacer(minLength: 4)

            Text("(0, 0)")
                .font(.system(size: 32, weight: .heavy, design: .monospaced))
                .monospacedDigit()
                .foregroundStyle(palette.green)

            Text("roll_sub_cal")
                .font(.system(size: 9.5, weight: .regular, design: .rounded))
                .foregroundStyle(palette.sub)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.8)

            // Live calibration gauge
            ZStack {
                Capsule()
                    .fill(palette.statBackground)
                    .overlay(Capsule().stroke(palette.cardStroke, lineWidth: 1))

                Capsule()
                    .fill(palette.green.opacity(0.30))
                    .overlay(Capsule().stroke(palette.green, lineWidth: 1))
                    .frame(width: 44, height: 6)

                Circle()
                    .fill(palette.green)
                    .shadow(color: palette.green, radius: 4)
                    .frame(width: 8, height: 8)
                    .offset(x: CGFloat(normalizedRollOffset) * 50)
            }
            .frame(width: 126, height: 16)
            .padding(.top, 2)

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
            .font(.system(size: 9, weight: .semibold, design: .monospaced))
            .monospacedDigit()
            .frame(width: 126)

            Spacer(minLength: 6)
        }
        .padding(.horizontal, 12)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(Rectangle())
        .onTapGesture {
            launchNow(neutralRoll: rollMonitor.currentRollRadians)
        }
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

    private func runRollCalibration() async {
        rollMonitor.start()
        rollFilter.maxRollDegrees = rollMaxDegrees
        rollFilter.resetCalibration()
        isLocked = false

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
