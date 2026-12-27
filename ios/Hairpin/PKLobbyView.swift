import HairpinKit
import SwiftUI
import UIKit

/// Unified LAN + Relay 1v1 PK lobby (zero Game Center login requirement).
struct PKLobbyView: View {
    private enum Screen {
        case menu
        case create
        case join
    }

    let store: CompanionStore
    let initialJoinCode: String?

    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase

    @State private var matchManager = PKMatchManager()
    @State private var screen: Screen
    @State private var hostRoomCode: String = PKRoomCode.generate()
    @State private var joinRoomCode: String
    @State private var selectedWinMode: PKWinMode = .driftScore30s
    @State private var selectedScoreSlot: TrackSlot
    @State private var selectedTimeTrialSlot: TrackSlot = .campaign(1)
    @State private var didCopyInvite: Bool = false
    @State private var showStageConfigSheet: Bool = false
    @State private var showVersionMismatchAlert: Bool = false
    @State private var showEditNameAlert: Bool = false
    @State private var draftNickname: String = ""
    @State private var activePKMatch: PKMatchLaunchConfig?
    @State private var showDiagnostics = false

    private let scoreAttackSlots: [TrackSlot]
    private let timeTrialSlots: [TrackSlot]

    init(store: CompanionStore, initialJoinCode: String? = nil) {
        self.store = store
        self.initialJoinCode = initialJoinCode
        let scoreSlots = TrackSlot.scoreAttackSlots(for: .now)
        self.scoreAttackSlots = scoreSlots
        self.timeTrialSlots = (1...10).map(TrackSlot.campaign)
        self._selectedScoreSlot = State(initialValue: scoreSlots.first ?? .daily(DailySeed.forDate(.now)))
        if let code = initialJoinCode, PKRoomCode.isValid(code) {
            self._screen = State(initialValue: .join)
            self._joinRoomCode = State(initialValue: code)
        } else {
            self._screen = State(initialValue: .menu)
            self._joinRoomCode = State(initialValue: "")
        }
    }

    private var isDark: Bool { store.theme == .dark }
    private var palette: CompanionPalette { CompanionPalette(isDark: isDark) }

    private var activeStageSlot: TrackSlot {
        selectedWinMode == .driftScore30s ? selectedScoreSlot : selectedTimeTrialSlot
    }

    private var readyConfig: PKMatchLaunchConfig? {
        if case .lobbyReady(let config) = matchManager.phase {
            return config
        }
        return nil
    }

    private var displayedHostCode: String {
        !matchManager.activeRoomCode.isEmpty ? matchManager.activeRoomCode : hostRoomCode
    }

    private var navigationTitleText: String {
        if let config = readyConfig {
            return String(localized: "pk_ready_nav_title \(config.roomCode)")
        }
        switch screen {
        case .menu, .create:
            return String(localized: "pk_create_nav_title")
        case .join:
            return String(localized: "pk_join_nav_title")
        }
    }

    private var localAvatarInitial: String {
        PKPlayerAvatar.initial(of: matchManager.localDisplayName, fallback: "D")
    }

    private var showsBackChevron: Bool {
        screen != .menu && readyConfig == nil
    }

