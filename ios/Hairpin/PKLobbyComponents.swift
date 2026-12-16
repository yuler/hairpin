import HairpinKit
import SwiftUI

/// Supporting cards & status banners for `PKLobbyView`.
struct PKGameCenterStatusCard: View {
    let authState: GameCenterMatchManager.AuthState
    let palette: CompanionPalette
    let onRetry: () -> Void

    private var statusColor: Color {
        switch authState {
        case .authenticated: palette.accentGreen
        case .authenticating, .idle: palette.accentCyan
        case .unavailable: palette.accentGold
        }
    }

    var body: some View {
        HStack(spacing: 10) {
            Circle()
                .fill(statusColor)
                .frame(width: 9, height: 9)

            VStack(alignment: .leading, spacing: 2) {
                Text("Game Center")
                    .font(.system(size: 13, weight: .heavy, design: .rounded))
                    .foregroundStyle(palette.primaryText)

                switch authState {
                case .idle, .authenticating:
                    Text("pk_gc_signing_in")
                        .font(.system(size: 11.5, weight: .medium, design: .rounded))
                        .foregroundStyle(palette.secondaryText)
                case .authenticated(let name):
                    Text(name)
                        .font(.system(size: 11.5, weight: .semibold, design: .rounded))
                        .foregroundStyle(palette.accentGreen)
                case .unavailable(let message):
                    Text(message)
                        .font(.system(size: 11.5, weight: .medium, design: .rounded))
                        .foregroundStyle(palette.accentGold)
                        .lineLimit(2)
                }
            }

            Spacer(minLength: 6)

            if case .authenticating = authState {
                ProgressView().controlSize(.small)
            } else if !authState.isAuthenticated {
                Button(action: onRetry) {
                    Text("pk_gc_retry")
                        .font(.system(size: 11.5, weight: .bold, design: .rounded))
                        .foregroundStyle(palette.accentCyan)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(palette.accentCyan.opacity(0.14), in: Capsule())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(13)
        .background(palette.cardBg, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(palette.cardStroke, lineWidth: 1))
    }
}

/// Banner clarifying that V1 PK supports iPhone local controls (Touch / Tilt) only.
struct PKLocalControlsNoticeCard: View {
    let selectedMode: PhoneControlMode
    let palette: CompanionPalette
    let onSelectMode: (PhoneControlMode) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "iphone.landscape")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(palette.accentCyan)
                Text("pk_v1_iphone_only_note")
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundStyle(palette.secondaryText)
            }

            HStack(spacing: 8) {
                controlModePill(mode: .touch, icon: "hand.tap.fill", titleKey: "input_source_touch", tint: palette.accentCyan)
                controlModePill(mode: .tilt, icon: "gyroscope", titleKey: "input_source_tilt", tint: palette.accentGold)
            }
        }
        .padding(13)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(palette.cardBg, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(palette.cardStroke, lineWidth: 1))
    }

    private func controlModePill(
        mode: PhoneControlMode,
        icon: String,
        titleKey: LocalizedStringKey,
        tint: Color
    ) -> some View {
        let selected = selectedMode == mode
        return Button {
            onSelectMode(mode)
        } label: {
            HStack(spacing: 5) {
                Image(systemName: icon).font(.system(size: 11, weight: .bold))
                Text(titleKey).font(.system(size: 12, weight: .bold, design: .rounded))
            }
            .foregroundStyle(selected ? tint : palette.secondaryText)
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .frame(maxWidth: .infinity)
            .background(selected ? tint.opacity(0.16) : palette.bgColor.opacity(0.5), in: Capsule())
            .overlay(Capsule().stroke(selected ? tint.opacity(0.6) : palette.cardStroke, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }
}

/// Live matchmaking / handshake / error status banner shown below the Create / Join room controls.
struct PKMatchStatusBanner: View {
    let phase: GameCenterMatchManager.MatchPhase
    let palette: CompanionPalette

    var body: some View {
        switch phase {
        case .searching(let code):
            HStack(spacing: 10) {
                ProgressView().tint(palette.accentCyan)
                Text("pk_waiting_opponent \(code)")
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundStyle(palette.primaryText)
            }
            .padding(13)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(palette.accentCyan.opacity(0.12), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(palette.accentCyan.opacity(0.45), lineWidth: 1))

        case .handshaking(let opponent):
            HStack(spacing: 10) {
                ProgressView().tint(palette.accentGold)
                Text("pk_handshaking_with \(opponent)")
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundStyle(palette.primaryText)
            }
            .padding(13)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(palette.accentGold.opacity(0.12), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(palette.accentGold.opacity(0.45), lineWidth: 1))

        case .failed(let message):
            HStack(spacing: 8) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundStyle(palette.accentRed)
                Text(message)
                    .font(.system(size: 12.5, weight: .medium, design: .rounded))
                    .foregroundStyle(palette.primaryText)
            }
            .padding(13)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(palette.accentRed.opacity(0.12), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(palette.accentRed.opacity(0.45), lineWidth: 1))

        default:
            EmptyView()
        }
    }
}
