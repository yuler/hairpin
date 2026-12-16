import HairpinKit
import SwiftUI
import UIKit

/// Portrait lobby for Game Center 1v1 real-time PK: Create Room (4-digit code, win mode, stage,
/// copy/share invite) and Join Room (4-digit input, auto-filled from `hairpin://pk/<code>`).
struct PKLobbyView: View {
    private enum LobbyMode: String, CaseIterable {
        case create
        case join
    }

    let store: CompanionStore
    let initialJoinCode: String?

    @State private var matchManager = GameCenterMatchManager()
    @State private var lobbyMode: LobbyMode
    @State private var hostRoomCode: String = PKRoomCode.generate()
    @State private var joinRoomCode: String
    @State private var selectedWinMode: PKWinMode = .driftScore30s
    @State private var selectedScoreSlot: TrackSlot
    @State private var selectedTimeTrialSlot: TrackSlot = .campaign(1)
    @State private var didCopyInvite: Bool = false
    @State private var showVersionMismatchAlert: Bool = false
    @State private var activePKMatch: PKMatchLaunchConfig?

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
            self._lobbyMode = State(initialValue: .join)
            self._joinRoomCode = State(initialValue: code)
        } else {
            self._lobbyMode = State(initialValue: .create)
            self._joinRoomCode = State(initialValue: "")
        }
    }

    private var palette: CompanionPalette { CompanionPalette(isDark: store.theme == .dark) }

    private var activeStageSlot: TrackSlot {
        selectedWinMode == .driftScore30s ? selectedScoreSlot : selectedTimeTrialSlot
    }

    private var isBusyMatching: Bool {
        switch matchManager.phase {
        case .searching, .handshaking: return true
        default: return false
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                // Status & control cards live in PKLobbyComponents.swift.
                PKGameCenterStatusCard(authState: matchManager.authState, palette: palette) {
                    matchManager.authenticateIfNeeded()
                }
                PKLocalControlsNoticeCard(
                    selectedMode: store.phoneControlMode,
                    palette: palette,
                    onSelectMode: { store.setPhoneControlMode($0) }
                )

                Picker("pk_lobby_mode_picker", selection: $lobbyMode) {
                    Text("pk_mode_create_room").tag(LobbyMode.create)
                    Text("pk_mode_join_room").tag(LobbyMode.join)
                }
                .pickerStyle(.segmented)
                .disabled(isBusyMatching)

                if lobbyMode == .create {
                    createRoomSection
                } else {
                    joinRoomSection
                }

                PKMatchStatusBanner(phase: matchManager.phase, palette: palette)
            }
            .padding(.horizontal, 16)
            .padding(.top, 10)
            .padding(.bottom, 32)
        }
        .background(palette.bgColor.ignoresSafeArea())
        .navigationTitle(Text("pk_lobby_nav_title"))
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            OrientationLock.lock(.portrait)
            matchManager.authenticateIfNeeded()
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
                }
            )
            .environment(\.locale, store.language.resolvedLocale)
            .preferredColorScheme(store.theme == .dark ? .dark : .light)
        }
    }

    // MARK: - Create Room

    private var createRoomSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            // Room code card
            VStack(spacing: 12) {
                HStack {
                    Text("pk_room_code_label")
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(palette.secondaryText)
                    Spacer()
                    if !isBusyMatching {
                        Button {
                            hostRoomCode = PKRoomCode.generate()
                            didCopyInvite = false
                        } label: {
                            Label("pk_regenerate_code", systemImage: "arrow.clockwise")
                                .font(.system(size: 11.5, weight: .bold, design: .rounded))
                                .foregroundStyle(palette.accentCyan)
                        }
                        .buttonStyle(.plain)
                    }
                }

                Text(hostRoomCode)
                    .font(.system(size: 42, weight: .black, design: .monospaced))
                    .tracking(10)
                    .foregroundStyle(palette.primaryText)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)

                HStack(spacing: 10) {
                    Button {
                        copyInviteToClipboard()
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: didCopyInvite ? "checkmark" : "doc.on.doc")
                                .font(.system(size: 12, weight: .bold))
                            Text(didCopyInvite ? "pk_copied_invite" : "pk_copy_invite")
                                .font(.system(size: 12, weight: .bold, design: .rounded))
                                .lineLimit(1)
                                .minimumScaleFactor(0.85)
                        }
                        .foregroundStyle(didCopyInvite ? palette.accentGreen : palette.primaryText)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .frame(maxWidth: .infinity)
                        .background(palette.bgColor.opacity(0.65), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .stroke(didCopyInvite ? palette.accentGreen.opacity(0.6) : palette.cardStroke, lineWidth: 1)
                        )
                    }
                    .buttonStyle(.plain)

                    if let shareURL = PKRoomCode.deepLinkURL(for: hostRoomCode) {
                        ShareLink(
                            item: shareURL,
                            subject: Text("pk_share_subject"),
                            message: Text(shareMessageText)
                        ) {
                            HStack(spacing: 6) {
                                Image(systemName: "square.and.arrow.up")
                                    .font(.system(size: 12, weight: .bold))
                                Text("pk_share_link")
                                    .font(.system(size: 12, weight: .bold, design: .rounded))
                                    .lineLimit(1)
                            }
                            .foregroundStyle(palette.accentCyan)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 10)
                            .frame(maxWidth: .infinity)
                            .background(palette.accentCyan.opacity(0.14), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .stroke(palette.accentCyan.opacity(0.45), lineWidth: 1)
                            )
                        }
                    }
                }
            }
            .padding(15)
            .background(palette.cardBg, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(palette.cardStroke, lineWidth: 1))

            // Win mode & stage picker
            VStack(alignment: .leading, spacing: 12) {
                Text("pk_win_mode_label")
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundStyle(palette.secondaryText)

                Picker("pk_win_mode_label", selection: $selectedWinMode) {
                    Text("pk_win_mode_drift_30s").tag(PKWinMode.driftScore30s)
                    Text("pk_win_mode_time_trial").tag(PKWinMode.timeTrial)
                }
                .pickerStyle(.segmented)
                .disabled(isBusyMatching)

                Text("pk_stage_label")
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundStyle(palette.secondaryText)
                    .padding(.top, 2)

                let availableSlots = selectedWinMode == .driftScore30s ? scoreAttackSlots : timeTrialSlots
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(availableSlots, id: \.id) { slot in
                            let isSelected = activeStageSlot.id == slot.id
                            Button {
                                if selectedWinMode == .driftScore30s {
                                    selectedScoreSlot = slot
                                } else {
                                    selectedTimeTrialSlot = slot
                                }
                            } label: {
                                Text(slotDisplayName(slot))
                                    .font(.system(size: 12, weight: .bold, design: .rounded))
                                    .foregroundStyle(isSelected ? .black : palette.primaryText)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 8)
                                    .background(
                                        isSelected ? palette.accentCyan : palette.bgColor.opacity(0.65),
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
                            .disabled(isBusyMatching)
                        }
                    }
                }
            }
            .padding(15)
            .background(palette.cardBg, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(palette.cardStroke, lineWidth: 1))

            primaryMatchActionButton(
                titleKey: isBusyMatching ? "pk_cancel_waiting" : "pk_create_and_wait",
                isEnabled: isBusyMatching || matchManager.authState.isAuthenticated
            ) {
                if isBusyMatching {
                    matchManager.cancelOrLeaveMatch(sendForfeit: false)
                } else {
                    matchManager.startMatchmaking(
                        roomCode: hostRoomCode,
                        isHostIntent: true,
                        winMode: selectedWinMode,
                        stageSlot: activeStageSlot
                    )
                }
            }
        }
    }

    // MARK: - Join Room

    private var joinRoomSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 10) {
                Text("pk_enter_code_label")
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundStyle(palette.secondaryText)

                TextField("0000", text: $joinRoomCode)
                    .keyboardType(.numberPad)
                    .multilineTextAlignment(.center)
                    .font(.system(size: 36, weight: .black, design: .monospaced))
                    .foregroundStyle(palette.primaryText)
                    .padding(.vertical, 12)
                    .background(palette.bgColor.opacity(0.65), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .stroke(
                                PKRoomCode.isValid(joinRoomCode) ? palette.accentCyan.opacity(0.75) : palette.cardStroke,
                                lineWidth: 1.3
                            )
                    )
                    .disabled(isBusyMatching)
                    .onChange(of: joinRoomCode) { _, newValue in
                        let digits = String(newValue.filter(\.isNumber).prefix(PKRoomCode.digitCount))
                        if digits != newValue {
                            joinRoomCode = digits
                        }
                    }

                Text("pk_join_code_hint")
                    .font(.system(size: 11.5, weight: .medium, design: .rounded))
                    .foregroundStyle(palette.secondaryText)
            }
            .padding(15)
            .background(palette.cardBg, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(palette.cardStroke, lineWidth: 1))

            primaryMatchActionButton(
                titleKey: isBusyMatching ? "pk_cancel_waiting" : "pk_join_room_action",
                isEnabled: isBusyMatching || (PKRoomCode.isValid(joinRoomCode) && matchManager.authState.isAuthenticated)
            ) {
                if isBusyMatching {
                    matchManager.cancelOrLeaveMatch(sendForfeit: false)
                } else {
                    matchManager.startMatchmaking(
                        roomCode: joinRoomCode,
                        isHostIntent: false,
                        winMode: selectedWinMode,
                        stageSlot: activeStageSlot
                    )
                }
            }
        }
    }

    // MARK: - Helpers

    private func primaryMatchActionButton(
        titleKey: LocalizedStringKey,
        isEnabled: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Text(titleKey)
                .font(.system(size: 16, weight: .heavy, design: .rounded))
                .foregroundStyle(isBusyMatching ? .white : .black)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 15)
                .background(
                    isBusyMatching ? palette.accentRed : palette.accentCyan,
                    in: RoundedRectangle(cornerRadius: 16, style: .continuous)
                )
                .opacity(isEnabled ? 1.0 : 0.42)
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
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

    private func slotDisplayName(_ slot: TrackSlot) -> String {
        switch slot {
        case .daily(let seed):
            return "\(String(localized: "pk_stage_daily")) \(seed.shortTag)"
        case .curated(let stage):
            return stage.badgeTag
        case .campaign(let num):
            return "L\(num)"
        }
    }
}
