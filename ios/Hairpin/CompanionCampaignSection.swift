import HairpinKit
import SwiftUI

/// iPhone Companion 50-Level Campaign section: Continue hero card + 5-Chapter × 10-Level selector.
struct CompanionCampaignSection: View {
    let progress: CampaignProgress
    let palette: CompanionPalette
    let onStartRemoteLevel: (Int) -> Void

    @State private var selectedChapter: CampaignChapter

    init(
        progress: CampaignProgress,
        palette: CompanionPalette,
        onStartRemoteLevel: @escaping (Int) -> Void
    ) {
        self.progress = progress
        self.palette = palette
        self.onStartRemoteLevel = onStartRemoteLevel
        self._selectedChapter = State(
            initialValue: CampaignChapter.chapter(for: progress.continueLevelNumber)
        )
    }

    private let columns = [
        GridItem(.flexible(), spacing: 10),
        GridItem(.flexible(), spacing: 10),
    ]

    var body: some View {
        let continueLvl = CampaignCatalog.level(progress.continueLevelNumber)

        VStack(alignment: .leading, spacing: 14) {
            // Continue Hero Card
            Button {
                onStartRemoteLevel(continueLvl.number)
            } label: {
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 6) {
                            Text("\(continueLvl.chapter.badgeTag) · L\(continueLvl.number)")
                                .font(.system(size: 11, weight: .heavy, design: .monospaced))
                                .foregroundStyle(palette.accentGold)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 2)
                                .background(palette.accentGold.opacity(0.16), in: Capsule())

                            Text("★ \(progress.totalStars)/\(progress.maxPossibleStars)")
                                .font(.system(size: 11, weight: .bold, design: .monospaced))
                                .monospacedDigit()
                                .foregroundStyle(palette.secondaryText)
                        }

                        Text("campaign_continue_title \(continueLvl.number)")
                            .font(.system(size: 16, weight: .heavy, design: .rounded))
                            .foregroundStyle(palette.primaryText)

                        if let hintKey = continueLvl.hintKey {
                            Text(LocalizedStringKey(hintKey))
                                .font(.system(size: 12, weight: .medium, design: .rounded))
                                .foregroundStyle(palette.secondaryText)
                                .lineLimit(2)
                        } else {
                            Text(LocalizedStringKey(continueLvl.chapter.titleKey))
                                .font(.system(size: 12, weight: .medium, design: .rounded))
                                .foregroundStyle(palette.secondaryText)
                        }
                    }

                    Spacer(minLength: 8)

                    Image(systemName: "play.fill")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(Color.black)
                        .frame(width: 40, height: 40)
                        .background(palette.accentGold, in: Circle())
                }
                .padding(14)
                .background(palette.cardBg, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(palette.accentGold.opacity(0.55), lineWidth: 1.2)
                )
            }
            .buttonStyle(.plain)

            // 5-Chapter Pills
            HStack(spacing: 6) {
                ForEach(CampaignChapter.allCases) { chapter in
                    let isSelected = chapter == selectedChapter
                    let isUnlocked = progress.highestUnlockedLevel >= chapter.levelRange.lowerBound
                    Button {
                        selectedChapter = chapter
                    } label: {
                        Text(chapter.badgeTag)
                            .font(.system(size: 11, weight: .heavy, design: .monospaced))
                            .foregroundStyle(
                                isSelected ? Color.black : (isUnlocked ? palette.primaryText : palette.secondaryText)
                            )
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 7)
                            .background(
                                isSelected ? palette.accentCyan : palette.cardBg,
                                in: Capsule()
                            )
                            .overlay(
                                Capsule().stroke(
                                    isSelected ? palette.accentCyan : palette.cardStroke,
                                    lineWidth: 1
                                )
                            )
                    }
                    .buttonStyle(.plain)
                }
            }

            // Chapter header
            HStack {
                Text(LocalizedStringKey(selectedChapter.titleKey))
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundStyle(palette.primaryText)
                Spacer()
                Text("L\(selectedChapter.levelRange.lowerBound)–L\(selectedChapter.levelRange.upperBound)")
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundStyle(palette.secondaryText)
            }
            .padding(.horizontal, 2)

            // 10-Level Grid
            LazyVGrid(columns: columns, spacing: 10) {
                ForEach(CampaignCatalog.levels(in: selectedChapter)) { level in
                    levelCard(level)
                }
            }
        }
    }

    private func levelCard(_ level: CampaignLevel) -> some View {
        let unlocked = progress.isUnlocked(level.number)
        let record = progress.records[level.number]
        let stars = record?.bestStars ?? 0
        let isCurrent = level.number == progress.continueLevelNumber

        return Button {
            guard unlocked else { return }
            onStartRemoteLevel(level.number)
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("L\(level.number)")
                        .font(.system(size: 13, weight: .heavy, design: .monospaced))
                        .foregroundStyle(unlocked ? (isCurrent ? palette.accentCyan : palette.primaryText) : palette.secondaryText)

                    Spacer()

                    if !unlocked {
                        Image(systemName: "lock.fill")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(palette.secondaryText)
                    } else {
                        HStack(spacing: 2) {
                            ForEach(1...3, id: \.self) { idx in
                                Image(systemName: idx <= stars ? "star.fill" : "star")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundStyle(idx <= stars ? palette.accentGold : palette.secondaryText.opacity(0.4))
                            }
                        }
                    }
                }

                HStack(spacing: 6) {
                    Text(record?.watchBestTime.map { String(format: "⌚ %.2fs", $0) } ?? "⌚ --")
                        .font(.system(size: 10, weight: .semibold, design: .monospaced))
                        .foregroundStyle(record?.watchBestTime != nil ? palette.accentGold : palette.secondaryText)
                        .lineLimit(1)
                    Text(record?.remoteBestTime.map { String(format: "🎮 %.2fs", $0) } ?? "🎮 --")
                        .font(.system(size: 10, weight: .semibold, design: .monospaced))
                        .foregroundStyle(record?.remoteBestTime != nil ? palette.accentCyan : palette.secondaryText)
                        .lineLimit(1)
                }
            }
            .padding(11)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(palette.cardBg, in: RoundedRectangle(cornerRadius: 13, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .stroke(
                        isCurrent ? palette.accentCyan.opacity(0.7) : (stars > 0 ? palette.accentGold.opacity(0.35) : palette.cardStroke),
                        lineWidth: 1
                    )
            )
            .opacity(unlocked ? 1.0 : 0.48)
        }
        .buttonStyle(.plain)
        .disabled(!unlocked)
    }
}
