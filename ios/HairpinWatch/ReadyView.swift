import HairpinKit
import SwiftUI

struct ReadyView: View {
    let mode: ControlMode
    let rollMonitor: WristRollMonitor
    let onLaunch: (Double) -> Void

    @State private var countdown: Int = 3
    @State private var rollFilter = RollSteeringFilter()
    @State private var normalizedRollOffset: Double = 0
    @State private var isLocked: Bool = false
    @State private var hasLaunched: Bool = false

    var body: some View {
        VStack(spacing: 0) {
            // Fixed top bar matching Minimal Arcade Bar HUD
            HStack {
                Text(mode == .crown ? "mode_crown" : "mode_roll")
                    .font(.system(size: 10, weight: .bold, design: .rounded))
                    .foregroundStyle(mode == .crown ? HPColor.cyan : HPColor.gold)
                Spacer()
                Text(mode == .crown ? "30.0s" : "±25°")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(HPColor.dim)
            }
            .padding(.horizontal, 18)
            .padding(.top, 6)
            .padding(.bottom, 5)
            .background(HPColor.barBackground)
            .overlay(alignment: .bottom) {
                Rectangle().fill(HPColor.hairline).frame(height: 1)
            }

            if mode == .crown {
                crownReadyBody
            } else {
                rollReadyBody
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(HPColor.background)
        .contentShape(Rectangle())
        .onTapGesture {
            launchNow(neutralRoll: rollMonitor.currentRollRadians)
        }
        .task(id: mode) {
            if mode == .crown {
                await runCrownCountdown()
            } else {
                await runRollCalibration()
            }
        }
    }

    private var crownReadyBody: some View {
        VStack(spacing: 6) {
            Spacer(minLength: 4)

            Text("\(countdown)")
                .font(.system(size: 44, weight: .heavy, design: .monospaced))
                .monospacedDigit()
                .foregroundStyle(HPColor.gold)

            Text("crown_hint")
                .font(.system(size: 10, weight: .semibold, design: .rounded))
                .foregroundStyle(HPColor.cyanLight)
                .padding(.horizontal, 9)
                .padding(.vertical, 4)
                .background(HPColor.cyan.opacity(0.12), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .stroke(HPColor.cyan.opacity(0.35), lineWidth: 1)
                )

            Text("crown_sub")
                .font(.system(size: 10, weight: .regular, design: .rounded))
                .foregroundStyle(HPColor.sub)
                .multilineTextAlignment(.center)
                .lineSpacing(2)
                .padding(.top, 2)

            Spacer(minLength: 4)
        }
        .padding(.horizontal, 10)
    }

    private var rollReadyBody: some View {
        VStack(spacing: 5) {
            Spacer(minLength: 4)

            Text("(0, 0)")
                .font(.system(size: 32, weight: .heavy, design: .monospaced))
                .monospacedDigit()
                .foregroundStyle(HPColor.green)

            Text("roll_sub_cal")
                .font(.system(size: 10, weight: .regular, design: .rounded))
                .foregroundStyle(HPColor.sub)
                .multilineTextAlignment(.center)

            // Live calibration gauge
            ZStack {
                Capsule()
                    .fill(Color(red: 24 / 255, green: 24 / 255, blue: 27 / 255))
                    .overlay(Capsule().stroke(.white.opacity(0.12), lineWidth: 1))

                Capsule()
                    .fill(HPColor.green.opacity(0.30))
                    .overlay(Capsule().stroke(HPColor.green, lineWidth: 1))
                    .frame(width: 44, height: 6)

                Circle()
                    .fill(HPColor.green)
                    .shadow(color: HPColor.green, radius: 4)
                    .frame(width: 8, height: 8)
                    .offset(x: CGFloat(normalizedRollOffset) * 52)
            }
            .frame(width: 126, height: 18)
            .padding(.top, 2)

            HStack {
                Text("-25°")
                    .foregroundStyle(HPColor.dim)
                Spacer()
                if isLocked {
                    Text("roll_locked")
                        .foregroundStyle(HPColor.green)
                } else {
                    Text("\(Int(rollFilter.calibrationProgress * 100))%")
                        .foregroundStyle(HPColor.green)
                }
                Spacer()
                Text("+25°")
                    .foregroundStyle(HPColor.dim)
            }
            .font(.system(size: 9, weight: .semibold, design: .monospaced))
            .monospacedDigit()
            .frame(width: 126)

            Text("roll_sub_drive")
                .font(.system(size: 10, weight: .regular, design: .rounded))
                .foregroundStyle(HPColor.sub)
                .multilineTextAlignment(.center)
                .padding(.top, 1)

            Spacer(minLength: 4)
        }
        .padding(.horizontal, 10)
    }

    private func runCrownCountdown() async {
        countdown = 3
        for beat in [3, 2, 1] {
            guard !Task.isCancelled, !hasLaunched else { return }
            countdown = beat
            WatchHaptics.play(.slideTexture)
            try? await Task.sleep(for: .milliseconds(700))
        }
        launchNow(neutralRoll: 0)
    }

    private func runRollCalibration() async {
        rollMonitor.start()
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
