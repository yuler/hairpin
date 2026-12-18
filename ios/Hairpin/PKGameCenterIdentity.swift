import GameKit
import SwiftUI
import UIKit

// MARK: - Game Center Photos & Profile Dashboard

extension GameCenterMatchManager: GKGameCenterControllerDelegate {
    /// Marks the local player as signed in and loads their Game Center photo once.
    func markLocalPlayerAuthenticated() {
        let localPlayer = GKLocalPlayer.local
        authState = .authenticated(displayName: localPlayer.displayName)
        guard localPhoto == nil else { return }
        localPlayer.loadPhoto(for: .small) { [weak self] image, _ in
            guard let image else { return }
            Task { @MainActor [weak self] in
                self?.localPhoto = image
            }
        }
    }

    /// Loads the connected opponent's Game Center photo; ignored if the opponent changed meanwhile.
    func loadOpponentPhoto(remotePlayerID: String, from match: GKMatch?) {
        opponentPhoto = nil
        guard let player = match?.players.first(where: { $0.gamePlayerID == remotePlayerID }) else { return }
        player.loadPhoto(for: .small) { [weak self] image, _ in
            guard let image else { return }
            Task { @MainActor [weak self] in
                guard let self, self.opponentPlayerID == remotePlayerID else { return }
                self.opponentPhoto = image
            }
        }
    }

    func presentLocalPlayerProfile() {
        guard GKLocalPlayer.local.isAuthenticated, let root = topMostViewController() else { return }
        let dashboard = GKGameCenterViewController(state: .localPlayerProfile)
        dashboard.gameCenterDelegate = self
        root.present(dashboard, animated: true)
    }

    nonisolated func gameCenterViewControllerDidFinish(_ gameCenterViewController: GKGameCenterViewController) {
        Task { @MainActor [weak self] in
            guard let top = self?.topMostViewController(), top is GKGameCenterViewController else { return }
            top.dismiss(animated: true)
        }
    }
}

// MARK: - Avatar

/// Circular Game Center avatar; falls back to a tinted initial when no photo is available.
struct PKPlayerAvatar: View {
    let photo: UIImage?
    let initial: String
    let tint: Color
    var size: CGFloat = 40
    var isDimmed: Bool = false
    var secondaryText: Color = .secondary

    var body: some View {
        Group {
            if let photo {
                Image(uiImage: photo)
                    .resizable()
                    .scaledToFill()
            } else {
                Text(initial)
                    .font(.system(size: size * 0.4, weight: .black, design: .rounded))
                    .foregroundStyle(isDimmed ? secondaryText : tint)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(tint.opacity(isDimmed ? 0.10 : 0.18))
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .overlay(Circle().stroke(tint.opacity(isDimmed ? 0.25 : 0.55), lineWidth: size > 24 ? 1.2 : 1))
    }

    static func initial(of name: String?, fallback: String) -> String {
        name?.first.map { String($0).uppercased() } ?? fallback
    }
}

// MARK: - Identity Card (lobby menu)

/// Game Center identity card: signed-in profile (tap opens GC profile) or a sign-in prompt.
struct PKGameCenterIdentityCard: View {
    let authState: GameCenterMatchManager.AuthState
    let photo: UIImage?
    let isDark: Bool
    let palette: CompanionPalette
    let onSignIn: () -> Void
    let onOpenProfile: () -> Void

    var body: some View {
        if case .authenticated(let name) = authState {
            Button(action: onOpenProfile) {
                PhoneGlassCard(isDark: isDark, cornerRadius: 20, padding: 13) {
                    HStack(spacing: 12) {
                        PKPlayerAvatar(
                            photo: photo,
                            initial: PKPlayerAvatar.initial(of: name, fallback: "Y"),
                            tint: palette.accentGold,
                            size: 44
                        )
                        VStack(alignment: .leading, spacing: 2) {
                            Text(name)
                                .font(.system(size: 16, weight: .bold, design: .rounded))
                                .foregroundStyle(palette.primaryText)
                                .lineLimit(1)
                            Label("pk_gc_signed_in", systemImage: "gamecontroller.fill")
                                .font(.system(size: 12, weight: .medium, design: .rounded))
                                .foregroundStyle(palette.secondaryText)
                        }
                        Spacer(minLength: 8)
                        Image(systemName: "chevron.right")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(palette.secondaryText)
                    }
                }
            }
            .buttonStyle(.plain)
            .accessibilityHint(Text("pk_gc_open_profile"))
        } else {
            signInCard
        }
    }

    private var signInCard: some View {
        PhoneGlassCard(isDark: isDark, cornerRadius: 20, accentStroke: palette.accentGold.opacity(0.5), padding: 13) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 12) {
                    Image(systemName: "person.crop.circle.badge.questionmark")
                        .font(.system(size: 22, weight: .semibold))
                        .foregroundStyle(palette.accentGold)
                        .frame(width: 44, height: 44)
                        .background(palette.accentGold.opacity(0.14), in: Circle())
                    VStack(alignment: .leading, spacing: 2) {
                        Text("pk_gc_not_signed_in")
                            .font(.system(size: 15, weight: .bold, design: .rounded))
                            .foregroundStyle(palette.primaryText)
                        Text("pk_gc_signin_required")
                            .font(.system(size: 12, weight: .medium, design: .rounded))
                            .foregroundStyle(palette.secondaryText)
                            .lineLimit(2)
                    }
                    Spacer(minLength: 6)
                    if authState == .authenticating {
                        ProgressView().controlSize(.small).tint(palette.accentCyan)
                    } else {
                        Button(action: onSignIn) {
                            Text("pk_gc_signin_button")
                                .font(.system(size: 13, weight: .bold, design: .rounded))
                                .foregroundStyle(palette.accentCyan)
                        }
                        .buttonStyle(.plain)
                    }
                }
                Text("pk_gc_settings_hint")
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundStyle(palette.secondaryText)
            }
        }
    }
}

// MARK: - Cancel Waiting

/// Prominent cancel shown while searching / connecting / handshaking.
struct PKCancelWaitingButton: View {
    let isDark: Bool
    let action: () -> Void

    var body: some View {
        PhoneGlassPillButton(variant: .ghost, isDark: isDark, action: action) {
            Label("pk_cancel_waiting", systemImage: "xmark.circle")
        }
    }
}
