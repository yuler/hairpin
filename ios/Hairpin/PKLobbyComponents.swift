import HairpinKit
import SwiftUI
import UIKit

// MARK: - Prototype 04 Room Code 4-Digit Glass Tiles

/// Four separate Liquid Glass digit tiles (`46×58pt`) matching `.pk-code span` in Prototype 04.
struct PKRoomCodeDigitsRow: View {
    let code: String
    /// Index (`0...3`) highlighted with a cyan focus ring during manual join entry, or `nil` for display-only.
    var activeIndex: Int? = nil
    let isDark: Bool
    let palette: CompanionPalette

    private var characters: [String] {
        let chars = Array(code).map(String.init)
        return (0..<PKRoomCode.digitCount).map { idx in
            idx < chars.count ? chars[idx] : "·"
        }
    }

    var body: some View {
        HStack(spacing: 10) {
            ForEach(0..<PKRoomCode.digitCount, id: \.self) { idx in
                let char = characters[idx]
                let isFocused = activeIndex == idx
                let isFilled = idx < code.count

                Text(char)
                    .font(.system(size: 28, weight: .black, design: .monospaced))
                    .foregroundStyle(isFilled ? palette.primaryText : palette.secondaryText.opacity(0.55))
                    .frame(width: 50, height: 60)
                    .background(
                        isDark ? Color.white.opacity(isFocused ? 0.11 : 0.07) : Color.black.opacity(isFocused ? 0.07 : 0.04),
                        in: RoundedRectangle(cornerRadius: 15, style: .continuous)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 15, style: .continuous)
                            .stroke(
                                isFocused
                                    ? palette.accentCyan
                                    : (isDark ? Color.white.opacity(0.18) : Color.black.opacity(0.10)),
                                lineWidth: isFocused ? 1.8 : 1
                            )
                    )
            }
        }
    }
}

// MARK: - Prototype 04 Player Slot Row (`.pk-slot`)

/// Liquid Glass player card used in `pk-create` (Host + Waiting) and `pk-ready` (Both Players Ready).
struct PKPlayerSlotRow: View {
    enum TrailingAccessory {
        case pulseDot(Color)
        case spinner
        case readyPill
    }

    let avatarText: String
    var avatarPhoto: UIImage? = nil
    let avatarTint: Color
    let isDimmed: Bool
    let title: String
    var hostBadge: String? = nil
    var selfBadge: String? = nil
    let subtitle: String?
    let trailing: TrailingAccessory
    let isDark: Bool
    let palette: CompanionPalette

    var body: some View {
        PhoneGlassCard(isDark: isDark, cornerRadius: 20, padding: 13) {
            HStack(spacing: 12) {
                PKPlayerAvatar(
                    photo: avatarPhoto,
                    initial: avatarText,
                    tint: avatarTint,
                    isDimmed: isDimmed,
                    secondaryText: palette.secondaryText
                )

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(title)
                            .font(.system(size: 15, weight: .bold, design: .rounded))
                            .foregroundStyle(isDimmed ? palette.secondaryText : palette.primaryText)
                            .lineLimit(1)

                        if let selfBadge {
                            Text(selfBadge)
                                .font(.system(size: 10.5, weight: .heavy, design: .rounded))
                                .foregroundStyle(palette.secondaryText)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 2)
                                .background(palette.secondaryText.opacity(0.14), in: Capsule())
                        }

                        if let hostBadge {
                            Text(hostBadge)
                                .font(.system(size: 10.5, weight: .heavy, design: .rounded))
                                .foregroundStyle(palette.accentGold)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 2)
                                .background(palette.accentGold.opacity(0.18), in: Capsule())
                                .overlay(Capsule().stroke(palette.accentGold.opacity(0.45), lineWidth: 1))
                        }
                    }

                    if let subtitle {
                        Text(subtitle)
                            .font(.system(size: 12, weight: .medium, design: .rounded))
                            .foregroundStyle(palette.secondaryText)
                            .lineLimit(1)
                    }
                }

                Spacer(minLength: 8)

                switch trailing {
                case .pulseDot(let color):
                    Circle()
                        .fill(color)
                        .frame(width: 9, height: 9)
                        .shadow(color: color.opacity(0.65), radius: 5)
                case .spinner:
                    ProgressView()
                        .controlSize(.small)
                        .tint(palette.secondaryText)
                case .readyPill:
                    HStack(spacing: 5) {
                        Circle()
                            .fill(palette.accentGreen)
                            .frame(width: 7, height: 7)
                        Text("pk_ready_badge")
                            .font(.system(size: 11.5, weight: .bold, design: .rounded))
                            .foregroundStyle(palette.accentGreen)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(palette.accentGreen.opacity(0.14), in: Capsule())
                    .overlay(Capsule().stroke(palette.accentGreen.opacity(0.45), lineWidth: 1))
                }
            }
        }
        .opacity(isDimmed ? 0.78 : 1.0)
    }
}

// MARK: - Prototype 04 Custom 3×4 Liquid Glass Numeric Keypad (`.pk-keypad`)

/// In-screen 3×4 Liquid Glass pill numeric keypad for `pk-join` (no system keyboard popup).
struct PKGlassNumericKeypad: View {
    let isDark: Bool
    let isDisabled: Bool
    let palette: CompanionPalette
    let onDigit: (String) -> Void
    let onBackspace: () -> Void

    private let rows: [[String]] = [
        ["1", "2", "3"],
        ["4", "5", "6"],
        ["7", "8", "9"],
        ["", "0", "⌫"]
    ]

