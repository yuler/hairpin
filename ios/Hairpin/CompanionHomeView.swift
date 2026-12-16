import HairpinKit
import SwiftUI

/// iPhone Home screen aligned 1:1 with `03-remote-control` B01a:
/// Liquid Glass Navigation Bar (Watch status + Settings) + 2 side-by-side Mode Cards + Track list.
struct CompanionHomeView: View {
    @Environment(\.openURL) private var openURL

    let store: CompanionStore
    let syncManager: PhoneSyncManager

    @State private var slots: [TrackSlot]
    @State private var tracks: [String: DailyTouge]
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
                .padding(.top, 10)
                .padding(.bottom, 32)
            }
            .background(palette.bgColor.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Text("Hairpin")
                        .font(.system(size: 24, weight: .heavy, design: .rounded))
                        .foregroundStyle(palette.primaryText)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    HStack(spacing: 8) {
                        PhoneGlassCapsule {
                            Circle()
                                .fill(statusTint)
                                .frame(width: 7, height: 7)
                            Text("Watch")
                                .font(.system(size: 11, weight: .bold, design: .rounded))
                                .foregroundStyle(palette.primaryText)
                        }

                        PhoneGlassCircleButton(
                            systemName: "gearshape.fill",
                            iconSize: 15,
                            diameter: 36,
                            accessibilityKey: "settings_nav_title"
                        ) {
                            showSettings = true
                        }
                    }
                }
            }
            .navigationDestination(isPresented: $showSettings) {
                CompanionSettingsView(store: store, syncManager: syncManager)
            }
        }
        .tint(palette.accentCyan)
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
                systemImage: "gamecontroller.fill",
                titleKey: "mode_remote_play_title",
                subtitleKey: "mode_remote_play_sub",
                isPrimary: true
            ) {
                if let daily = slots.first {
                    activeRemoteSlot = daily
                }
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
                    RoundedRectangle(cornerRadius: 13, style: .continuous)
                        .fill(isPrimary ? palette.accentCyan : palette.primaryText.opacity(0.08))
                        .frame(width: 44, height: 44)
                    Image(systemName: systemImage)
                        .font(.system(size: 20, weight: .bold))
                        .foregroundStyle(isPrimary ? Color.white : palette.primaryText)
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
            .background(
                isPrimary
                    ? LinearGradient(
                        colors: [palette.accentCyan.opacity(palette.isDark ? 0.24 : 0.14), palette.cardBg],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    : LinearGradient(colors: [palette.cardBg, palette.cardBg], startPoint: .top, endPoint: .bottom),
                in: RoundedRectangle(cornerRadius: 20, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(isPrimary ? palette.accentCyan.opacity(0.48) : palette.cardStroke, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Watch Launch & Remote Handshake

    private var statusTint: Color {
        if syncManager.isReachable { return palette.accentGreen }
        if syncManager.isPaired && syncManager.isWatchAppInstalled { return palette.accentCyan }
        return palette.secondaryText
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
}
