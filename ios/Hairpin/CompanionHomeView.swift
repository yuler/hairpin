import HairpinKit
import SwiftUI

/// iPhone Home screen aligned 1:1 with `03-remote-control` B01a:
/// Liquid Glass Navigation Bar (Watch status + Settings) + 2 side-by-side Mode Cards + Track list.
struct CompanionHomeView: View {
    @Environment(\.openURL) private var openURL

    let store: CompanionStore
    let syncManager: PhoneSyncManager

    private enum HomeModeTab: String, CaseIterable {
        case campaign
        case scoreAttack
    }

    @State private var slots: [TrackSlot]
    @State private var tracks: [String: DailyTouge]
    @State private var selectedTab: HomeModeTab = .campaign
    @State private var showSettings: Bool = false
    @State private var watchActionHintKey: LocalizedStringKey?
    @State private var hintClearTask: Task<Void, Never>?
    @State private var activeRemoteSlot: TrackSlot?

    init(store: CompanionStore, syncManager: PhoneSyncManager) {
        self.store = store
        self.syncManager = syncManager
        let initialSlots = TrackSlot.allSlots(for: .now)
        var initialTracks: [String: DailyTouge] = [:]
        for slot in initialSlots {
            initialTracks[slot.id] = slot.generateTrack()
        }
        self._slots = State(initialValue: initialSlots)
        self._tracks = State(initialValue: initialTracks)
    }

