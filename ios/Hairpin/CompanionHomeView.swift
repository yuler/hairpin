import HairpinKit
import SwiftUI

struct CompanionHomeView: View {
    @Environment(\.openURL) private var openURL

    let store: CompanionStore
    let syncManager: PhoneSyncManager

    @State private var slots: [TrackSlot]
    @State private var tracks: [String: DailyTouge]
    @State private var showThemeTip: Bool = false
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
    private var bgColor: Color { palette.bgColor }
    private var cardBg: Color { palette.cardBg }
    private var cardStroke: Color { palette.cardStroke }
    private var primaryText: Color { palette.primaryText }
    private var secondaryText: Color { palette.secondaryText }
    private var accentCyan: Color { palette.accentCyan }
    private var accentGold: Color { palette.accentGold }
    private var accentGreen: Color { palette.accentGreen }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text("Hairpin")
                        .font(.system(size: 32, weight: .bold, design: .rounded))
                        .foregroundStyle(primaryText)
                        .frame(height: 38, alignment: .leading)
                        .padding(.top, 4)

                    watchStatusCard
                    settingsCard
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
                .padding(.horizontal, 16)
                .padding(.top, 6)
                .padding(.bottom, 32)
            }
            .background(bgColor.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
        }
        .tint(accentCyan)
        .fullScreenCover(item: $activeRemoteSlot, onDismiss: {
            attachIdleRemoteHandler()
        }) { slot in
            RemoteRaceView(
                slot: slot,
                track: tracks[slot.id] ?? slot.generateTrack(),
                store: store,
                syncManager: syncManager,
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

    private func attachIdleRemoteHandler() {
        syncManager.setRemoteHandlers(
            onPacket: nil,
            onCommand: { command in
                guard activeRemoteSlot == nil else { return }
                switch command {
                case .watchReady:
                    activeRemoteSlot = slots.first
                case .startCountdown(let slotID):
                    activeRemoteSlot = slots.first(where: { $0.id == slotID }) ?? slots.first
                default:
                    break
                }
            }
        )
    }

    // MARK: - Watch Connection Status & Smart Launch/Ping CTA

    private var watchStatusCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(statusTint.opacity(0.16))
                        .frame(width: 44, height: 44)
                    Image(systemName: "applewatch")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(statusTint)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(statusTitleKey)
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundStyle(primaryText)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                        .frame(height: 20, alignment: .leading)
                    Text(statusSubtitleKey)
                        .font(.system(size: 12, weight: .regular, design: .rounded))
                        .foregroundStyle(secondaryText)
                        .lineLimit(1)
                        .minimumScaleFactor(0.82)
                        .frame(height: 16, alignment: .leading)
                }

                Spacer(minLength: 8)

                Button {
                    syncManager.push(store.makeSyncPayload())
                } label: {
                    Image(systemName: "arrow.triangle.2.circlepath")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(accentCyan)
                        .frame(width: 34, height: 34)
                        .background(accentCyan.opacity(0.14), in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text("sync_now"))
            }

            Divider().overlay(cardStroke)

            Button {
                if let daily = slots.first {
                    activeRemoteSlot = daily
                }
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "gamecontroller.fill")
                        .font(.system(size: 14, weight: .semibold))
                    Text("remote_play_primary_cta")
                        .font(.system(size: 14, weight: .heavy, design: .rounded))
                        .lineLimit(1)
                }
                .foregroundStyle(Color.white)
                .frame(maxWidth: .infinity)
                .frame(height: 42)
                .background(accentCyan, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
            .buttonStyle(.plain)

            Button(action: handleOpenOnWatchTap) {
                HStack(spacing: 8) {
                    Image(systemName: watchCtaIconName)
                        .font(.system(size: 14, weight: .semibold))
                    Text("open_on_watch_cta")
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .lineLimit(1)
                }
                .foregroundStyle(accentCyan)
                .frame(maxWidth: .infinity)
                .frame(height: 40)
                .background(accentCyan.opacity(0.14), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(accentCyan.opacity(0.35), lineWidth: 1)
                )
            }
            .buttonStyle(.plain)

            if let watchActionHintKey {
                HStack(spacing: 6) {
                    Image(systemName: syncManager.isReachable ? "waveform.path" : "hand.raised.fingers.spread")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(syncManager.isReachable ? accentGreen : accentCyan)
                    Text(watchActionHintKey)
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundStyle(secondaryText)
                        .lineLimit(2)
                }
                .padding(.horizontal, 4)
                .transition(.opacity)
            }
        }
        .padding(14)
        .background(cardBg, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(cardStroke, lineWidth: 1)
        )
    }

    private var watchCtaIconName: String {
        if syncManager.isReachable { return "applewatch.radiowaves.left.and.right" }
        return "applewatch"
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
            if syncManager.sendPing() {
                showTransientHint("open_on_watch_ping_sent")
            } else {
                showTransientHint("open_on_watch_standby_hint")
            }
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

    private var statusTint: Color {
        if syncManager.isReachable { return accentGreen }
        if syncManager.isPaired && syncManager.isWatchAppInstalled { return accentCyan }
        return secondaryText
    }

    private var statusTitleKey: LocalizedStringKey {
        if syncManager.isReachable { return "watch_status_connected" }
        if syncManager.isPaired && syncManager.isWatchAppInstalled { return "watch_status_paired" }
        if syncManager.isPaired { return "watch_status_not_installed" }
        return "watch_status_unpaired"
    }

    private var statusSubtitleKey: LocalizedStringKey {
        if syncManager.isReachable { return "watch_status_connected_sub" }
        if syncManager.isPaired && syncManager.isWatchAppInstalled { return "watch_status_paired_sub" }
        if syncManager.isPaired { return "watch_status_not_installed_sub" }
        return "watch_status_unpaired_sub"
    }

    // MARK: - Synced Watch & Companion Settings

    private var settingsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text("section_watch_settings")
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundStyle(primaryText)
                    .lineLimit(1)
                    .frame(height: 22, alignment: .leading)
                Text("section_watch_settings_sub")
                    .font(.system(size: 12, weight: .regular, design: .rounded))
                    .foregroundStyle(secondaryText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .frame(height: 16, alignment: .leading)
            }

            // Theme: iPhone only, with `?` popover explaining Watch stays pure OLED dark
            HStack(spacing: 12) {
                HStack(spacing: 6) {
                    Text("settings_theme")
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .foregroundStyle(primaryText)
                        .lineLimit(1)

                    Button {
                        showThemeTip.toggle()
                    } label: {
                        Image(systemName: "questionmark.circle")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(secondaryText)
                            .frame(width: 22, height: 22)
                            .contentShape(Circle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Text("theme_iphone_only_a11y"))
                    .popover(isPresented: $showThemeTip, arrowEdge: .top) {
                        Text("theme_iphone_only_tip")
                            .font(.system(size: 12, weight: .medium, design: .rounded))
                            .foregroundStyle(primaryText)
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: 240, alignment: .leading)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 10)
                            .presentationCompactAdaptation(.popover)
                    }
                }

                Spacer(minLength: 8)

                inlineSegmented {
                    iconSegmentButton(
                        systemImage: "moon.fill",
                        labelKey: "theme_dark_full",
                        isSelected: store.theme == .dark,
                        accent: accentCyan
                    ) {
                        store.setTheme(.dark)
                        syncManager.push(store.makeSyncPayload())
                    }
                    iconSegmentButton(
                        systemImage: "sun.max.fill",
                        labelKey: "theme_light_full",
                        isSelected: store.theme == .light,
                        accent: accentCyan
                    ) {
                        store.setTheme(.light)
                        syncManager.push(store.makeSyncPayload())
                    }
                }
            }
            .frame(height: 38)

            Divider().overlay(cardStroke)

            // Language: 1-line row (Label left, Globe + Flags right, fixed heights prevent vertical jump)
            settingRow(title: "settings_language") {
                inlineSegmented {
                    iconSegmentButton(
                        systemImage: "globe",
                        labelKey: "lang_system",
                        isSelected: store.language == .system,
                        accent: accentCyan
                    ) {
                        applyLanguage(.system)
                    }
                    flagSegmentButton(
                        flag: "🇨🇳",
                        labelKey: "lang_zh",
                        isSelected: store.language == .zhHans,
                        accent: accentCyan
                    ) {
                        applyLanguage(.zhHans)
                    }
                    flagSegmentButton(
                        flag: "🇺🇸",
                        labelKey: "lang_en",
                        isSelected: store.language == .en,
                        accent: accentCyan
                    ) {
                        applyLanguage(.en)
                    }
                }
            }

            Divider().overlay(cardStroke)

            // Control Mode: 1-line row (Label left, Crown + unified WristRollIcon right)
            settingRow(title: "settings_control") {
                inlineSegmented {
                    customIconTextSegmentButton(
                        title: "mode_crown_short",
                        isSelected: store.controlMode == .crown,
                        accent: accentCyan
                    ) {
                        Image(systemName: "digitalcrown.arrow.clockwise")
                            .font(.system(size: 12, weight: .semibold))
                            .frame(width: 14, height: 14)
                    } action: {
                        store.setControlMode(.crown)
                        syncManager.push(store.makeSyncPayload())
                    }

                    customIconTextSegmentButton(
                        title: "mode_roll_short",
                        isSelected: store.controlMode == .roll,
                        accent: accentGold
                    ) {
                        WristRollIcon(lineWidth: 1.8)
                            .frame(width: 14, height: 14)
                    } action: {
                        store.setControlMode(.roll)
                        syncManager.push(store.makeSyncPayload())
                    }
                }
            }
        }
        .padding(16)
        .background(cardBg, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(cardStroke, lineWidth: 1)
        )
    }

    private func applyLanguage(_ language: AppLanguage) {
        var transaction = Transaction()
        transaction.disablesAnimations = true
        withTransaction(transaction) {
            store.setLanguage(language)
        }
        syncManager.push(store.makeSyncPayload())
    }

    private func settingRow<Control: View>(
        title: LocalizedStringKey,
        @ViewBuilder control: () -> Control
    ) -> some View {
        HStack(spacing: 12) {
            Text(title)
                .font(.system(size: 14, weight: .semibold, design: .rounded))
                .foregroundStyle(primaryText)
                .lineLimit(1)

            Spacer(minLength: 8)

            control()
        }
        .frame(height: 38)
    }

    private func inlineSegmented<Content: View>(
        @ViewBuilder content: () -> Content
    ) -> some View {
        HStack(spacing: 3) {
            content()
        }
        .padding(3)
        .frame(height: 36)
        .background(bgColor.opacity(0.75), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .stroke(cardStroke, lineWidth: 1)
        )
    }

    private func iconSegmentButton(
        systemImage: String,
        labelKey: LocalizedStringKey,
        isSelected: Bool,
        accent: Color,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(isSelected ? accent : secondaryText)
                .frame(width: 38, height: 30)
                .background(
                    isSelected ? accent.opacity(0.16) : Color.clear,
                    in: RoundedRectangle(cornerRadius: 8, style: .continuous)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .stroke(isSelected ? accent.opacity(0.55) : Color.clear, lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(labelKey))
    }

    private func flagSegmentButton(
        flag: String,
        labelKey: LocalizedStringKey,
        isSelected: Bool,
        accent: Color,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Text(flag)
                .font(.system(size: 15))
                .frame(width: 38, height: 30)
                .background(
                    isSelected ? accent.opacity(0.16) : Color.clear,
                    in: RoundedRectangle(cornerRadius: 8, style: .continuous)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .stroke(isSelected ? accent.opacity(0.55) : Color.clear, lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(labelKey))
    }

    private func customIconTextSegmentButton<Icon: View>(
        title: LocalizedStringKey,
        isSelected: Bool,
        accent: Color,
        @ViewBuilder icon: () -> Icon,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 4) {
                icon()
                Text(title)
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .lineLimit(1)
            }
            .foregroundStyle(isSelected ? accent : secondaryText)
            .padding(.horizontal, 10)
            .frame(height: 30)
            .background(
                isSelected ? accent.opacity(0.16) : Color.clear,
                in: RoundedRectangle(cornerRadius: 8, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .stroke(isSelected ? accent.opacity(0.55) : Color.clear, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }

    // Tracks list & miniature previews moved to sibling file: CompanionTracksSection.swift
}
