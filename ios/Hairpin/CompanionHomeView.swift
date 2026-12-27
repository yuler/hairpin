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
    @Binding var pendingPKRoomCode: String?

    private enum HomeModeTab: String, CaseIterable {
        case campaign
        case scoreAttack
    }

    @State private var slots: [TrackSlot]
    @State private var tracks: [String: DailyTouge]
    @State private var selectedTab: HomeModeTab = .campaign
    @State private var selectedPBSource: InputSource
    @State private var showSettings: Bool = false
    @State private var showPKLobby: Bool = false
    @State private var initialPKJoinCode: String?
    @State private var watchActionHintKey: LocalizedStringKey?
    @State private var hintClearTask: Task<Void, Never>?
    @State private var activeRace: RaceLaunchRequest?

    init(
        store: CompanionStore,
        syncManager: PhoneSyncManager,
        pendingPKRoomCode: Binding<String?> = .constant(nil)
    ) {
        self.store = store
        self.syncManager = syncManager
        self._pendingPKRoomCode = pendingPKRoomCode
        let initialSlots = TrackSlot.allSlots(for: .now)
        let durationSecs = store.preferences.scoreAttackDurationSeconds
        var initialTracks: [String: DailyTouge] = [:]
        for slot in initialSlots {
            initialTracks[slot.id] = slot.generateTrack(durationSeconds: durationSecs)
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
                VStack(alignment: .leading, spacing: 14) {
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
                        .background(
                            store.theme == .dark ? AnyShapeStyle(Color.white.opacity(0.06)) : AnyShapeStyle(.ultraThinMaterial),
                            in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                        )
                        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(palette.cardStroke, lineWidth: 1))
                        .transition(.opacity)
                    }

                    Picker("home_mode_picker", selection: $selectedTab) {
                        Text("campaign_nav_title").tag(HomeModeTab.campaign)
                        Text("score_attack_nav_title").tag(HomeModeTab.scoreAttack)
                    }
                    .pickerStyle(.segmented)

                    // Per-InputSource PB filter bar lives in CompanionHomeComponents.swift.
                    HomePBSourceFilterBar(
                        sources: availablePBSources,
                        selectedSource: $selectedPBSource,
                        palette: palette
                    )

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
                            selectedDurationMinutes: store.scoreAttackDurationMinutes,
                            isWatchPaired: syncManager.isPaired,
                            palette: palette,
                            onSelectDurationMinutes: { mins in
                                store.setScoreAttackDurationMinutes(mins)
                                syncManager.push(store.makeSyncPayload())
                                regenerateScoreAttackTracks()
                            },
                            onStartTrack: { slot, source in
                                activeRace = RaceLaunchRequest(slot: slot, inputSource: source)
                            }
                        )
                    }

                    // Bottom ghost glass PK capsule button (Prototype 04 Row 01)
                    PhoneGlassPillButton(variant: .ghost, isDark: store.theme == .dark) {
                        initialPKJoinCode = nil
                        showPKLobby = true
                    } label: {
                        Image(systemName: "person.2.fill")
                            .font(.system(size: 13, weight: .semibold))
                        Text("pk_home_entry_title")
                    }
                    .padding(.top, 2)
                }
                .padding(.horizontal, 16)
                .padding(.top, 10)
                .padding(.bottom, 32)
            }
            .background(PhoneLiquidGlassBackdrop(isDark: store.theme == .dark))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                leadingTitleToolbarItem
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
            .navigationDestination(isPresented: $showPKLobby) {
                PKLobbyView(store: store, initialJoinCode: initialPKJoinCode)
            }
        }
        .tint(palette.accentCyan)
        .fullScreenCover(item: $activeRace) { request in
            RemoteRaceView(
                slot: request.slot,
                track: tracks[request.slot.id]
                    ?? request.slot.generateTrack(durationSeconds: store.preferences.scoreAttackDurationSeconds),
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
        .onChange(of: store.scoreAttackDurationMinutes) { _, _ in
            regenerateScoreAttackTracks()
        }
        .onAppear {
            attachIdleRemoteHandler()
            consumePendingPKRoomCode()
        }
        .onChange(of: pendingPKRoomCode) { _, _ in
            consumePendingPKRoomCode()
        }
    }

    private func regenerateScoreAttackTracks() {
        let durationSecs = store.preferences.scoreAttackDurationSeconds
        var updated = tracks
        for slot in slots {
            updated[slot.id] = slot.generateTrack(durationSeconds: durationSecs)
        }
        tracks = updated
    }

    private func consumePendingPKRoomCode() {
        guard let code = pendingPKRoomCode else { return }
        pendingPKRoomCode = nil
        initialPKJoinCode = code
        showPKLobby = true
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
        let isDark = store.theme == .dark

        return HStack(spacing: 12) {
            Button {
                activeRace = RaceLaunchRequest(slot: defaultLaunchSlot, inputSource: activePhoneInputSource)
            } label: {
                HStack(spacing: 12) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(modeAccent.opacity(0.16))
                            .frame(width: 44, height: 44)
                            .overlay(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .stroke(modeAccent.opacity(0.55), lineWidth: 1.2)
                            )
                        Image(systemName: "iphone.landscape")
                            .font(.system(size: 19, weight: .bold))
                            .foregroundStyle(modeAccent)
                    }

                    VStack(alignment: .leading, spacing: 3) {
                        Text("home_phone_play_title")
                            .font(.system(size: 17, weight: .heavy, design: .rounded))
                            .foregroundStyle(palette.primaryText)
                            .lineLimit(1)

                        Text("home_phone_play_sub")
                            .font(.system(size: 11.5, weight: .medium, design: .rounded))
                            .foregroundStyle(palette.secondaryText)
                            .lineLimit(2)
                    }

                    Spacer(minLength: 4)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            // Right tappable glass mode pill jumps directly to Settings (Prototype 04 Pin 1)
            Button {
                showSettings = true
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: activePhoneInputSource.iconName)
                        .font(.system(size: 10.5, weight: .bold))
                    Text(activePhoneInputSource.badgeTitleKey)
                        .font(.system(size: 11.5, weight: .bold, design: .rounded))
                }
                .foregroundStyle(modeAccent)
                .padding(.horizontal, 11)
                .padding(.vertical, 6)
                .background(modeAccent.opacity(0.15), in: Capsule())
                .overlay(Capsule().stroke(modeAccent.opacity(0.5), lineWidth: 1))
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text("settings_phone_control_mode"))
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            isDark ? AnyShapeStyle(Color.white.opacity(0.07)) : AnyShapeStyle(.ultraThinMaterial),
            in: RoundedRectangle(cornerRadius: 20, style: .continuous)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(modeAccent.opacity(0.45), lineWidth: 1.2)
        )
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
        let isDark = store.theme == .dark
        return Button(action: action) {
            VStack(alignment: .leading, spacing: 8) {
                ZStack {
                    RoundedRectangle(cornerRadius: 13, style: .continuous)
                        .fill(tint.opacity(0.13))
                        .frame(width: 44, height: 44)
                        .overlay(
                            RoundedRectangle(cornerRadius: 13, style: .continuous)
                                .stroke(tint.opacity(0.28), lineWidth: 1)
                        )
                    Image(systemName: systemImage)
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(tint)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(titleKey)
                        .font(.system(size: 14.5, weight: .heavy, design: .rounded))
                        .foregroundStyle(palette.primaryText)
                        .lineLimit(1)
                    Text(subtitleKey)
                        .font(.system(size: 11, weight: .medium, design: .rounded))
                        .foregroundStyle(palette.secondaryText)
                        .lineLimit(1)
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                isDark ? AnyShapeStyle(Color.white.opacity(0.06)) : AnyShapeStyle(.ultraThinMaterial),
                in: RoundedRectangle(cornerRadius: 20, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(isDark ? Color.white.opacity(0.14) : palette.cardStroke, lineWidth: 1)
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