    var body: some View {
        ZStack {
            PhoneLiquidGlassBackdrop(isDark: isDark)

            VStack(spacing: 14) {
                if case .failed(let message) = matchManager.phase {
                    PKLobbyErrorBanner(message: message, isDark: isDark, palette: palette) {
                        retryAfterError()
                    }
                }

                if let config = readyConfig {
                    PKReadyRoomContent(
                        config: config,
                        localAvatarInitial: localAvatarInitial,
                        localDisplayName: matchManager.localDisplayName,
                        localPhoto: nil,
                        opponentPhoto: nil,
                        localControlMode: store.phoneControlMode,
                        currentRttMs: matchManager.currentRttMs,
                        isDark: isDark,
                        palette: palette,
                        onLaunchRace: {
                            matchManager.launchRaceFromLobby()
                        }
                    )
                } else if screen == .menu {
                    PKLocalIdentityCard(
                        displayName: matchManager.localDisplayName,
                        isDark: isDark,
                        palette: palette
                    ) {
                        draftNickname = matchManager.localDisplayName
                        showEditNameAlert = true
                    }
                    Spacer()
                    PhoneGlassPillButton(variant: .cyan, isDark: isDark) {
                        screen = .create
                        hostRoomCode = PKRoomCode.generate()
                        startHostRoom()
                    } label: {
                        Label("pk_mode_create_room", systemImage: "plus.circle")
                    }
                    PhoneGlassPillButton(variant: .ghost, isDark: isDark) {
                        screen = .join
                        matchManager.startBrowsingNearby()
                    } label: {
                        Label("pk_mode_join_room", systemImage: "link")
                    }
                    Spacer()
                } else if screen == .create {
                    createRoomContent
                } else {
                    joinRoomContent
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 12)
            .padding(.bottom, 22)
        }
        .navigationTitle(navigationTitleText)
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(showsBackChevron)
        .sheet(isPresented: $showDiagnostics) {
            PKDiagnostics(manager: matchManager)
        }
        .alert(Text("pk_edit_nickname"), isPresented: $showEditNameAlert) {
            TextField(String(localized: "pk_nickname_placeholder"), text: $draftNickname)
            Button("pk_save_nickname") {
                matchManager.updateLocalDisplayName(draftNickname)
            }
            Button("pk_cancel_waiting", role: .cancel) {}
        }
        .toolbar {
            if PKDiagnostics.isEnabled {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showDiagnostics = true
                    } label: {
                        Label("pk_diagnostics", systemImage: "waveform.path.ecg")
                    }
                }
            }
            if showsBackChevron {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        returnToMenu(reason: "back")
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(palette.primaryText)
                    }
                    .accessibilityLabel(Text("remote_back"))
                }
            }
        }
        .onAppear {
            OrientationLock.lock(.portrait)
            if screen == .join {
                matchManager.startBrowsingNearby()
                if PKRoomCode.isValid(joinRoomCode) {
                    startJoinRoom(code: joinRoomCode)
                }
            }
        }
        .onChange(of: initialJoinCode) { _, code in
            guard let code, PKRoomCode.isValid(code), activePKMatch == nil, readyConfig == nil else { return }
            matchManager.cancelOrLeaveMatch(sendForfeit: false, reason: "invite")
            screen = .join
            joinRoomCode = code
            matchManager.startBrowsingNearby()
            startJoinRoom(code: code)
        }
        .onChange(of: scenePhase) { _, phase in
            switch phase {
            case .background:
                matchManager.recordLifecycle("background")
            case .active:
                matchManager.recordLifecycle("foreground")
            default:
                break
            }
        }
        .onDisappear {
            if activePKMatch == nil {
                matchManager.stopBrowsingNearby()
                matchManager.cancelOrLeaveMatch(sendForfeit: false, reason: "leave lobby")
            }
        }
        .onChange(of: matchManager.phase) { _, newPhase in
            switch newPhase {
            case .readyToRace(let config):
                matchManager.stopBrowsingNearby()
                activePKMatch = config
            case .versionMismatch:
                showVersionMismatchAlert = true
            default:
                break
            }
        }
        .sheet(isPresented: $showStageConfigSheet) {
            PKStageConfigSheet(
                selectedWinMode: $selectedWinMode,
                selectedScoreSlot: $selectedScoreSlot,
                selectedTimeTrialSlot: $selectedTimeTrialSlot,
                scoreAttackSlots: scoreAttackSlots,
                timeTrialSlots: timeTrialSlots,
                isDark: isDark,
                palette: palette,
                onApply: {
                    if screen == .create, readyConfig == nil, activePKMatch == nil {
                        startHostRoom()
                    }
                }
            )
            .preferredColorScheme(isDark ? .dark : .light)
        }
        .alert(Text("pk_version_mismatch_title"), isPresented: $showVersionMismatchAlert) {
            Button("pk_version_mismatch_ok", role: .cancel) {
                matchManager.resetErrorState()
            }
        } message: {
            Text("pk_version_mismatch_msg")
        }
        .fullScreenCover(item: $activePKMatch) { config in
            PKRaceView(
                initialConfig: config,
                matchManager: matchManager,
                store: store,
                onExit: {
                    activePKMatch = nil
                    matchManager.cancelOrLeaveMatch(sendForfeit: true, reason: "exit race")
                    dismiss()
                }
            )
            .environment(\.locale, store.language.resolvedLocale)
            .preferredColorScheme(isDark ? .dark : .light)
        }
    }

    private var createRoomContent: some View {
        VStack(spacing: 14) {
            PhoneGlassCard(isDark: isDark, cornerRadius: 22, padding: 16) {
                VStack(spacing: 14) {
                    HStack(spacing: 8) {
                        Text("pk_room_code_label")
                            .font(.system(size: 13, weight: .heavy, design: .rounded))
                            .foregroundStyle(palette.secondaryText)

                        Spacer()

                        HStack(spacing: 8) {
                            PKRoomCardIconButton(
                                isDark: isDark,
                                palette: palette,
                                systemName: "arrow.clockwise",
                                labelKey: "pk_regenerate_code",
                                isAccent: false
                            ) {
                                hostRoomCode = PKRoomCode.generate()
                                didCopyInvite = false
                                startHostRoom()
                            }

                            PKRoomCardIconButton(
                                isDark: isDark,
                                palette: palette,
                                systemName: didCopyInvite ? "checkmark" : "doc.on.doc",
                                labelKey: didCopyInvite ? "pk_copied_short" : "pk_copy_short",
                                isAccent: false
                            ) {
                                copyInviteToClipboard()
                            }
                            .disabled(!matchManager.isSearching)
                            .opacity(matchManager.isSearching ? 1 : 0.45)

                            if let shareURL = PKRoomCode.deepLinkURL(for: displayedHostCode) {
                                ShareLink(
                                    item: shareURL,
                                    subject: Text("pk_share_subject"),
                                    message: Text(shareMessageText)
                                ) {
                                    Image(systemName: "square.and.arrow.up")
                                        .font(.system(size: 14, weight: .bold))
                                        .foregroundStyle(palette.accentCyan)
                                        .frame(width: 34, height: 34)
                                        .background(palette.accentCyan.opacity(isDark ? 0.20 : 0.14), in: Circle())
                                        .overlay(Circle().stroke(palette.accentCyan.opacity(0.55), lineWidth: 1))
                                }
                                .accessibilityLabel(Text("pk_share_link"))
                                .disabled(!matchManager.isSearching)
                                .opacity(matchManager.isSearching ? 1 : 0.45)
                            }
                        }
                    }

                    PKRoomCodeDigitsRow(
                        code: displayedHostCode,
                        activeIndex: nil,
                        isDark: isDark,
                        palette: palette
                    )
                }
                .frame(maxWidth: .infinity)
            }

            PKStageSummaryCard(
                winMode: selectedWinMode,
                stageSlot: activeStageSlot,
                isLocked: false,
                isDark: isDark,
                palette: palette,
                onTapChange: {
                    showStageConfigSheet = true
                }
            )

            if matchManager.isMatching {
                PKPlayerSlotRow(
                    avatarText: localAvatarInitial,
                    avatarPhoto: nil,
                    avatarTint: palette.accentGold,
                    isDimmed: false,
                    title: matchManager.localDisplayName,
                    hostBadge: String(localized: "pk_host_badge"),
                    selfBadge: String(localized: "pk_slot_you"),
                    subtitle: String(localized: "pk_host_controls_stage"),
                    trailing: .pulseDot(palette.accentGreen),
                    isDark: isDark,
                    palette: palette
                )

                PKPlayerSlotRow(
                    avatarText: "?",
                    avatarTint: palette.secondaryText,
                    isDimmed: true,
                    title: waitingSlotTitle,
                    subtitle: nil,
                    trailing: .spinner,
                    isDark: isDark,
                    palette: palette
                )
            }
            Spacer(minLength: 8)
            if matchManager.isMatching {
                PKCancelWaitingButton(isDark: isDark) {
                    returnToMenu(reason: "cancel waiting")
                }
            }
        }
    }

    private var waitingSlotTitle: String {
        if matchManager.phase == .connecting { return String(localized: "pk_connecting") }
        if case .handshaking(let opponent) = matchManager.phase {
            return opponent.isEmpty
                ? String(localized: "pk_connecting")
                : String(localized: "pk_handshaking_with \(opponent)")
        }
        return String(localized: "pk_slot_waiting_opponent")
    }

    private var joinRoomContent: some View {
        let isSearchingJoin = matchManager.isMatching
        return VStack(spacing: 14) {
            if !matchManager.nearbyRooms.isEmpty && !isSearchingJoin {
                PKNearbyRoomsCard(
                    rooms: matchManager.nearbyRooms,
                    isDark: isDark,
                    palette: palette
                ) { room in
                    joinRoomCode = room.roomCode
                    matchManager.joinNearbyRoom(
                        room,
                        winMode: selectedWinMode,
                        stageSlot: activeStageSlot,
                        localControlMode: store.phoneControlMode
                    )
                }
            }

            PhoneGlassCard(isDark: isDark, cornerRadius: 22, padding: 18) {
                VStack(spacing: 12) {
                    Text("pk_enter_code_label")
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(palette.secondaryText)

                    PKRoomCodeDigitsRow(
                        code: joinRoomCode,
                        activeIndex: isSearchingJoin ? nil : min(joinRoomCode.count, PKRoomCode.digitCount - 1),
                        isDark: isDark,
                        palette: palette
                    )

                    if isSearchingJoin {
                        HStack(spacing: 6) {
                            ProgressView().controlSize(.small).tint(palette.accentCyan)
                            Text(matchManager.isSearching ? String(localized: "pk_joining_room \(joinRoomCode)") : waitingSlotTitle)
                                .font(.system(size: 12, weight: .semibold, design: .rounded))
                                .foregroundStyle(palette.accentCyan)
                        }
                    } else {
                        Text("pk_auto_join_hint")
                            .font(.system(size: 12, weight: .medium, design: .rounded))
                            .foregroundStyle(palette.secondaryText)
                    }
                }
                .frame(maxWidth: .infinity)
            }

            if isSearchingJoin {
                PKCancelWaitingButton(isDark: isDark) {
                    cancelJoinWaiting()
                }
            }

            Spacer(minLength: 4)

            PKGlassNumericKeypad(
                isDark: isDark,
                isDisabled: isSearchingJoin,
                palette: palette,
                onDigit: handleJoinDigit,
                onBackspace: handleJoinBackspace
            )
        }
    }

    // MARK: - Actions & Matchmaking Lifecycle

    private func retryAfterError() {
        matchManager.resetErrorState()
        if screen == .create {
            startHostRoom()
        } else {
            startJoinRoom(code: joinRoomCode)
        }
    }

    private func startHostRoom() {
        matchManager.startHostRoom(
            roomCode: hostRoomCode,
            winMode: selectedWinMode,
            stageSlot: activeStageSlot,
            localControlMode: store.phoneControlMode
        )
    }

    private func startJoinRoom(code: String) {
        guard PKRoomCode.isValid(code) else { return }
        matchManager.joinByRoomCode(
            code,
            winMode: selectedWinMode,
            stageSlot: activeStageSlot,
            localControlMode: store.phoneControlMode
        )
    }

    private func returnToMenu(reason: String) {
        matchManager.stopBrowsingNearby()
        matchManager.cancelOrLeaveMatch(sendForfeit: false, reason: reason)
        joinRoomCode = ""
        screen = .menu
    }

    private func cancelJoinWaiting() {
        matchManager.cancelOrLeaveMatch(sendForfeit: false, reason: "cancel waiting")
        joinRoomCode = ""
    }

    private func handleJoinDigit(_ digit: String) {
        guard joinRoomCode.count < PKRoomCode.digitCount else { return }
        joinRoomCode.append(digit)
        if joinRoomCode.count == PKRoomCode.digitCount {
            startJoinRoom(code: joinRoomCode)
        }
    }

    private func handleJoinBackspace() {
        guard !joinRoomCode.isEmpty else { return }
        matchManager.resetErrorState()
        joinRoomCode.removeLast()
    }

    private var shareMessageText: String {
        let code = displayedHostCode
        let link = PKRoomCode.deepLinkURL(for: code)?.absoluteString ?? "hairpin://pk/\(code)"
        return String(localized: "pk_invite_clipboard_text \(code) \(link)")
    }

    private func copyInviteToClipboard() {
        UIPasteboard.general.string = shareMessageText
        didCopyInvite = true
        Task {
            try? await Task.sleep(for: .seconds(2.0))
            didCopyInvite = false
        }
    }
}
