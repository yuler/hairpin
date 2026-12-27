import HairpinKit
import SwiftUI

private enum CuratedStagesLayout: String {
    case grid
    case list

    var toggled: CuratedStagesLayout {
        self == .grid ? .list : .grid
    }
}

/// Secondary watchOS page listing the 4 Curated Stages (`S1`–`S4`) with a native
/// top-left Liquid Glass `<` back button aligned with the system clock, plus a
/// persisted Grid (2×2 thumbnails, default) / List toggle.
struct CuratedStagesView: View {
    @Environment(\.hpTheme) private var palette
    @AppStorage("hairpin.curatedStagesLayout.v1") private var layoutRaw: String = CuratedStagesLayout.grid.rawValue

    let stages: [TrackSlot]
    let tracks: [String: DailyTouge]
    let bestRecords: [String: TrackBestRecord]
    let durationMinutes: Int
    let onCycleDuration: () -> Void
    let onSelectStage: (TrackSlot) -> Void
    let onBack: () -> Void

    private var layout: CuratedStagesLayout {
        CuratedStagesLayout(rawValue: layoutRaw) ?? .grid
    }

    private let gridColumns = [
        GridItem(.flexible(), spacing: 6),
        GridItem(.flexible(), spacing: 6),
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 7) {
                    // Header row: title + Liquid Glass Grid/List toggle pill
                    HStack(spacing: 6) {
                        Text("curated_stages_title")
                            .font(.system(size: 12, weight: .heavy, design: .rounded))
                            .foregroundStyle(palette.primaryText)
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)

                        Spacer(minLength: 4)

                        Button {
                            WatchHaptics.play(.slideTexture)
                            onCycleDuration()
                        } label: {
                            Text("\(durationMinutes)m")
                                .font(.system(size: 10, weight: .heavy, design: .monospaced))
                                .monospacedDigit()
                                .foregroundStyle(palette.cyan)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 3)
                                .background(palette.cyan.opacity(0.16), in: Capsule())
                        }
                        .buttonStyle(.plain)

                        layoutToggleButton
                    }

                    if layout == .grid {
                        LazyVGrid(columns: gridColumns, spacing: 6) {
                            ForEach(stages) { slot in
                                gridCard(for: slot)
                            }
                        }
                    } else {
                        VStack(spacing: 5) {
                            ForEach(stages) { slot in
                                listRow(for: slot)
                            }
                        }
                    }
                }
                .padding(.horizontal, 8)
                .padding(.top, 10)
                .padding(.bottom, 14)
            }
            .background(palette.background)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        WatchHaptics.play(.slideTexture)
                        onBack()
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 13, weight: .bold))
                    }
                    .accessibilityLabel(Text("nav_back"))
                }
            }
        }
    }

    private var layoutToggleButton: some View {
        WatchGlassCompactButton(
            shape: .capsule,
            strokeColor: palette.cardStroke,
            accessibilityKey: layout == .grid ? "stages_switch_to_list" : "stages_switch_to_grid"
        ) {
            WatchHaptics.play(.slideTexture)
            layoutRaw = layout.toggled.rawValue
        } label: {
            Image(systemName: layout == .grid ? "list.bullet" : "square.grid.2x2")
                .font(.system(size: 10.5, weight: .bold))
                .foregroundStyle(palette.primaryText)
        }
        .fixedSize()
    }

    private func gridCard(for slot: TrackSlot) -> some View {
        let track = tracks[slot.id] ?? slot.generateTrack(durationSeconds: Double(durationMinutes) * 60.0)
        let record = bestRecords[slot.scoreAttackStorageKey(durationMinutes: durationMinutes)]
        let hasRecord = record != nil

        return Button {
            WatchHaptics.play(.driftStart)
            onSelectStage(slot)
        } label: {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 3) {
                    Text(slot.shortTag)
                        .font(.system(size: 8.5, weight: .heavy, design: .monospaced))
                        .foregroundStyle(palette.cyan)
                        .padding(.horizontal, 4)
                        .padding(.vertical, 1)
                        .background(palette.cyan.opacity(0.16), in: Capsule())

                    Spacer(minLength: 2)

                    Text(record.map { HPFormat.score($0.bestScore) } ?? "--")
                        .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(hasRecord ? palette.gold : palette.dim)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }

                MiniTrackView(
                    track: track,
                    trace: record?.bestTrace,
                    goldHighlight: hasRecord,
                    borderless: true,
                    compact: true
                )
                .frame(height: 32)
                .frame(maxWidth: .infinity)

                stageNameText(for: slot)
                    .font(.system(size: 9.5, weight: .bold, design: .rounded))
                    .foregroundStyle(palette.primaryText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            .padding(6)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(palette.statBackground, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .stroke(hasRecord ? palette.gold.opacity(0.40) : palette.cardStroke, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }

    private func listRow(for slot: TrackSlot) -> some View {
        let record = bestRecords[slot.scoreAttackStorageKey(durationMinutes: durationMinutes)]
        let hasRecord = record != nil

        return Button {
            WatchHaptics.play(.driftStart)
            onSelectStage(slot)
        } label: {
            HStack(spacing: 6) {
                Text(slot.shortTag)
                    .font(.system(size: 9, weight: .heavy, design: .monospaced))
                    .foregroundStyle(palette.cyan)
                    .padding(.horizontal, 5)
                    .padding(.vertical, 2)
                    .background(palette.cyan.opacity(0.16), in: Capsule())

                stageNameText(for: slot)
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .foregroundStyle(palette.primaryText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)

                Spacer(minLength: 4)

                Text(record.map { HPFormat.score($0.bestScore) } ?? "--")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(hasRecord ? palette.gold : palette.dim)

                Image(systemName: "chevron.right")
                    .font(.system(size: 8.5, weight: .bold))
                    .foregroundStyle(palette.dim)
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 8)
            .frame(minHeight: 34)
            .background(palette.statBackground, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .stroke(hasRecord ? palette.gold.opacity(0.35) : palette.cardStroke, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private func stageNameText(for slot: TrackSlot) -> some View {
        if case .curated(let stage) = slot {
            Text(LocalizedStringKey(stage.titleKey))
        } else {
            Text(slot.shortTag)
        }
    }
}