    private var palette: CompanionPalette { CompanionPalette(isDark: store.theme == .dark) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    modeCardsGrid

                    if let watchActionHintKey {
                        HStack(spacing: 6) {
                            Image(systemName: syncManager.isReachable ? "waveform.path" : "hand.raised.fingers.spread")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(syncManager.isReachable ? palette.accentGreen : palette.accentCyan)
                            Text(watchActionHintKey)
                                .font(.system(size: 12, weight: .medium, design: .rounded))
                                .foregroundStyle(palette.secondaryText)
                                .lineLimit(2)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(palette.cardBg, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(palette.cardStroke, lineWidth: 1))
                        .transition(.opacity)
                    }

                    Picker("home_mode_picker", selection: $selectedTab) {
                        Text("campaign_nav_title").tag(HomeModeTab.campaign)
                        Text("score_attack_nav_title").tag(HomeModeTab.scoreAttack)
                    }
                    .pickerStyle(.segmented)

                    if selectedTab == .campaign {
                        CompanionCampaignSection(
                            progress: store.campaignProgress,
                            palette: palette,
                            onStartRemoteLevel: { levelNum in
                                activeRemoteSlot = .campaign(levelNum)
                            }
                        )
                    } else {
                        CompanionTracksSection(
                            slots: slots,
                            tracks: tracks,
                            bestRecords: store.bestRecords,
                            remoteBestRecords: store.remoteBestRecords,
                            palette: palette,
                            onStartRemote: { slot in
                                activeRemoteSlot = slot
                            }
                        )
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 10)
                .padding(.bottom, 32)
            }
            .background(palette.bgColor.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                leadingTitleToolbarItem
                ToolbarItem(placement: .principal) {
                    PhoneGlassCapsule(strokeColor: syncManager.isReachable ? palette.accentGreen.opacity(0.5) : nil) {
                        Circle()
                            .fill(statusTint)
                            .frame(width: 7, height: 7)
                        Text("Watch")
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .foregroundStyle(palette.primaryText)
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showSettings = true
                    } label: {
                        Image(systemName: "gearshape")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(palette.primaryText)
                    }
                    .accessibilityLabel(Text("settings_nav_title"))
                }
            }
            .navigationDestination(isPresented: $showSettings) {
                CompanionSettingsView(store: store, syncManager: syncManager)
            }
        }
        .tint(palette.accentCyan)
        .fullScreenCover(item: $activeRemoteSlot) { slot in
            RemoteRaceView(
                slot: slot,
                track: tracks[slot.id] ?? slot.generateTrack(),
                store: store,
                syncManager: syncManager,
                onSelectNextLevel: { nextLevel in
                    activeRemoteSlot = .campaign(nextLevel)
                },
                onDismiss: {
                    activeRemoteSlot = nil
                }
            )
            .environment(\.locale, store.language.resolvedLocale)
            .preferredColorScheme(store.theme == .dark ? .dark : .light)
        }
        .onAppear {
            attachIdleRemoteHandler()
        }
    }

    @ToolbarContentBuilder
    private var leadingTitleToolbarItem: some ToolbarContent {
        let label = Text("Hairpin")
            .font(.system(size: 22, weight: .heavy, design: .rounded))
            .foregroundStyle(palette.primaryText)
            .fixedSize(horizontal: true, vertical: false)
        if #available(iOS 26.0, *) {
            ToolbarItem(placement: .topBarLeading) {
                label
            }
            .sharedBackgroundVisibility(.hidden)
        } else {
            ToolbarItem(placement: .topBarLeading) {
                label
            }
        }
    }

    // MARK: - Two Mode Cards (Button + Icon)

    private var modeCardsGrid: some View {
        HStack(spacing: 12) {
            modeCard(
                systemImage: "applewatch",
                titleKey: "mode_watch_play_title",
                subtitleKey: "mode_watch_play_sub",
                isPrimary: false,
                action: handleOpenOnWatchTap
            )

            modeCard(
                systemImage: "gamecontroller",
                titleKey: "mode_remote_play_title",
                subtitleKey: "mode_remote_play_sub",
                isPrimary: true
            ) {
                activeRemoteSlot = .campaign(store.campaignProgress.continueLevelNumber)
            }
        }
    }

    private func modeCard(
        systemImage: String,
        titleKey: LocalizedStringKey,
        subtitleKey: LocalizedStringKey,
        isPrimary: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(.ultraThinMaterial)
                        .frame(width: 44, height: 44)
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .stroke(isPrimary ? palette.accentCyan : palette.primaryText.opacity(0.24), lineWidth: 1.5)
                        )
                    Image(systemName: systemImage)
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(isPrimary ? palette.accentCyan : palette.primaryText)
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text(titleKey)
                        .font(.system(size: 16, weight: .heavy, design: .rounded))
                        .foregroundStyle(palette.primaryText)
                        .lineLimit(1)
                    Text(subtitleKey)
                        .font(.system(size: 11, weight: .medium, design: .rounded))
                        .foregroundStyle(palette.secondaryText)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity, minHeight: 132, alignment: .topLeading)
            .background(palette.cardBg, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(isPrimary ? palette.accentCyan.opacity(0.55) : palette.cardStroke, lineWidth: 1.2)
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Watch Launch & Remote Handshake

    private var statusTint: Color {
        syncManager.isReachable ? palette.accentGreen : palette.secondaryText
    }

    private func attachIdleRemoteHandler() {
        syncManager.setIdleRemoteCommandHandler { command in
            guard activeRemoteSlot == nil else { return }
            switch command {
            case .watchReady:
                activeRemoteSlot = .campaign(store.campaignProgress.continueLevelNumber)
            case .startCountdown(let slotID):
                activeRemoteSlot = TrackSlot.from(slotID: slotID) ?? .campaign(store.campaignProgress.continueLevelNumber)
            default:
                break
            }
        }
    }

    private func handleOpenOnWatchTap() {
        if !syncManager.isPaired || !syncManager.isWatchAppInstalled {
            if let url = URL(string: "itms-watchs://") {
                openURL(url) { accepted in
                    if !accepted {
                        showTransientHint("open_on_watch_install_hint")
                    }
                }
            }
        } else if syncManager.isReachable {
            syncManager.push(store.makeSyncPayload())
            let targetSlot = TrackSlot.campaign(store.campaignProgress.continueLevelNumber)
            syncManager.sendRemoteCommand(.launchStandalone(slotID: targetSlot.id))
            showTransientHint("open_on_watch_ping_sent")
        } else {
            syncManager.push(store.makeSyncPayload())
            showTransientHint("open_on_watch_standby_hint")
        }
    }

    private func showTransientHint(_ key: LocalizedStringKey) {
        hintClearTask?.cancel()
        withAnimation(.easeInOut(duration: 0.2)) {
            watchActionHintKey = key
        }
        hintClearTask = Task {
            try? await Task.sleep(for: .seconds(3.5))
            guard !Task.isCancelled else { return }
            await MainActor.run {
                withAnimation(.easeInOut(duration: 0.2)) {
                    watchActionHintKey = nil
                }
            }
        }
    }
}
