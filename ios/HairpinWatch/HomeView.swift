import HairpinKit
import SwiftUI

struct HomeView: View {
    let slots: [TrackSlot]
    let tracks: [String: DailyTouge]
    let bestRecords: [String: TrackBestRecord]
    @Binding var selectedSlotID: String
    let mode: ControlMode
    let onStart: () -> Void
    let onToggleMode: () -> Void

    @State private var crownSpin: Double = 0
    @State private var didTriggerCrownStart: Bool = false

    var body: some View {
        TabView(selection: $selectedSlotID) {
            ForEach(slots) { slot in
                stageCard(for: slot)
                    .tag(slot.id)
            }
        }
        .tabViewStyle(.page(indexDisplayMode: .automatic))
        .background(HPColor.background)
        .focusable(true)
        .digitalCrownRotation(
            $crownSpin,
            from: -100,
            through: 100,
            sensitivity: .medium,
            isContinuous: true,
            isHapticFeedbackEnabled: false
        )
        .onChange(of: crownSpin) { _, newValue in
            guard !didTriggerCrownStart, abs(newValue) >= 0.45 else { return }
            didTriggerCrownStart = true
            WatchHaptics.play(.driftStart)
            onStart()
        }
        .onChange(of: selectedSlotID) { _, _ in
            crownSpin = 0
            didTriggerCrownStart = false
        }
        .onAppear {
            crownSpin = 0
            didTriggerCrownStart = false
        }
    }

    private func stageCard(for slot: TrackSlot) -> some View {
        let track = tracks[slot.id] ?? slot.generateTrack()
        let bestRecord = bestRecords[slot.id]

        return VStack(spacing: 6) {
            // Top bar: Track title + gold best score
            HStack(spacing: 4) {
                titleView(for: slot)

                Spacer(minLength: 4)

                Text(bestRecord.map { HPFormat.score($0.bestScore) } ?? "--")
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(HPColor.gold)
            }

            // Borderless OLED mini-track silhouette with golden best trace
            MiniTrackView(
                track: track,
                trace: bestRecord?.bestTrace,
                goldHighlight: true,
                borderless: true
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(Rectangle())
            .onTapGesture(perform: onStart)

            // Primary cyan CTA button
            Button(action: onStart) {
                Text("start_cta")
                    .font(.system(size: 12, weight: .heavy, design: .rounded))
                    .foregroundStyle(HPColor.cyanDarkInk)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background(HPColor.cyan, in: Capsule())
            }
            .buttonStyle(.plain)

            // Bottom mode badge + quick mode toggle
            HStack(spacing: 8) {
                Text(mode == .crown ? "mode_crown_badge" : "mode_roll_badge")
                    .font(.system(size: 10, weight: .bold, design: .rounded))
                    .foregroundStyle(mode == .crown ? HPColor.cyan : HPColor.gold)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(
                        (mode == .crown ? HPColor.cyan : HPColor.gold).opacity(0.18),
                        in: Capsule()
                    )

                Button(action: onToggleMode) {
                    Text(mode == .crown ? "switch_to_roll" : "switch_to_crown")
                        .font(.system(size: 10, weight: .semibold, design: .rounded))
                        .foregroundStyle(HPColor.dim)
                }
                .buttonStyle(.plain)
            }
            .padding(.top, 1)
        }
        .padding(.horizontal, 12)
        .padding(.top, 10)
        .padding(.bottom, 16)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(HPColor.background)
    }

    @ViewBuilder
    private func titleView(for slot: TrackSlot) -> some View {
        switch slot {
        case .daily(let seed):
            Text("daily_touge_title \(seed.shortTag)")
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .foregroundStyle(HPColor.dim)
                .lineLimit(1)
                .minimumScaleFactor(0.8)

        case .curated(let stage):
            HStack(spacing: 4) {
                Text(stage.badgeTag)
                    .font(.system(size: 9, weight: .heavy, design: .monospaced))
                    .foregroundStyle(HPColor.cyan)
                    .padding(.horizontal, 4)
                    .padding(.vertical, 1)
                    .background(HPColor.cyan.opacity(0.16), in: Capsule())

                Text(LocalizedStringKey(stage.titleKey))
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .foregroundStyle(HPColor.dim)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
        }
    }
}
