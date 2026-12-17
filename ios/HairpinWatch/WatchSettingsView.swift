import HairpinKit
import SwiftUI

/// Second page of Apple Watch Home: compact OLED dark setting rows for Language,
/// Control Mode, Guide & Calibration, and the Curated Stages entry.
/// Watch stays permanently pure OLED dark (theme applies to iPhone Companion only).
struct WatchSettingsView: View {
    @Environment(\.hpTheme) private var palette

    let preferences: HairpinPreferences
    let totalStars: Int
    let isPhoneReachable: Bool
    let curatedStageCount: Int
    let onSelectLanguage: (AppLanguage) -> Void
    let onSelectMode: (ControlMode) -> Void
    let onToggleMiniMap: (Bool) -> Void
    let onSelectCosmetics: (CosmeticSelection) -> Void
    let onOpenOnboarding: () -> Void
    let onOpenCuratedStages: () -> Void

    private var currentSensitivityLabel: String {
        switch preferences.controlMode {
        case .crown:
            String(format: "%.1fx", preferences.crownSensitivityScale)
        case .roll:
            "±\(Int(preferences.rollMaxDegrees.rounded()))°"
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 7) {
                // 1. Language: single-line label left + [🌐][🇨🇳][🇺🇸] right
                settingCardRow(title: "settings_language") {
                    compactSegmentContainer {
                        iconSegment(
                            isSelected: preferences.language == .system,
                            accent: palette.cyan,
                            accessibilityKey: "lang_system_short"
                        ) {
                            Image(systemName: "globe")
                                .font(.system(size: 11, weight: .semibold))
                        } action: {
                            onSelectLanguage(.system)
                        }

                        iconSegment(
                            isSelected: preferences.language == .zhHans,
                            accent: palette.cyan,
                            accessibilityKey: "lang_zh_short"
                        ) {
                            Text("🇨🇳")
                                .font(.system(size: 12))
                        } action: {
                            onSelectLanguage(.zhHans)
                        }

                        iconSegment(
                            isSelected: preferences.language == .en,
                            accent: palette.cyan,
                            accessibilityKey: "lang_en_short"
                        ) {
                            Text("🇺🇸")
                                .font(.system(size: 12))
                        } action: {
                            onSelectLanguage(.en)
                        }
                    }
                }

                // 2. Control Mode: single-line label left + [Crown][WristRoll] right
                settingCardRow(title: "settings_control") {
                    compactSegmentContainer {
                        iconSegment(
                            isSelected: preferences.controlMode == .crown,
                            accent: palette.cyan,
                            accessibilityKey: "mode_crown_short"
                        ) {
                            Image(systemName: "digitalcrown.arrow.clockwise")
                                .font(.system(size: 11, weight: .semibold))
                        } action: {
                            onSelectMode(.crown)
                        }

                        iconSegment(
                            isSelected: preferences.controlMode == .roll,
                            accent: palette.gold,
                            accessibilityKey: "mode_roll_short"
                        ) {
                            WristRollIcon(lineWidth: 2.0)
                                .frame(width: 17, height: 17)
                        } action: {
                            onSelectMode(.roll)
                        }
                    }
                }

                // 2b. Live Mini-Map / Corner Progress Rail (synced with iPhone)
                settingCardRow(title: "settings_live_minimap") {
                    Toggle(
                        "",
                        isOn: Binding(
                            get: { preferences.showMiniMap },
                            set: { newValue in
                                WatchHaptics.play(.slideTexture)
                                onToggleMiniMap(newValue)
                            }
                        )
                    )
                    .labelsHidden()
                    .tint(palette.green)
                }

                // 3. Guide & Calibration (unified dark row style + current sensitivity readout)
                entryCardRow(
                    iconSystemName: "scope",
                    iconColor: palette.cyan,
                    title: "open_guide_cta",
                    trailingText: currentSensitivityLabel,
                    action: onOpenOnboarding
                )

                // 4. Curated Stages entry placed directly below Guide
                entryCardRow(
                    iconSystemName: "flag.checkered",
                    iconColor: palette.gold,
                    title: "curated_stages_title",
                    trailingText: "\(curatedStageCount)",
                    action: onOpenCuratedStages
                )

                // 5. Garage / Star Milestone Cosmetics (cycle unlocked Livery & Trail)
                settingCardRow(title: "garage_livery") {
                    Button {
                        WatchHaptics.play(.slideTexture)
                        let unlocked = CarLivery.allCases.filter { $0.isUnlocked(totalStars: totalStars) }
                        if let idx = unlocked.firstIndex(of: preferences.cosmetics.livery) {
                            let next = unlocked[(idx + 1) % unlocked.count]
                            onSelectCosmetics(CosmeticSelection(livery: next, trail: preferences.cosmetics.trail))
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Circle()
                                .fill(Color(
                                    red: preferences.cosmetics.livery.primaryColor.r,
                                    green: preferences.cosmetics.livery.primaryColor.g,
                                    blue: preferences.cosmetics.livery.primaryColor.b
                                ))
                                .frame(width: 10, height: 10)
                            Text(LocalizedStringKey(preferences.cosmetics.livery.titleKey))
                                .font(.system(size: 9.5, weight: .bold, design: .rounded))
                                .foregroundStyle(palette.primaryText)
                                .lineLimit(1)
                        }
                        .padding(.horizontal, 7)
                        .padding(.vertical, 4)
                        .background(Color.black.opacity(0.65), in: Capsule())
                    }
                    .buttonStyle(.plain)
                }

                settingCardRow(title: "garage_trail") {
                    Button {
                        WatchHaptics.play(.slideTexture)
                        let unlocked = TrailStyle.allCases.filter { $0.isUnlocked(totalStars: totalStars) }
                        if let idx = unlocked.firstIndex(of: preferences.cosmetics.trail) {
                            let next = unlocked[(idx + 1) % unlocked.count]
                            onSelectCosmetics(CosmeticSelection(livery: preferences.cosmetics.livery, trail: next))
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Circle()
                                .fill(Color(
                                    red: preferences.cosmetics.trail.primaryColor.r,
                                    green: preferences.cosmetics.trail.primaryColor.g,
                                    blue: preferences.cosmetics.trail.primaryColor.b
                                ))
                                .frame(width: 10, height: 10)
                            Text(LocalizedStringKey(preferences.cosmetics.trail.titleKey))
                                .font(.system(size: 9.5, weight: .bold, design: .rounded))
                                .foregroundStyle(palette.primaryText)
                                .lineLimit(1)
                        }
                        .padding(.horizontal, 7)
                        .padding(.vertical, 4)
                        .background(Color.black.opacity(0.65), in: Capsule())
                    }
                    .buttonStyle(.plain)
                }

                // Footer iPhone sync status pill (keeps top aligned cleanly under the Settings title)
                HStack {
                    Spacer()
                    HStack(spacing: 4) {
                        Circle()
                            .fill(isPhoneReachable ? palette.green : palette.dim)
                            .frame(width: 5.5, height: 5.5)
                        Text(isPhoneReachable ? "sync_live" : "sync_standby")
                            .font(.system(size: 9, weight: .semibold, design: .rounded))
                            .foregroundStyle(isPhoneReachable ? palette.green : palette.dim)
                            .lineLimit(1)
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(palette.statBackground, in: Capsule())
                    .overlay(Capsule().stroke(palette.cardStroke, lineWidth: 1))
                    Spacer()
                }
                .padding(.top, 2)
            }
            .padding(.horizontal, 10)
            .padding(.top, 2)
            .padding(.bottom, 18)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(palette.background)
        .toolbar {
            WatchTopLeadingTitleToolbar(
                title: "settings_title",
                color: palette.primaryText
            )
        }
        }
    }