    var body: some View {
        VStack(spacing: 10) {
            ForEach(rows, id: \.self) { row in
                HStack(spacing: 10) {
                    ForEach(row, id: \.self) { key in
                        if key.isEmpty {
                            Color.clear
                                .frame(maxWidth: .infinity)
                                .frame(height: 52)
                        } else if key == "⌫" {
                            Button(action: onBackspace) {
                                Image(systemName: "delete.left")
                                    .font(.system(size: 18, weight: .semibold))
                                    .foregroundStyle(palette.primaryText)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 52)
                                    .background(
                                        isDark ? Color.white.opacity(0.06) : Color.black.opacity(0.04),
                                        in: Capsule()
                                    )
                                    .overlay(
                                        Capsule().stroke(
                                            isDark ? Color.white.opacity(0.14) : Color.black.opacity(0.08),
                                            lineWidth: 1
                                        )
                                    )
                            }
                            .buttonStyle(.plain)
                            .disabled(isDisabled)
                            .accessibilityLabel(Text("pk_keypad_delete"))
                        } else {
                            Button {
                                onDigit(key)
                            } label: {
                                Text(key)
                                    .font(.system(size: 22, weight: .bold, design: .rounded))
                                    .foregroundStyle(palette.primaryText)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 52)
                                    .background(
                                        isDark ? Color.white.opacity(0.08) : Color.black.opacity(0.05),
                                        in: Capsule()
                                    )
                                    .overlay(
                                        Capsule().stroke(
                                            isDark ? Color.white.opacity(0.16) : Color.black.opacity(0.10),
                                            lineWidth: 1
                                        )
                                    )
                            }
                            .buttonStyle(.plain)
                            .disabled(isDisabled)
                        }
                    }
                }
            }
        }
        .opacity(isDisabled ? 0.45 : 1.0)
    }
}

// Track mini-map & entry card live in PKStageSummaryCard.swift; large mode/track picker lives in PKStageConfigSheet.swift.

// MARK: - Screen 3: pk-ready (房间 XXXX · 双方就绪)

struct PKReadyRoomContent: View {
    let config: PKMatchLaunchConfig
    let localAvatarInitial: String
    let localDisplayName: String
    let localPhoto: UIImage?
    let opponentPhoto: UIImage?
    let localControlMode: PhoneControlMode
    let currentRttMs: Double?
    let isDark: Bool
    let palette: CompanionPalette
    let onLaunchRace: () -> Void

    var body: some View {
        let opponentInitial = config.opponentName.first.map { String($0).uppercased() } ?? "P"
        let localControlLabel = localControlMode == .touch
            ? String(localized: "phone_mode_touch_short")
            : String(localized: "phone_mode_tilt_short")
        let oppControlLabel = config.opponentControlMode == .touch
            ? String(localized: "phone_mode_touch_short")
            : String(localized: "phone_mode_tilt_short")
        let rttSuffix = currentRttMs.map { " · \(Int($0.rounded()))ms" } ?? ""
        let isHost = config.localSlot == .host

        VStack(spacing: 14) {
            PKPlayerSlotRow(
                avatarText: localAvatarInitial,
                avatarPhoto: localPhoto,
                avatarTint: palette.accentGold,
                isDimmed: false,
                title: localDisplayName,
                hostBadge: isHost ? String(localized: "pk_host_badge") : nil,
                selfBadge: String(localized: "pk_slot_you"),
                subtitle: localControlLabel,
                trailing: .readyPill,
                isDark: isDark,
                palette: palette
            )

            PKPlayerSlotRow(
                avatarText: opponentInitial,
                avatarPhoto: opponentPhoto,
                avatarTint: palette.accentCyan,
                isDimmed: false,
                title: config.opponentName,
                hostBadge: !isHost ? String(localized: "pk_host_badge") : nil,
                subtitle: "\(oppControlLabel)\(rttSuffix)",
                trailing: .readyPill,
                isDark: isDark,
                palette: palette
            )

            PKStageSummaryCard(
                winMode: config.winMode,
                stageSlot: config.stageSlot,
                isLocked: true,
                isDark: isDark,
                palette: palette
            )

            Spacer(minLength: 12)

            PhoneGlassPillButton(
                variant: .gold,
                isDark: isDark,
                isDisabled: !isHost,
                action: onLaunchRace
            ) {
                Text(isHost ? "pk_ready_launch_cta" : "pk_ready_waiting_host_cta")
            }
        }
    }
}

// MARK: - Room Card Icon Button & Error Banner

/// Small circular icon button in the `pk-create` room-code card header.
struct PKRoomCardIconButton: View {
    let isDark: Bool
    let palette: CompanionPalette
    let systemName: String
    let labelKey: LocalizedStringKey
    let isAccent: Bool
    let action: () -> Void

    var body: some View {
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
}

/// Inline red banner for matchmaking failures with a retry action.
struct PKLobbyErrorBanner: View {
    let message: String
    let isDark: Bool
    let palette: CompanionPalette
    let onRetry: () -> Void

    var body: some View {
        PhoneGlassCard(isDark: isDark, cornerRadius: 16, accentStroke: palette.accentRed.opacity(0.55), padding: 12) {
            HStack(spacing: 8) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundStyle(palette.accentRed)
                Text(message)
                    .font(.system(size: 12.5, weight: .medium, design: .rounded))
                    .foregroundStyle(palette.primaryText)
                    .lineLimit(2)
                Spacer()
                Button(action: onRetry) {
                    Text("pk_retry_match")
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(palette.accentCyan)
                }
                .buttonStyle(.plain)
            }
        }
    }
}
