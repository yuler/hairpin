import HairpinKit
import SwiftUI

enum WatchHomePage: Hashable {
    case campaign
    case scoreAttack
    case settings
}

struct HomeView: View {
    @Environment(\.hpTheme) private var palette

    let campaignProgress: CampaignProgress
    let continueLevel: CampaignLevel
    let continueTrack: DailyTouge
    let dailySlot: TrackSlot
    let dailyTrack: DailyTouge
    let dailyBestRecord: TrackBestRecord?
    let curatedStageCount: Int
    @Binding var selectedPage: WatchHomePage
    let preferences: HairpinPreferences
    let isPhoneReachable: Bool
    let onStartCampaignLevel: (Int) -> Void
    let onOpenCampaignPicker: () -> Void
    let onStartDaily: () -> Void
    let onSelectLanguage: (AppLanguage) -> Void
    let onSelectMode: (ControlMode) -> Void
    let onToggleMiniMap: (Bool) -> Void
    let onSelectCosmetics: (CosmeticSelection) -> Void
    let onOpenOnboarding: () -> Void
    let onOpenCuratedStages: () -> Void
    let onCycleScoreAttackDuration: () -> Void
    let onOpenRemoteControl: (TrackSlot) -> Void

    @State private var crownSpin: Double = 0
    @State private var didTriggerCrownStart: Bool = false

    private var isLaunchablePage: Bool {
        selectedPage == .campaign || selectedPage == .scoreAttack
    }

    var body: some View {
        TabView(selection: $selectedPage) {
            campaignHeroCard
                .tag(WatchHomePage.campaign)

            scoreAttackCard
                .tag(WatchHomePage.scoreAttack)

            WatchSettingsView(
                preferences: preferences,
                totalStars: campaignProgress.totalStars,
                isPhoneReachable: isPhoneReachable,
                curatedStageCount: curatedStageCount,
                onSelectLanguage: onSelectLanguage,
                onSelectMode: onSelectMode,
                onToggleMiniMap: onToggleMiniMap,
                onSelectCosmetics: onSelectCosmetics,
                onOpenOnboarding: onOpenOnboarding,
                onOpenCuratedStages: onOpenCuratedStages
            )
            .tag(WatchHomePage.settings)
        }
        .tabViewStyle(.page(indexDisplayMode: .automatic))
        .background(palette.background)
        .focusable(isLaunchablePage)
        .digitalCrownRotation(
            $crownSpin,
            from: -100,
            through: 100,
            sensitivity: .medium,
            isContinuous: true,
            isHapticFeedbackEnabled: false
        )
        .onChange(of: crownSpin) { _, newValue in
            guard isLaunchablePage, !didTriggerCrownStart, abs(newValue) >= 0.45 else { return }
            didTriggerCrownStart = true
            WatchHaptics.play(.driftStart)
            if selectedPage == .campaign {
                onStartCampaignLevel(continueLevel.number)
            } else {
                onStartDaily()
            }
        }
        .onChange(of: selectedPage) { _, _ in
            crownSpin = 0
            didTriggerCrownStart = false
        }
        .onAppear {
            crownSpin = 0
            didTriggerCrownStart = false
        }
    }

    // MARK: - Page 1: 50-Level Campaign Hero Card (Default)

    private var campaignHeroCard: some View {
        let mode = preferences.controlMode
        let record = campaignProgress.records[continueLevel.number]
        let stars = record?.bestStars ?? 0
        let levelSlot = TrackSlot.campaign(continueLevel.number)

        return NavigationStack {
            VStack(spacing: 5) {
                // Compact level + chapter + stars row
                HStack(spacing: 4) {
                    Text("\(continueLevel.chapter.badgeTag) · L\(continueLevel.number)")
                        .font(.system(size: 10.5, weight: .heavy, design: .monospaced))
                        .foregroundStyle(palette.cyan)

                    Spacer(minLength: 4)

                    if let bestTime = record?.watchBestTime ?? record?.overallBestTime {
                        Text(HPFormat.lapTime(bestTime))
                            .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                            .monospacedDigit()
                            .foregroundStyle(palette.gold)
                    } else {
                        Text("★ \(campaignProgress.totalStars)/\(campaignProgress.maxPossibleStars)")
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .monospacedDigit()
                            .foregroundStyle(palette.gold)
                    }
                }

                // Borderless mini-track silhouette with best trace
                MiniTrackView(
                    track: continueTrack,
                    trace: record?.bestTrace,
                    goldHighlight: stars > 0,
                    borderless: true
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .contentShape(Rectangle())
                .onTapGesture {
                    onStartCampaignLevel(continueLevel.number)
                }

                // Primary Play Lv.N CTA + Levels Picker + Remote Control
                HStack(spacing: 6) {
                    Button {
                        onStartCampaignLevel(continueLevel.number)
                    } label: {
                        Text("campaign_play_level \(continueLevel.number)")
                            .font(.system(size: 11.5, weight: .heavy, design: .rounded))
                            .foregroundStyle(palette.goldButtonInk)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                            .frame(maxWidth: .infinity)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 8)
                            .background(palette.gold, in: Capsule())
                    }
                    .buttonStyle(.plain)

                    WatchGlassCompactButton(
                        shape: .circle,
                        strokeColor: palette.cardStroke,
                        accessibilityKey: "campaign_levels_title",
                        action: onOpenCampaignPicker
                    ) {
                        Image(systemName: "square.grid.2x2")
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(palette.primaryText)
                    }
                    .fixedSize()

                    WatchGlassCompactButton(
                        shape: .circle,
                        strokeColor: isPhoneReachable ? palette.green : Color.white.opacity(0.32),
                        accessibilityKey: "remote_open_a11y"
                    ) {
                        onOpenRemoteControl(levelSlot)
                    } label: {
                        Image(systemName: "iphone.radiowaves.left.and.right")
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(isPhoneReachable ? palette.green : palette.primaryText)
                    }
                    .fixedSize()
                }

                modeQuickToggleBar(mode: mode)
            }
            .padding(.horizontal, 12)
            .padding(.top, 2)
            .padding(.bottom, 14)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(palette.background)
            .toolbar {
                WatchTopLeadingTitleToolbar(
                    title: "campaign_nav_title",
                    color: palette.primaryText
                )
            }
        }
    }