    private func settingCardRow<Control: View>(
        title: LocalizedStringKey,
        @ViewBuilder control: () -> Control
    ) -> some View {
        HStack(spacing: 6) {
            Text(title)
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .foregroundStyle(palette.primaryText)
                .lineLimit(1)
                .minimumScaleFactor(0.8)

            Spacer(minLength: 4)

            control()
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 6)
        .frame(minHeight: 34)
        .background(palette.statBackground, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .stroke(palette.cardStroke, lineWidth: 1)
        )
    }

    private func compactSegmentContainer<Content: View>(
        @ViewBuilder content: () -> Content
    ) -> some View {
        HStack(spacing: 2) {
            content()
        }
        .padding(2)
        .background(Color.black.opacity(0.65), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(palette.cardStroke, lineWidth: 0.75)
        )
    }

    private func iconSegment<Icon: View>(
        isSelected: Bool,
        accent: Color,
        accessibilityKey: LocalizedStringKey,
        @ViewBuilder icon: () -> Icon,
        action: @escaping () -> Void
    ) -> some View {
        Button {
            WatchHaptics.play(.slideTexture)
            action()
        } label: {
            icon()
                .foregroundStyle(isSelected ? accent : palette.sub)
                .frame(width: 24, height: 22)
                .background(
                    isSelected ? accent.opacity(0.20) : Color.clear,
                    in: RoundedRectangle(cornerRadius: 6, style: .continuous)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .stroke(isSelected ? accent.opacity(0.65) : Color.clear, lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(accessibilityKey))
    }

    private func entryCardRow(
        iconSystemName: String,
        iconColor: Color,
        title: LocalizedStringKey,
        trailingText: String?,
        action: @escaping () -> Void
    ) -> some View {
        Button {
            WatchHaptics.play(.slideTexture)
            action()
        } label: {
            HStack(spacing: 6) {
                Image(systemName: iconSystemName)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(iconColor)
                    .frame(width: 14)

                Text(title)
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .foregroundStyle(palette.primaryText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)

                Spacer(minLength: 4)

                HStack(spacing: 3) {
                    if let trailingText {
                        Text(trailingText)
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .monospacedDigit()
                            .foregroundStyle(palette.dim)
                    }
                    Image(systemName: "chevron.right")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(palette.dim)
                }
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 8)
            .frame(minHeight: 34)
            .background(palette.statBackground, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .stroke(palette.cardStroke, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }
}
