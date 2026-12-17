import HairpinKit
import SwiftUI

// MARK: - Enlarged Mode & Track Picker Sheet (.large)

struct PKStageConfigSheet: View {
    @Binding var selectedWinMode: PKWinMode
    @Binding var selectedScoreSlot: TrackSlot
    @Binding var selectedTimeTrialSlot: TrackSlot
    let scoreAttackSlots: [TrackSlot]
    let timeTrialSlots: [TrackSlot]
    let isDark: Bool
    let palette: CompanionPalette
    let onApply: () -> Void

    @Environment(\.dismiss) private var dismiss

    @State private var draftWinMode: PKWinMode
    @State private var draftScoreSlot: TrackSlot
    @State private var draftTimeTrialSlot: TrackSlot

    init(
        selectedWinMode: Binding<PKWinMode>,
        selectedScoreSlot: Binding<TrackSlot>,
        selectedTimeTrialSlot: Binding<TrackSlot>,
        scoreAttackSlots: [TrackSlot],
        timeTrialSlots: [TrackSlot],
        isDark: Bool,
        palette: CompanionPalette,
        onApply: @escaping () -> Void
    ) {
        self._selectedWinMode = selectedWinMode
        self._selectedScoreSlot = selectedScoreSlot
        self._selectedTimeTrialSlot = selectedTimeTrialSlot
        self.scoreAttackSlots = scoreAttackSlots
        self.timeTrialSlots = timeTrialSlots
        self.isDark = isDark
        self.palette = palette
        self.onApply = onApply
        self._draftWinMode = State(initialValue: selectedWinMode.wrappedValue)
        self._draftScoreSlot = State(initialValue: selectedScoreSlot.wrappedValue)
        self._draftTimeTrialSlot = State(initialValue: selectedTimeTrialSlot.wrappedValue)
    }

    private var activeDraftSlot: TrackSlot {
        draftWinMode == .driftScore30s ? draftScoreSlot : draftTimeTrialSlot
    }

    private var isTimeTrial: Bool { draftWinMode == .timeTrial }
    private var activeAccent: Color { isTimeTrial ? palette.accentGold : palette.accentCyan }

