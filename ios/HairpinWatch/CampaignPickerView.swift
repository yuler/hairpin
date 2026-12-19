import HairpinKit
import SwiftUI

/// Watch 5-Chapter × 10-Level Campaign selector with chapter pills and compact 2-column level grid.
struct CampaignPickerView: View {
    @Environment(\.hpTheme) private var palette

    let progress: CampaignProgress
    let initialChapter: CampaignChapter
    let onSelectLevel: (Int) -> Void
    let onBack: () -> Void

    @State private var selectedChapter: CampaignChapter

    init(
        progress: CampaignProgress,
        initialChapter: CampaignChapter,
        onSelectLevel: @escaping (Int) -> Void,
        onBack: @escaping () -> Void
    ) {
        self.progress = progress
        self.initialChapter = initialChapter
        self.onSelectLevel = onSelectLevel
        self.onBack = onBack
        self._selectedChapter = State(initialValue: initialChapter)
    }

    private let columns = [
        GridItem(.flexible(), spacing: 6),
        GridItem(.flexible(), spacing: 6),
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 8) {
                    // Chapter pill selector (CH1..CH10)
                    ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 4) {
                        ForEach(CampaignChapter.allCases) { chapter in
                            let isSelected = chapter == selectedChapter
                            let isUnlocked = progress.highestUnlockedLevel >= chapter.levelRange.lowerBound
                            Button {
                                WatchHaptics.play(.slideTexture)
                                selectedChapter = chapter
                            } label: {
                                Text("\(chapter.rawValue)")
                                    .font(.system(size: 10, weight: .heavy, design: .monospaced))
                                    .foregroundStyle(
                                        isSelected ? palette.goldButtonInk : (isUnlocked ? palette.primaryText : palette.dim)
                                    )
                                    .padding(.horizontal, 9)
                                    .padding(.vertical, 5)
                                    .background(
                                        isSelected ? palette.gold : palette.statBackground,
                                        in: Capsule()
                                    )
                                    .overlay(
                                        Capsule().stroke(
                                            isSelected ? palette.gold : palette.cardStroke,
                                            lineWidth: 1
                                        )
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    }

                    // Chapter title + total stars summary
                    HStack(spacing: 4) {
                        Text(LocalizedStringKey(selectedChapter.titleKey))
                            .font(.system(size: 11.5, weight: .heavy, design: .rounded))
                            .foregroundStyle(palette.primaryText)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)

                        Spacer(minLength: 4)

                        Text("★ \(progress.totalStars)/\(progress.maxPossibleStars)")
                            .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                            .monospacedDigit()
                            .foregroundStyle(palette.gold)
                    }

                    if !selectedChapter.mechanicTags.isEmpty {
                        HStack(spacing: 4) {
                            ForEach(selectedChapter.mechanicTags) { tag in
                                let tagColor: Color = switch tag {
                                case .boostPad: palette.cyan
                                case .wet: Color(red: 0.34, green: 0.78, blue: 1.0)
                                case .gravel: Color(red: 0.96, green: 0.76, blue: 0.44)
                                case .ice: Color(red: 0.72, green: 0.95, blue: 1.0)
                                case .obstacle: palette.red
                                }
                                HStack(spacing: 2) {
                                    Image(systemName: tag.sfSymbol)
                                        .font(.system(size: 7.5, weight: .bold))
                                    Text(LocalizedStringKey(tag.labelKey))
                                        .font(.system(size: 8.5, weight: .bold, design: .rounded))
                                        .lineLimit(1)
                                }
                                .foregroundStyle(tagColor)
                                .padding(.horizontal, 4.5)
                                .padding(.vertical, 2)
                                .background(tagColor.opacity(0.16), in: Capsule())
                            }
                        }
                    }

                    LazyVGrid(columns: columns, spacing: 6) {
                        ForEach(CampaignCatalog.levels(in: selectedChapter)) { level in
                            levelCell(level)
                        }
                    }
                }
                .padding(.horizontal, 8)
                .padding(.top, 10)
                .padding(.bottom, 16)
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

    private func levelCell(_ level: CampaignLevel) -> some View {
        let unlocked = progress.isUnlocked(level.number)
        let record = progress.records[level.number]
        let stars = record?.bestStars ?? 0
        let isCurrent = level.number == progress.continueLevelNumber

        return Button {
            guard unlocked else {
                WatchHaptics.play(.wallHit)
                return
            }
            WatchHaptics.play(.driftStart)
            onSelectLevel(level.number)
        } label: {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 3) {
                    Text("L\(level.number)")
                        .font(.system(size: 10.5, weight: .heavy, design: .monospaced))
                        .foregroundStyle(unlocked ? (isCurrent ? palette.cyan : palette.primaryText) : palette.dim)

                    Spacer(minLength: 2)

                    if !unlocked {
                        Image(systemName: "lock.fill")
                            .font(.system(size: 8.5, weight: .bold))
                            .foregroundStyle(palette.dim)
                    } else if let bestTime = record?.watchBestTime ?? record?.overallBestTime {
                        Text(HPFormat.lapTime(bestTime))
                            .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                            .monospacedDigit()
                            .foregroundStyle(palette.gold)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                    }
                }

                HStack(spacing: 2) {
                    ForEach(1...3, id: \.self) { idx in
                        Image(systemName: idx <= stars ? "star.fill" : "star")
                            .font(.system(size: 8.5, weight: .bold))
                            .foregroundStyle(idx <= stars ? palette.gold : palette.dim.opacity(0.45))
                    }
                }
            }
            .padding(.horizontal, 7)
            .padding(.vertical, 7)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                isCurrent ? palette.cyan.opacity(0.14) : palette.statBackground,
                in: RoundedRectangle(cornerRadius: 10, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .stroke(
                        isCurrent ? palette.cyan.opacity(0.75) : (stars > 0 ? palette.gold.opacity(0.35) : palette.cardStroke),
                        lineWidth: 1
                    )
            )
            .opacity(unlocked ? 1.0 : 0.45)
        }
        .buttonStyle(.plain)
    }
}
