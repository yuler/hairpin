import HairpinKit
import SwiftUI

struct ResultView: View {
    let slot: TrackSlot
    let track: DailyTouge
    let summary: RunSummary
    let isNewBest: Bool
    let currentMode: ControlMode
    let onRaceAgain: () -> Void
    let onBackHome: () -> Void
    let onToggleMode: () -> Void

    var body: some View {
        VStack(spacing: 6) {
            // Top bar: NEW BEST gold badge (when beaten) + #MMDD / S1-S4
            HStack {
                if isNewBest {
                    Text("new_best")
                        .font(.system(size: 9, weight: .bold, design: .rounded))
                        .foregroundStyle(HPColor.gold)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(HPColor.gold.opacity(0.18), in: Capsule())
                } else {
                    Text(currentMode == .crown ? "mode_crown_badge" : "mode_roll_badge")
                        .font(.system(size: 9, weight: .bold, design: .rounded))
                        .foregroundStyle(currentMode == .crown ? HPColor.cyan : HPColor.gold)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(
                            (currentMode == .crown ? HPColor.cyan : HPColor.gold).opacity(0.18),
                            in: Capsule()
                        )
                }

                Spacer()

                Text(slot.shortTag)
                    .font(.system(size: 10, weight: .semibold, design: .monospaced))
                    .foregroundStyle(HPColor.dim)
            }

            // Large tabular-nums score
            Text(HPFormat.score(summary.score))
                .font(.system(size: 25, weight: .heavy, design: .monospaced))
                .monospacedDigit()
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity, alignment: .leading)

            // Bordered mini-track box showing this run's golden apex trace
            MiniTrackView(
                track: track,
                trace: summary.trace,
                goldHighlight: true,
                borderless: false
            )
            .frame(height: 50)

            // 3-column stat grid
            HStack(spacing: 4) {
                statCard(value: "x\(summary.maxCombo)", label: "stat_max_combo", color: HPColor.gold)
                statCard(value: "\(summary.maxSlipDegrees)°", label: "stat_max_slip", color: .white)
                statCard(value: "\(summary.apexCount)", label: "stat_apex", color: HPColor.cyan)
            }

            Spacer(minLength: 2)

            // Bottom button row: gold Race Again CTA + back to tracks + ghost mode toggle
            HStack(spacing: 5) {
                Button(action: onRaceAgain) {
                    Text("play_again")
                        .font(.system(size: 11, weight: .heavy, design: .rounded))
                        .foregroundStyle(HPColor.goldDarkInk)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(HPColor.gold, in: Capsule())
                }
                .buttonStyle(.plain)

                Button(action: onBackHome) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 8)
                        .background(HPColor.ghostBackground, in: Capsule())
                        .overlay(Capsule().stroke(.white.opacity(0.14), lineWidth: 1))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text("back_to_tracks"))

                Button(action: onToggleMode) {
                    Text("↻")
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 8)
                        .background(HPColor.ghostBackground, in: Capsule())
                        .overlay(Capsule().stroke(.white.opacity(0.14), lineWidth: 1))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 12)
        .padding(.top, 10)
        .padding(.bottom, 8)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(HPColor.background)
    }

    private func statCard(value: String, label: LocalizedStringKey, color: Color) -> some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.system(size: 11, weight: .bold, design: .monospaced))
                .monospacedDigit()
                .foregroundStyle(color)
            Text(label)
                .font(.system(size: 8, weight: .medium, design: .rounded))
                .foregroundStyle(HPColor.dim)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 5)
        .padding(.horizontal, 3)
        .background(HPColor.statBackground, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(.white.opacity(0.08), lineWidth: 1)
        )
    }
}