    private let levelColumns: [GridItem] = [
        GridItem(.flexible(), spacing: 10),
        GridItem(.flexible(), spacing: 10)
    ]

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 18) {
                        modeSection
                        trackSection
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 10)
                    .padding(.bottom, 20)
                }

                confirmFooter
            }
            .background(palette.bgColor.ignoresSafeArea())
            .navigationTitle(Text("pk_picker_title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(palette.primaryText)
                            .frame(width: 30, height: 30)
                            .background(
                                isDark ? Color.white.opacity(0.10) : Color.black.opacity(0.06),
                                in: Circle()
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
    }

    private var modeSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("pk_picker_step_mode")
                    .font(.system(size: 13.5, weight: .heavy, design: .rounded))
                    .foregroundStyle(palette.secondaryText)
                Spacer()
                Text("pk_picker_step_mode_hint")
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(palette.secondaryText.opacity(0.8))
            }

            HStack(spacing: 10) {
                modeCard(
                    mode: .driftScore30s,
                    icon: "flame.fill",
                    titleKey: "pk_mode_drift_30s_short",
                    descKey: "pk_mode_drift_30s_desc",
                    tint: palette.accentCyan
                )
                modeCard(
                    mode: .timeTrial,
                    icon: "flag.checkered",
                    titleKey: "pk_mode_time_trial_short",
                    descKey: "pk_mode_time_trial_desc",
                    tint: palette.accentGold
                )
            }
        }
    }

    private func modeCard(
        mode: PKWinMode,
        icon: String,
        titleKey: LocalizedStringKey,
        descKey: LocalizedStringKey,
        tint: Color
    ) -> some View {
        let isSelected = draftWinMode == mode
        return Button {
            withAnimation(.easeInOut(duration: 0.18)) {
                draftWinMode = mode
            }
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Image(systemName: icon)
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(isSelected ? tint : palette.secondaryText)
                        .frame(width: 34, height: 34)
                        .background(
                            (isSelected ? tint.opacity(0.20) : (isDark ? Color.white.opacity(0.08) : Color.black.opacity(0.06))),
                            in: RoundedRectangle(cornerRadius: 11, style: .continuous)
                        )

                    Spacer()

                    checkmarkRing(isSelected: isSelected, tint: tint)
                }

                Text(titleKey)
                    .font(.system(size: 16, weight: .black, design: .rounded))
                    .foregroundStyle(palette.primaryText)

                Text(descKey)
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundStyle(palette.secondaryText)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                isSelected ? tint.opacity(isDark ? 0.16 : 0.11) : palette.cardBg,
                in: RoundedRectangle(cornerRadius: 18, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(isSelected ? tint : palette.cardStroke, lineWidth: isSelected ? 1.8 : 1)
            )
        }
        .buttonStyle(.plain)
    }

    private var trackSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(isTimeTrial ? "pk_picker_step_levels" : "pk_picker_step_tracks")
                    .font(.system(size: 13.5, weight: .heavy, design: .rounded))
                    .foregroundStyle(palette.secondaryText)
                Spacer()
                Text(isTimeTrial
                    ? pkSlotDisplayName(draftTimeTrialSlot)
                    : String(localized: "pk_picker_tracks_count \(scoreAttackSlots.count)"))
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundStyle(palette.secondaryText.opacity(0.85))
            }

            if isTimeTrial {
                LazyVGrid(columns: levelColumns, spacing: 10) {
                    ForEach(timeTrialSlots, id: \.id) { slot in
                        let isSelected = draftTimeTrialSlot.id == slot.id
                        Button {
                            draftTimeTrialSlot = slot
                        } label: {
                            VStack(alignment: .leading, spacing: 6) {
                                HStack {
                                    Text(pkSlotBadgeTag(slot))
                                        .font(.system(size: 13.5, weight: .black, design: .monospaced))
                                        .foregroundStyle(palette.accentGold)
                                    Spacer()
                                    checkmarkRing(isSelected: isSelected, tint: palette.accentGold)
                                }

                                Text(pkSlotFullTitle(slot))
                                    .font(.system(size: 15, weight: .bold, design: .rounded))
                                    .foregroundStyle(palette.primaryText)
                                    .lineLimit(1)

                                Text(pkSlotMapTag(slot))
                                    .font(.system(size: 11.5, weight: .semibold, design: .rounded))
                                    .foregroundStyle(palette.secondaryText)
                            }
                            .padding(13)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(
                                isSelected ? palette.accentGold.opacity(isDark ? 0.16 : 0.12) : palette.cardBg,
                                in: RoundedRectangle(cornerRadius: 16, style: .continuous)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .stroke(isSelected ? palette.accentGold : palette.cardStroke, lineWidth: isSelected ? 1.6 : 1)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            } else {
                VStack(spacing: 9) {
                    ForEach(scoreAttackSlots, id: \.id) { slot in
                        let isSelected = draftScoreSlot.id == slot.id
                        Button {
                            draftScoreSlot = slot
                        } label: {
                            HStack(spacing: 12) {
                                Text(pkSlotBadgeTag(slot))
                                    .font(.system(size: 13, weight: .black, design: .rounded))
                                    .foregroundStyle(slot.isDaily ? palette.accentCyan : palette.primaryText)
                                    .frame(minWidth: 46, minHeight: 38)
                                    .padding(.horizontal, 6)
                                    .background(
                                        slot.isDaily
                                            ? palette.accentCyan.opacity(0.18)
                                            : (isDark ? Color.white.opacity(0.08) : Color.black.opacity(0.06)),
                                        in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    )

                                VStack(alignment: .leading, spacing: 3) {
                                    Text(pkSlotFullTitle(slot))
                                        .font(.system(size: 15.5, weight: .bold, design: .rounded))
                                        .foregroundStyle(palette.primaryText)
                                        .lineLimit(1)
                                    Text(pkSlotSubtitle(slot))
                                        .font(.system(size: 12, weight: .medium, design: .rounded))
                                        .foregroundStyle(palette.secondaryText)
                                        .lineLimit(1)
                                }

                                Spacer(minLength: 6)

                                checkmarkRing(isSelected: isSelected, tint: palette.accentCyan)
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 12)
                            .background(
                                isSelected ? palette.accentCyan.opacity(isDark ? 0.15 : 0.10) : palette.cardBg,
                                in: RoundedRectangle(cornerRadius: 16, style: .continuous)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .stroke(isSelected ? palette.accentCyan : palette.cardStroke, lineWidth: isSelected ? 1.6 : 1)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private func checkmarkRing(isSelected: Bool, tint: Color) -> some View {
        ZStack {
            Circle()
                .fill(isSelected ? tint : Color.clear)
                .frame(width: 22, height: 22)
            Circle()
                .stroke(
                    isSelected ? tint : (isDark ? Color.white.opacity(0.24) : Color.black.opacity(0.18)),
                    lineWidth: 1.5
                )
                .frame(width: 22, height: 22)
            if isSelected {
                Image(systemName: "checkmark")
                    .font(.system(size: 11, weight: .black))
                    .foregroundStyle(isTimeTrial ? Color.black : (isDark ? Color.black : Color.white))
            }
        }
    }

    private var confirmFooter: some View {
        VStack(spacing: 0) {
            Divider().overlay(palette.cardStroke)
            Button {
                selectedWinMode = draftWinMode
                selectedScoreSlot = draftScoreSlot
                selectedTimeTrialSlot = draftTimeTrialSlot
                onApply()
                dismiss()
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "checkmark")
                        .font(.system(size: 15, weight: .black))
                    Text("pk_picker_confirm \(pkSlotDisplayName(activeDraftSlot))")
                        .font(.system(size: 15.5, weight: .black, design: .rounded))
                        .lineLimit(1)
                }
                .foregroundStyle(isTimeTrial ? Color.black : (isDark ? Color.black : Color.white))
                .frame(maxWidth: .infinity)
                .frame(height: 50)
                .background(activeAccent, in: Capsule())
                .shadow(color: activeAccent.opacity(0.28), radius: 10, y: 4)
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 18)
            .padding(.top, 12)
            .padding(.bottom, 16)
        }
        .background(palette.bgColor.opacity(0.96))
    }
}
