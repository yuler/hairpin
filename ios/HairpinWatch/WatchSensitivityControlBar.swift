import HairpinKit
import SwiftUI

/// Compact mouse-DPI-style steering sensitivity progress bar (`− / +`) used inside
/// `OnboardingView`'s interactive practice & calibration step.
struct WatchSensitivityControlBar: View {
    @Environment(\.hpTheme) private var palette

    let mode: ControlMode
    let crownSensitivityScale: Double
    let rollMaxDegrees: Double
    let onStepCrownSensitivity: (Int) -> Void
    let onStepRollSensitivity: (Int) -> Void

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
        let isCrown = (mode == .crown)
        let accent = isCrown ? palette.cyan : palette.gold
        let valueLabel = isCrown
            ? String(format: "%.1fx", crownSensitivityScale)
            : "±\(rollDegreesInt)°"
        let fillRatio = isCrown ? crownProgress : rollProgress
        let canDec = isCrown ? canDecreaseCrown : canDecreaseRollSensitivity
        let canInc = isCrown ? canIncreaseCrown : canIncreaseRollSensitivity

        VStack(spacing: 3) {
            HStack {
                Text(isCrown ? "sensitivity_crown_label" : "sensitivity_roll_label")
                    .font(.system(size: 8.5, weight: .semibold, design: .rounded))
                    .foregroundStyle(palette.sub)
                    .lineLimit(1)
                Spacer(minLength: 4)
                Text(valueLabel)
                    .font(.system(size: 9, weight: .bold, design: .monospaced))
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
                .frame(height: 16)

                stepButton(symbol: "+", enabled: canInc) {
                    adjustSensitivity(by: 1)
                }
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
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
                .font(.system(size: 11, weight: .bold, design: .monospaced))
                .foregroundStyle(enabled ? palette.primaryText : palette.dim.opacity(0.45))
                .frame(width: 22, height: 18)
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
        } else {
            onStepRollSensitivity(delta)
        }
    }
}
