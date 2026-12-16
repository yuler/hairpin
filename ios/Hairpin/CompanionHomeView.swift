import HairpinKit
import SwiftUI

private struct RaceLaunchRequest: Identifiable, Equatable {
    let slot: TrackSlot
    let inputSource: InputSource

    var id: String { "\(slot.id)-\(inputSource.rawValue)" }
}

/// iPhone Home screen supporting full Watch-free play and paired Apple Watch entries:
/// - Top Hero Primary Card: Play on iPhone (with active Touch / Tilt mode capsule)
/// - Paired Watch: side-by-side Run on Watch + Watch Remote secondary row
/// - Unpaired Watch: subtle non-blocking soft hint banner
/// - Track & Campaign lists with per-`InputSource` independent PB filter.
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
    @State private var selectedPBSource: InputSource
    @State private var showSettings: Bool = false
    @State private var watchActionHintKey: LocalizedStringKey?
    @State private var hintClearTask: Task<Void, Never>?
    @State private var activeRace: RaceLaunchRequest?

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
        self._selectedPBSource = State(initialValue: InputSource.phoneNative(mode: store.phoneControlMode))
    }

    private var palette: CompanionPalette { CompanionPalette(isDark: store.theme == .dark) }

    private var activePhoneInputSource: InputSource {
        InputSource.phoneNative(mode: store.phoneControlMode)
    }

    private var defaultLaunchSlot: TrackSlot {
        if selectedTab == .scoreAttack, let first = slots.first {
            return first
        }
        return .campaign(store.campaignProgress.continueLevelNumber)
    }

    private var availablePBSources: [InputSource] {
        var sources: [InputSource] = [.phoneTouch, .phoneTilt]
        let hasRemoteRecord = !store.remoteBestRecords.isEmpty
            || store.campaignProgress.records.values.contains(where: { $0.bestTime(for: .watchRemote) != nil })
        if syncManager.isPaired || hasRemoteRecord {
            sources.append(.watchRemote)
        }
        return sources
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    phonePlayHeroCard

                    if syncManager.isPaired {
                        watchSecondaryCardsRow
                    } else {
                        unpairedWatchSoftHint
                    }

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

                    pbSourceFilterBar

                    if selectedTab == .campaign {
                        CompanionCampaignSection(
                            progress: store.campaignProgress,
                            selectedInputSource: selectedPBSource,
                            isWatchPaired: syncManager.isPaired,
                            palette: palette,
                            onStartLevel: { levelNum, source in
                                activeRace = RaceLaunchRequest(slot: .campaign(levelNum), inputSource: source)
                            }
                        )
                    } else {
                        CompanionTracksSection(
                            slots: slots,
                            tracks: tracks,
                            personalBests: store.personalBests,
                            selectedInputSource: selectedPBSource,
                            isWatchPaired: syncManager.isPaired,
                            palette: palette,
                            onStartTrack: { slot, source in
                                activeRace = RaceLaunchRequest(slot: slot, inputSource: source)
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
                if syncManager.isPaired {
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
        .fullScreenCover(item: $activeRace) { request in
            RemoteRaceView(
                slot: request.slot,
                track: tracks[request.slot.id] ?? request.slot.generateTrack(),
                store: store,
                syncManager: syncManager,
                initialInputSource: request.inputSource,
                onSelectNextLevel: { nextLevel in
                    let nextSource = request.inputSource.isPhoneNative
                        ? activePhoneInputSource
                        : request.inputSource
                    activeRace = RaceLaunchRequest(slot: .campaign(nextLevel), inputSource: nextSource)
                },
                onDismiss: {
                    activeRace = nil
                }
            )
            .environment(\.locale, store.language.resolvedLocale)
            .preferredColorScheme(store.theme == .dark ? .dark : .light)
        }
        .onChange(of: store.phoneControlMode) { _, newMode in
            if selectedPBSource.isPhoneNative {
                selectedPBSource = InputSource.phoneNative(mode: newMode)
            }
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

    // MARK: - Top Hero Card & Watch Entries

    private var phonePlayHeroCard: some View {
        let modeAccent = store.phoneControlMode == .tilt ? palette.accentGold : palette.accentCyan

        return Button {
            activeRace = RaceLaunchRequest(slot: defaultLaunchSlot, inputSource: activePhoneInputSource)
        } label: {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(modeAccent.opacity(0.16))
                        .frame(width: 52, height: 52)
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .stroke(modeAccent.opacity(0.65), lineWidth: 1.5)
                        )
                    Image(systemName: "iphone.landscape")
                        .font(.system(size: 22, weight: .bold))
                        .foregroundStyle(modeAccent)
                }

                VStack(alignment: .leading, spacing: 5) {
                    HStack(spacing: 7) {
                        Text("home_phone_play_title")
                            .font(.system(size: 18, weight: .heavy, design: .rounded))
                            .foregroundStyle(palette.primaryText)
                            .lineLimit(1)

                        HStack(spacing: 4) {
                            Image(systemName: activePhoneInputSource.iconName)
                                .font(.system(size: 10, weight: .bold))
                            Text(activePhoneInputSource.badgeTitleKey)
                                .font(.system(size: 10.5, weight: .heavy, design: .rounded))
                        }
                        .foregroundStyle(modeAccent)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(modeAccent.opacity(0.16), in: Capsule())
                        .overlay(Capsule().stroke(modeAccent.opacity(0.45), lineWidth: 1))
                    }

                    Text("home_phone_play_sub")
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundStyle(palette.secondaryText)
                        .lineLimit(2)
                }

                Spacer(minLength: 6)

                Image(systemName: "play.fill")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(.black)
                    .frame(width: 40, height: 40)
                    .background(modeAccent, in: Circle())
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(palette.cardBg, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(modeAccent.opacity(0.55), lineWidth: 1.3)
            )
        }
        .buttonStyle(.plain)
    }

    private var watchSecondaryCardsRow: some View {
        HStack(spacing: 12) {
            secondaryModeCard(
                systemImage: "applewatch",
                titleKey: "mode_watch_play_title",
                subtitleKey: "mode_watch_play_sub",
                tint: palette.primaryText,
                action: handleOpenOnWatchTap
            )

            secondaryModeCard(
                systemImage: "gamecontroller",
                titleKey: "mode_remote_play_title",
                subtitleKey: "mode_remote_play_sub",
                tint: palette.accentGreen
            ) {
                activeRace = RaceLaunchRequest(slot: defaultLaunchSlot, inputSource: .watchRemote)
            }
        }
    }

    private func secondaryModeCard(
        systemImage: String,
        titleKey: LocalizedStringKey,
        subtitleKey: LocalizedStringKey,
        tint: Color,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .fill(tint.opacity(0.12))
                        .frame(width: 36, height: 36)
                    Image(systemName: systemImage)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(tint)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(titleKey)
                        .font(.system(size: 14, weight: .heavy, design: .rounded))
                        .foregroundStyle(palette.primaryText)
                        .lineLimit(1)
                    Text(subtitleKey)
                        .font(.system(size: 10.5, weight: .medium, design: .rounded))
                        .foregroundStyle(palette.secondaryText)
                        .lineLimit(1)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(palette.cardBg, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(palette.cardStroke, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }

    private var unpairedWatchSoftHint: some View {
        HStack(spacing: 7) {
            Image(systemName: "applewatch")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(palette.secondaryText)
            Text("home_unpaired_watch_hint")
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .foregroundStyle(palette.secondaryText)
                .lineLimit(1)
                .minimumScaleFactor(0.85)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(palette.cardBg.opacity(0.75), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(palette.cardStroke, lineWidth: 1)
        )
    }

    // MARK: - Per-InputSource PB Filter

    private var pbSourceFilterBar: some View {
        HStack(spacing: 8) {
            Text("home_pb_source_label")
                .font(.system(size: 11, weight: .bold, design: .rounded))
                .foregroundStyle(palette.secondaryText)

            Spacer(minLength: 4)

            HStack(spacing: 6) {
                ForEach(availablePBSources, id: \.self) { source in
                    let isSelected = selectedPBSource == source
                    let tint = pbTint(for: source)
                    Button {
                        selectedPBSource = source
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: source.iconName)
                                .font(.system(size: 10, weight: .bold))
                            Text(source.badgeTitleKey)
                                .font(.system(size: 11, weight: .bold, design: .rounded))
                        }
                        .foregroundStyle(isSelected ? tint : palette.secondaryText)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5)
                        .background(
                            isSelected ? tint.opacity(0.16) : palette.cardBg,
                            in: Capsule()
                        )
                        .overlay(
                            Capsule().stroke(
                                isSelected ? tint.opacity(0.55) : palette.cardStroke,
                                lineWidth: 1
                            )
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func pbTint(for source: InputSource) -> Color {
        switch source {
        case .phoneTouch: palette.accentCyan
        case .phoneTilt: palette.accentGold
        case .watchRemote, .watchCrown, .watchRoll: palette.accentGreen
        }
    }

    // MARK: - Watch Launch & Remote Handshake

    private var statusTint: Color {
        syncManager.isReachable ? palette.accentGreen : palette.secondaryText
    }

    private func attachIdleRemoteHandler() {
        syncManager.setIdleRemoteCommandHandler { command in
            guard activeRace == nil else { return }
            switch command {
            case .watchReady:
                activeRace = RaceLaunchRequest(
                    slot: .campaign(store.campaignProgress.continueLevelNumber),
                    inputSource: .watchRemote
                )
            case .startCountdown(let slotID):
                let target = TrackSlot.from(slotID: slotID) ?? .campaign(store.campaignProgress.continueLevelNumber)
                activeRace = RaceLaunchRequest(slot: target, inputSource: .watchRemote)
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