    // MARK: - Page 2: 30s Score Attack (Daily Touge + S1–S4)

    private var scoreAttackCard: some View {
        let mode = preferences.controlMode

        return NavigationStack {
            VStack(spacing: 6) {
                HStack(spacing: 4) {
                    Text(dailySlot.shortTag)
                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                        .foregroundStyle(palette.dim)

                    Button {
                        WatchHaptics.play(.slideTexture)
                        onCycleScoreAttackDuration()
                    } label: {
                        Text("\(preferences.scoreAttackDurationMinutes)m")
                            .font(.system(size: 9.5, weight: .heavy, design: .monospaced))
                            .monospacedDigit()
                            .foregroundStyle(palette.cyan)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 1.5)
                            .background(palette.cyan.opacity(0.16), in: Capsule())
                    }
                    .buttonStyle(.plain)

                    Spacer(minLength: 4)

                    Text(dailyBestRecord.map { HPFormat.score($0.bestScore) } ?? "--")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(palette.gold)
                }

                MiniTrackView(
                    track: dailyTrack,
                    trace: dailyBestRecord?.bestTrace,
                    goldHighlight: true,
                    borderless: true
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .contentShape(Rectangle())
                .onTapGesture(perform: onStartDaily)

                HStack(spacing: 6) {
                    Button(action: onStartDaily) {
                        Text(mode == .crown ? "start_cta_crown" : "start_cta_roll")
                            .font(.system(size: 11.5, weight: .heavy, design: .rounded))
                            .foregroundStyle(palette.cyanButtonInk)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                            .frame(maxWidth: .infinity)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 8)
                            .background(palette.cyan, in: Capsule())
                    }
                    .buttonStyle(.plain)

                    WatchGlassCompactButton(
                        shape: .capsule,
                        strokeColor: palette.gold.opacity(0.45),
                        accessibilityKey: "curated_stages_title",
                        action: onOpenCuratedStages
                    ) {
                        Text("S1-9")
                            .font(.system(size: 9.5, weight: .heavy, design: .monospaced))
                            .foregroundStyle(palette.gold)
                    }
                    .fixedSize()

                    WatchGlassCompactButton(
                        shape: .circle,
                        strokeColor: isPhoneReachable ? palette.green : Color.white.opacity(0.32),
                        accessibilityKey: "remote_open_a11y"
                    ) {
                        onOpenRemoteControl(dailySlot)
                    } label: {
                        Image(systemName: "iphone.radiowaves.left.and.right")
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(isPhoneReachable ? palette.green : palette.primaryText)
                    }
                    .fixedSize()
                }

                modeQuickToggleBar(mode: mode)
            }
            .padding(.horizontal, 12)
            .padding(.top, 2)
            .padding(.bottom, 14)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(palette.background)
            .toolbar {
                WatchTopLeadingTitleToolbar(
                    title: "score_attack_nav_title",
                    color: palette.primaryText
                )
            }
        }
    }

    private func modeQuickToggleBar(mode: ControlMode) -> some View {
        HStack(spacing: 8) {
            Text(mode == .crown ? "mode_crown_badge" : "mode_roll_badge")
                .font(.system(size: 10, weight: .bold, design: .rounded))
                .foregroundStyle(mode == .crown ? palette.cyan : palette.gold)
                .padding(.horizontal, 7)
                .padding(.vertical, 3)
                .background(
                    (mode == .crown ? palette.cyan : palette.gold).opacity(0.18),
                    in: Capsule()
                )

            Button {
                onSelectMode(mode.toggled)
            } label: {
                Text(mode == .crown ? "switch_to_roll" : "switch_to_crown")
                    .font(.system(size: 10, weight: .semibold, design: .rounded))
                    .foregroundStyle(palette.dim)
            }
            .buttonStyle(.plain)
        }
        .padding(.top, 1)
    }
}
