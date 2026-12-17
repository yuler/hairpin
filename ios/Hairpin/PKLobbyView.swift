import GameKit
import HairpinKit
import SwiftUI
import UIKit

/// Prototype 04 Row 06 1:1 Portrait Liquid Glass PK Lobby:
/// 3 dedicated screens: `pk-create` (好友 PK) → `pk-join` (加入房间) → `pk-ready` (房间 XXXX).
struct PKLobbyView: View {
    private enum Screen {
        case create
        case join
    }

    let store: CompanionStore
    let initialJoinCode: String?

    @Environment(\.dismiss) private var dismiss

    @State private var matchManager = GameCenterMatchManager()
    @State private var screen: Screen
    @State private var hostRoomCode: String = PKRoomCode.generate()
    @State private var joinRoomCode: String
    @State private var selectedWinMode: PKWinMode = .driftScore30s
    @State private var selectedScoreSlot: TrackSlot
    @State private var selectedTimeTrialSlot: TrackSlot = .campaign(1)
    @State private var didCopyInvite: Bool = false
    @State private var showStageConfigSheet: Bool = false
    @State private var showVersionMismatchAlert: Bool = false
    @State private var activePKMatch: PKMatchLaunchConfig?
    @State private var hasAutoStartedInitialSearch: Bool = false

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
            self._screen = State(initialValue: .create)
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

    private var navigationTitleText: String {
        if let config = readyConfig {
            return String(localized: "pk_ready_nav_title \(config.roomCode)")
        }
        switch screen {
        case .create:
            return String(localized: "pk_create_nav_title")
        case .join:
            return String(localized: "pk_join_nav_title")
        }
    }

    private var localAvatarInitial: String {
        if case .authenticated(let name) = matchManager.authState, let first = name.first {
            return String(first).uppercased()
        }
        return "Y"
    }

