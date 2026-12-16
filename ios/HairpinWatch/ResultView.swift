import HairpinKit
import SwiftUI

struct ResultView: View {
    @Environment(\.hpTheme) private var palette

    let slot: TrackSlot
    let track: DailyTouge
    let summary: RunSummary
    let isNewBest: Bool
    let currentMode: ControlMode
    let onRaceAgain: () -> Void
    let onBackHome: () -> Void
    let onToggleMode: () -> Void

    var body: some View {
        NavigationStack {
            VStack(spacing: 5) {
                // Top bar: NEW BEST gold badge (when beaten) + #MMDD / S1-S4
                HStack {
                    if isNewBest {
                        Text("new_best")
                            .font(.system(size: 9, weight: .bold, design: .rounded))
                            .foregroundStyle(palette.gold)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(palette.gold.opacity(0.18), in: Capsule())
                    } else {
                        Text(currentMode == .crown ? "mode_crown_badge" : "mode_roll_badge")
                            .font(.system(size: 9, weight: .bold, design: .rounded))
                            .foregroundStyle(currentMode == .crown ? palette.cyan : palette.gold)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(
                                (currentMode == .crown ? palette.cyan : palette.gold).opacity(0.18),
                                in: Capsule()
                            )
                    }

                    Spacer()

                    Text(slot.shortTag)
                        .font(.system(size: 10, weight: .semibold, design: .monospaced))
                        .foregroundStyle(palette.dim)
                }

                // Large tabular-nums score
                Text(HPFormat.score(summary.score))
                    .font(.system(size: 23, weight: .heavy, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(palette.primaryText)
                    .frame(maxWidth: .infinity, alignment: .leading)

                // Bordered mini-track box showing this run's golden apex trace
                MiniTrackView(
                    track: track,
                    trace: summary.trace,
                    goldHighlight: true,
                    borderless: false
                )
                .frame(height: 42)

                // 3-column stat grid
                HStack(spacing: 4) {
                    statCard(value: "x\(summary.maxCombo)", label: "stat_max_combo", color: palette.gold)
                    statCard(value: "\(summary.maxSlipDegrees)°", label: "stat_max_slip", color: palette.primaryText)
                    statCard(value: "\(summary.apexCount)", label: "stat_apex", color: palette.cyan)
                }

                Spacer(minLength: 2)

                // Bottom button row: wide gold Race Again CTA + ghost mode toggle (back lives in top-left Liquid Glass toolbar)
                HStack(spacing: 6) {
                    Button(action: onRaceAgain) {
                        Text("play_again")
                            .font(.system(size: 11, weight: .heavy, design: .rounded))
                            .foregroundStyle(palette.goldButtonInk)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(palette.gold, in: Capsule())
                    }
                    .buttonStyle(.plain)

                    Button(action: onToggleMode) {
                        Text("↻")
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                            .foregroundStyle(palette.primaryText)
                            .padding(.horizontal, 11)
                            .padding(.vertical, 8)
                            .background(palette.ghostBackground, in: Capsule())
                            .overlay(Capsule().stroke(palette.cardStroke, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 12)
            .padding(.top, 14)
            .padding(.bottom, 6)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(palette.background)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        WatchHaptics.play(.slideTexture)
                        onBackHome()
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 13, weight: .bold))
                    }
                    .accessibilityLabel(Text("nav_back"))
                }
            }
        }
    }

    private func statCard(value: String, label: LocalizedStringKey, color: Color) -> some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.system(size: 11, weight: .bold, design: .monospaced))
                .monospacedDigit()
                .foregroundStyle(color)
            Text(label)
                .font(.system(size: 8, weight: .medium, design: .rounded))
                .foregroundStyle(palette.dim)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 5)
        .padding(.horizontal, 3)
        .background(palette.statBackground, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(palette.cardStroke, lineWidth: 1)
        )
    }
}
