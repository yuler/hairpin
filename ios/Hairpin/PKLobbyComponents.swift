import HairpinKit
import SwiftUI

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
    let avatarTint: Color
    let isDimmed: Bool
    let title: String
    let subtitle: String?
    let trailing: TrailingAccessory
    let isDark: Bool
    let palette: CompanionPalette

    var body: some View {
        PhoneGlassCard(isDark: isDark, cornerRadius: 20, padding: 13) {
            HStack(spacing: 12) {
                Text(avatarText)
                    .font(.system(size: 16, weight: .black, design: .rounded))
                    .foregroundStyle(isDimmed ? palette.secondaryText : avatarTint)
                    .frame(width: 40, height: 40)
                    .background(avatarTint.opacity(isDimmed ? 0.10 : 0.18), in: Circle())
                    .overlay(Circle().stroke(avatarTint.opacity(isDimmed ? 0.25 : 0.55), lineWidth: 1.2))

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundStyle(isDimmed ? palette.secondaryText : palette.primaryText)
                        .lineLimit(1)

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

// MARK: - Lightweight Mode & Stage Sheet (tapped from pk-create subtitle)

struct PKStageConfigSheet: View {
    @Binding var selectedWinMode: PKWinMode
    @Binding var selectedScoreSlot: TrackSlot
    @Binding var selectedTimeTrialSlot: TrackSlot
    let scoreAttackSlots: [TrackSlot]
    let timeTrialSlots: [TrackSlot]
    let palette: CompanionPalette
    let onRegenerateCode: () -> Void
    let onApply: () -> Void

    private var activeSlot: TrackSlot {
        selectedWinMode == .driftScore30s ? selectedScoreSlot : selectedTimeTrialSlot
    }

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("pk_win_mode_label")
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(palette.secondaryText)

                    Picker("pk_win_mode_label", selection: $selectedWinMode) {
                        Text("pk_win_mode_drift_30s").tag(PKWinMode.driftScore30s)
                        Text("pk_win_mode_time_trial").tag(PKWinMode.timeTrial)
                    }
                    .pickerStyle(.segmented)
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("pk_stage_label")
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(palette.secondaryText)

                    let availableSlots = selectedWinMode == .driftScore30s ? scoreAttackSlots : timeTrialSlots
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(availableSlots, id: \.id) { slot in
                                let isSelected = activeSlot.id == slot.id
                                Button {
                                    if selectedWinMode == .driftScore30s {
                                        selectedScoreSlot = slot
                                    } else {
                                        selectedTimeTrialSlot = slot
                                    }
                                } label: {
                                    Text(pkSlotDisplayName(slot))
                                        .font(.system(size: 12.5, weight: .bold, design: .rounded))
                                        .foregroundStyle(isSelected ? .black : palette.primaryText)
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 8)
                                        .background(
                                            isSelected ? palette.accentCyan : palette.cardBg,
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
                            }
                        }
                    }
                }

                Button(action: onRegenerateCode) {
                    Label("pk_regenerate_code", systemImage: "arrow.clockwise")
                        .font(.system(size: 13.5, weight: .bold, design: .rounded))
                        .foregroundStyle(palette.accentCyan)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(palette.accentCyan.opacity(0.12), in: Capsule())
                }
                .buttonStyle(.plain)

                Spacer()
            }
            .padding(20)
            .navigationTitle(Text("pk_stage_label"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(action: onApply) {
                        Text("pk_version_mismatch_ok")
                            .fontWeight(.bold)
                    }
                }
            }
        }
        .presentationDetents([.medium])
    }
}

/// Shared concise display name for PK track slots (`每日山道 #1217`, `S1`, `L1`).
func pkSlotDisplayName(_ slot: TrackSlot) -> String {
    switch slot {
    case .daily(let seed):
        return "\(String(localized: "pk_stage_daily")) \(seed.shortTag)"
    case .curated(let stage):
        return stage.badgeTag
    case .campaign(let num):
        return "L\(num)"
    }
}

// MARK: - Screen 3: pk-ready (房间 XXXX · 双方就绪)

struct PKReadyRoomContent: View {
    let config: PKMatchLaunchConfig
    let localAvatarInitial: String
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
                avatarTint: palette.accentGold,
                isDimmed: false,
                title: String(localized: "pk_slot_you"),
                subtitle: localControlLabel,
                trailing: .readyPill,
                isDark: isDark,
                palette: palette
            )

            PKPlayerSlotRow(
                avatarText: opponentInitial,
                avatarTint: palette.accentCyan,
                isDimmed: false,
                title: config.opponentName,
                subtitle: "\(oppControlLabel)\(rttSuffix)",
                trailing: .readyPill,
                isDark: isDark,
                palette: palette
            )

            PhoneGlassCard(isDark: isDark, cornerRadius: 20, padding: 14) {
                HStack {
                    Text("pk_stage_label")
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .foregroundStyle(palette.secondaryText)
                    Spacer()
                    Text("\(pkSlotDisplayName(config.stageSlot)) (\(String(localized: "pk_same_seed_tag")))")
                        .font(.system(size: 13.5, weight: .bold, design: .rounded))
                        .foregroundStyle(palette.primaryText)
                }
            }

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