    var body: some View {
        ZStack {
            PhoneLiquidGlassBackdrop(isDark: isDark)

            VStack(spacing: 14) {
                // Only show Game Center / error banner when something needs attention
                if !matchManager.authState.isAuthenticated {
                    gcNoticeBanner
                } else if case .failed(let message) = matchManager.phase {
                    errorBanner(message: message)
                }

                if let config = readyConfig {
                    PKReadyRoomContent(
                        config: config,
                        localAvatarInitial: localAvatarInitial,
                        localControlMode: store.phoneControlMode,
                        currentRttMs: matchManager.currentRttMs,
                        isDark: isDark,
                        palette: palette,
                        onLaunchRace: {
                            matchManager.launchRaceFromLobby()
                        }
                    )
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
        .navigationBarBackButtonHidden(screen == .join && initialJoinCode == nil && readyConfig == nil)
        .toolbar {
            if screen == .join && initialJoinCode == nil && readyConfig == nil {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        returnToCreateRoom()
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
            matchManager.authenticateIfNeeded()
            triggerAutoMatchmakingIfAuthenticated()
        }
        .onChange(of: matchManager.authState) { _, newState in
            if newState.isAuthenticated {
                triggerAutoMatchmakingIfAuthenticated()
            }
        }
        .onDisappear {
            if activePKMatch == nil {
                matchManager.cancelOrLeaveMatch(sendForfeit: false)
            }
        }
        .onChange(of: matchManager.phase) { _, newPhase in
            switch newPhase {
            case .readyToRace(let config):
                activePKMatch = config
            case .versionMismatch:
                showVersionMismatchAlert = true
            default:
                break
            }
        }
        .sheet(isPresented: $showStageConfigSheet, onDismiss: {
            // Stage / mode / room-code edits made in the sheet (including swipe-to-dismiss
            // without tapping the confirm button) must re-host on the displayed code & stage.
            if screen == .create, readyConfig == nil, activePKMatch == nil {
                startHostRoom()
            }
        }) {
            PKStageConfigSheet(
                selectedWinMode: $selectedWinMode,
                selectedScoreSlot: $selectedScoreSlot,
                selectedTimeTrialSlot: $selectedTimeTrialSlot,
                scoreAttackSlots: scoreAttackSlots,
                timeTrialSlots: timeTrialSlots,
                palette: palette,
                onRegenerateCode: {
                    hostRoomCode = PKRoomCode.generate()
                    didCopyInvite = false
                },
                onApply: {
                    showStageConfigSheet = false
                    startHostRoom()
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
                    matchManager.cancelOrLeaveMatch(sendForfeit: true)
                    dismiss()
                }
            )
            .environment(\.locale, store.language.resolvedLocale)
            .preferredColorScheme(isDark ? .dark : .light)
        }
    }

    // MARK: - Screen 1: pk-create (好友 PK)

    private var createRoomContent: some View {
        VStack(spacing: 14) {
            PhoneGlassCard(isDark: isDark, cornerRadius: 22, padding: 18) {
                VStack(spacing: 14) {
                    Text("pk_room_code_label")
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(palette.secondaryText)

                    PKRoomCodeDigitsRow(
                        code: hostRoomCode,
                        activeIndex: nil,
                        isDark: isDark,
                        palette: palette
                    )

                    Button {
                        showStageConfigSheet = true
                    } label: {
                        HStack(spacing: 4) {
                            Text("\(pkSlotDisplayName(activeStageSlot)) · 1v1 · \(String(localized: "pk_collision_tag"))")
                                .font(.system(size: 12, weight: .medium, design: .rounded))
                                .foregroundStyle(palette.secondaryText)
                            Image(systemName: "chevron.down")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(palette.secondaryText.opacity(0.75))
                        }
                    }
                    .buttonStyle(.plain)
                }
                .frame(maxWidth: .infinity)
            }

            // Two-column glass capsule Copy & Share buttons outside the card
            HStack(spacing: 10) {
                PhoneGlassPillButton(variant: .ghost, isDark: isDark) {
                    copyInviteToClipboard()
                } label: {
                    Image(systemName: didCopyInvite ? "checkmark" : "doc.on.doc")
                        .font(.system(size: 13, weight: .semibold))
                    Text(didCopyInvite ? "pk_copied_short" : "pk_copy_short")
                }

                if let shareURL = PKRoomCode.deepLinkURL(for: hostRoomCode) {
                    ShareLink(
                        item: shareURL,
                        subject: Text("pk_share_subject"),
                        message: Text(shareMessageText)
                    ) {
                        HStack(spacing: 6) {
                            Image(systemName: "square.and.arrow.up")
                                .font(.system(size: 13, weight: .semibold))
                            Text("pk_share_link")
                        }
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundStyle(isDark ? Color(red: 0.45, green: 0.85, blue: 1.0) : Color(red: 0.02, green: 0.48, blue: 0.76))
                        .frame(maxWidth: .infinity)
                        .frame(height: 44)
                        .background(
                            Color(red: 0.22, green: 0.74, blue: 0.97).opacity(isDark ? 0.20 : 0.16),
                            in: Capsule()
                        )
                        .overlay(
                            Capsule().stroke(Color(red: 0.22, green: 0.74, blue: 0.97).opacity(0.65), lineWidth: 1.2)
                        )
                    }
                }
            }

            // Two player slot cards: Host + Waiting Opponent
            PKPlayerSlotRow(
                avatarText: localAvatarInitial,
                avatarTint: palette.accentGold,
                isDimmed: false,
                title: String(localized: "pk_slot_you_host"),
                subtitle: nil,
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

            Spacer(minLength: 8)

            // Bottom ghost glass capsule button to switch to pk-join
            PhoneGlassPillButton(variant: .ghost, isDark: isDark) {
                switchToJoinRoom()
            } label: {
                Image(systemName: "link")
                    .font(.system(size: 13, weight: .semibold))
                Text("pk_enter_code_to_join")
            }
        }
    }

    private var waitingSlotTitle: String {
        if case .handshaking(let opponent) = matchManager.phase {
            return String(localized: "pk_handshaking_with \(opponent)")
        }
        return String(localized: "pk_slot_waiting_opponent")
    }

    // MARK: - Screen 2: pk-join (加入房间)

    private var joinRoomContent: some View {
        let isSearchingJoin: Bool = {
            if case .searching = matchManager.phase { return true }
            if case .handshaking = matchManager.phase { return true }
            return false
        }()

        return VStack(spacing: 16) {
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
                            Text("pk_joining_room \(joinRoomCode)")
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

    // Screen 3 (`PKReadyRoomContent`) moved to sibling file: PKLobbyComponents.swift

    // MARK: - Inline Banners (only shown on GC unauthenticated or error)

    private var gcNoticeBanner: some View {
        PhoneGlassCard(isDark: isDark, cornerRadius: 16, accentStroke: palette.accentGold.opacity(0.5), padding: 12) {
            HStack(spacing: 10) {
                Circle()
                    .fill(palette.accentGold)
                    .frame(width: 8, height: 8)
                Text("pk_gc_signin_required")
                    .font(.system(size: 12.5, weight: .medium, design: .rounded))
                    .foregroundStyle(palette.primaryText)
                    .lineLimit(2)
                Spacer(minLength: 6)
                Button {
                    matchManager.authenticateIfNeeded()
                } label: {
                    Text("pk_gc_retry")
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(palette.accentCyan)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func errorBanner(message: String) -> some View {
        PhoneGlassCard(isDark: isDark, cornerRadius: 16, accentStroke: palette.accentRed.opacity(0.55), padding: 12) {
            HStack(spacing: 8) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundStyle(palette.accentRed)
                Text(message)
                    .font(.system(size: 12.5, weight: .medium, design: .rounded))
                    .foregroundStyle(palette.primaryText)
                    .lineLimit(2)
                Spacer()
                Button {
                    matchManager.resetErrorState()
                    if screen == .create {
                        startHostRoom()
                    } else {
                        joinRoomCode = ""
                    }
                } label: {
                    Text("pk_gc_retry")
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(palette.accentCyan)
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: - Actions & Matchmaking Lifecycle

    private func triggerAutoMatchmakingIfAuthenticated() {
        guard matchManager.authState.isAuthenticated, !hasAutoStartedInitialSearch else { return }
        hasAutoStartedInitialSearch = true
        if screen == .create {
            startHostRoom()
        } else if PKRoomCode.isValid(joinRoomCode) {
            startJoinRoom(code: joinRoomCode)
        }
    }

    private func startHostRoom() {
        guard matchManager.authState.isAuthenticated else { return }
        matchManager.startMatchmaking(
            roomCode: hostRoomCode,
            isHostIntent: true,
            winMode: selectedWinMode,
            stageSlot: activeStageSlot,
            localControlMode: store.phoneControlMode
        )
    }

    private func startJoinRoom(code: String) {
        guard PKRoomCode.isValid(code), matchManager.authState.isAuthenticated else { return }
        matchManager.startMatchmaking(
            roomCode: code,
            isHostIntent: false,
            winMode: selectedWinMode,
            stageSlot: activeStageSlot,
            localControlMode: store.phoneControlMode
        )
    }

    private func switchToJoinRoom() {
        matchManager.cancelOrLeaveMatch(sendForfeit: false)
        joinRoomCode = ""
        screen = .join
    }

    private func returnToCreateRoom() {
        matchManager.cancelOrLeaveMatch(sendForfeit: false)
        screen = .create
        startHostRoom()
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
        joinRoomCode.removeLast()
    }

    private var shareMessageText: String {
        let link = PKRoomCode.deepLinkURL(for: hostRoomCode)?.absoluteString ?? "hairpin://pk/\(hostRoomCode)"
        return String(localized: "pk_invite_clipboard_text \(hostRoomCode) \(link)")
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
