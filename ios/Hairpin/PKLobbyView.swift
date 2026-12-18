import GameKit
import HairpinKit
import SwiftUI
import UIKit

/// Game Center lobby. TestFlight reports live in PKDiagnostics.swift.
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
        if case .authenticated(let name) = matchManager.authState, let first = name.first {
            return String(first).uppercased()
        }
        return "Y"
    }

    var body: some View {
        ZStack {
            PhoneLiquidGlassBackdrop(isDark: isDark)

            VStack(spacing: 14) {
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
                } else if screen == .menu {
                    Spacer()
                    PhoneGlassPillButton(variant: .cyan, isDark: isDark) {
                        screen = .create
                        hostRoomCode = PKRoomCode.generate()
                        startHostRoom()
                    } label: {
                        Label("pk_mode_create_room", systemImage: "plus.circle")
                    }
                    .disabled(!matchManager.authState.isAuthenticated)
                    PhoneGlassPillButton(variant: .ghost, isDark: isDark) {
                        screen = .join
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
        .navigationBarBackButtonHidden(screen != .menu && initialJoinCode == nil && readyConfig == nil)
        .sheet(isPresented: $showDiagnostics) {
            PKDiagnostics(manager: matchManager)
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
            if screen != .menu && initialJoinCode == nil && readyConfig == nil {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        returnToMenu()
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
            resumePendingRequest()
        }
        .onChange(of: initialJoinCode) { _, code in
            guard let code, PKRoomCode.isValid(code), activePKMatch == nil, readyConfig == nil else { return }
            matchManager.cancelOrLeaveMatch(sendForfeit: false, reason: "invite")
            screen = .join
            joinRoomCode = code
            resumePendingRequest()
        }
        .onChange(of: matchManager.authState) { _, newState in
            if newState.isAuthenticated {
                resumePendingRequest()
            }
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
                matchManager.cancelOrLeaveMatch(sendForfeit: false, reason: "leave lobby")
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
                            roomCardIconButton(
                                systemName: "arrow.clockwise",
                                labelKey: "pk_regenerate_code",
                                isAccent: false
                            ) {
                                hostRoomCode = PKRoomCode.generate()
                                didCopyInvite = false
                                startHostRoom()
                            }

                            roomCardIconButton(
                                systemName: didCopyInvite ? "checkmark" : "doc.on.doc",
                                labelKey: didCopyInvite ? "pk_copied_short" : "pk_copy_short",
                                isAccent: false
                            ) {
                                copyInviteToClipboard()
                            }
                            .disabled(!matchManager.isSearching)
                            .opacity(matchManager.isSearching ? 1 : 0.45)

                            if let shareURL = PKRoomCode.deepLinkURL(for: hostRoomCode) {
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
                        code: hostRoomCode,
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
                    avatarTint: palette.accentGold,
                    isDimmed: false,
                    title: String(localized: "pk_slot_you"),
                    hostBadge: String(localized: "pk_host_badge"),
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
        }
    }

    private func roomCardIconButton(
        systemName: String,
        labelKey: LocalizedStringKey,
        isAccent: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(isAccent ? palette.accentCyan : palette.primaryText)
                .frame(width: 34, height: 34)
                .background(
                    isAccent
                        ? palette.accentCyan.opacity(isDark ? 0.20 : 0.14)
                        : (isDark ? Color.white.opacity(0.08) : Color.black.opacity(0.06)),
                    in: Circle()
                )
                .overlay(
                    Circle().stroke(
                        isAccent
                            ? palette.accentCyan.opacity(0.55)
                            : (isDark ? Color.white.opacity(0.16) : Color.black.opacity(0.10)),
                        lineWidth: 1
                    )
                )
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(labelKey))
    }

    private var waitingSlotTitle: String {
        if matchManager.phase == .connecting { return String(localized: "pk_connecting") }
        if case .handshaking(let opponent) = matchManager.phase {
            return String(localized: "pk_handshaking_with \(opponent)")
        }
        return String(localized: "pk_slot_waiting_opponent")
    }


    private var joinRoomContent: some View {
        let isSearchingJoin = matchManager.isMatching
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

            Spacer(minLength: 4)

            PKGlassNumericKeypad(
                isDark: isDark,
                isDisabled: isSearchingJoin || !matchManager.authState.isAuthenticated,
                palette: palette,
                onDigit: handleJoinDigit,
                onBackspace: handleJoinBackspace
            )
        }
    }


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
                        startJoinRoom(code: joinRoomCode)
                    }
                } label: {
                    Text("pk_retry_match")
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(palette.accentCyan)
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: - Actions & Matchmaking Lifecycle

    private func resumePendingRequest() {
        guard matchManager.authState.isAuthenticated, matchManager.phase == .idle else { return }
        if screen == .create {
            startHostRoom()
        } else if screen == .join, PKRoomCode.isValid(joinRoomCode) {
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

    private func returnToMenu() {
        matchManager.cancelOrLeaveMatch(sendForfeit: false, reason: "back")
        joinRoomCode = ""
        screen = .menu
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
