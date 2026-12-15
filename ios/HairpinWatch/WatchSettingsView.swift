import HairpinKit
import SwiftUI

/// Right-hand swipeable page on Apple Watch Home for Theme, Language, Control Mode,
/// and reopening the interactive Guide & Calibration flow.
struct WatchSettingsView: View {
    @Environment(\.hpTheme) private var palette

    let preferences: HairpinPreferences
    let isPhoneReachable: Bool
    let onSelectTheme: (AppTheme) -> Void
    let onSelectLanguage: (AppLanguage) -> Void
    let onSelectMode: (ControlMode) -> Void
    let onOpenOnboarding: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                // Header + iPhone sync indicator
                HStack(spacing: 6) {
                    Text("settings_title")
                        .font(.system(size: 13, weight: .heavy, design: .rounded))
                        .foregroundStyle(palette.primaryText)

                    Spacer(minLength: 4)

                    HStack(spacing: 4) {
                        Circle()
                            .fill(isPhoneReachable ? palette.green : palette.dim)
                            .frame(width: 6, height: 6)
                        Text(isPhoneReachable ? "sync_live" : "sync_standby")
                            .font(.system(size: 9, weight: .semibold, design: .rounded))
                            .foregroundStyle(isPhoneReachable ? palette.green : palette.dim)
                    }
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(palette.statBackground, in: Capsule())
                }

                // Theme: Dark OLED vs Daylight Light
                settingSection(title: "settings_theme") {
                    HStack(spacing: 5) {
                        optionPill(
                            title: "theme_dark",
                            isSelected: preferences.theme == .dark,
                            accent: palette.cyan
                        ) {
                            onSelectTheme(.dark)
                        }
                        optionPill(
                            title: "theme_light",
                            isSelected: preferences.theme == .light,
                            accent: palette.gold
                        ) {
                            onSelectTheme(.light)
                        }
                    }
                }

                // Language: System / 简体中文 / English
                settingSection(title: "settings_language") {
                    HStack(spacing: 4) {
                        optionPill(
                            title: "lang_system_short",
                            isSelected: preferences.language == .system,
                            accent: palette.cyan
                        ) {
                            onSelectLanguage(.system)
                        }
                        optionPill(
                            title: "lang_zh_short",
                            isSelected: preferences.language == .zhHans,
                            accent: palette.cyan
                        ) {
                            onSelectLanguage(.zhHans)
                        }
                        optionPill(
                            title: "lang_en_short",
                            isSelected: preferences.language == .en,
                            accent: palette.cyan
                        ) {
                            onSelectLanguage(.en)
                        }
                    }
                }

                // Control Mode: Crown vs Wrist Roll
                settingSection(title: "settings_control") {
                    HStack(spacing: 5) {
                        optionPill(
                            title: "mode_crown_short",
                            isSelected: preferences.controlMode == .crown,
                            accent: palette.cyan
                        ) {
                            onSelectMode(.crown)
                        }
                        optionPill(
                            title: "mode_roll_short",
                            isSelected: preferences.controlMode == .roll,
                            accent: palette.gold
                        ) {
                            onSelectMode(.roll)
                        }
                    }
                }

                // Reopen Interactive Guide & Calibration
                Button(action: onOpenOnboarding) {
                    HStack(spacing: 6) {
                        Image(systemName: "scope")
                            .font(.system(size: 11, weight: .bold))
                        Text("open_guide_cta")
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                    .foregroundStyle(palette.cyanButtonInk)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 9)
                    .background(palette.cyan, in: Capsule())
                }
                .buttonStyle(.plain)
                .padding(.top, 2)
            }
            .padding(.horizontal, 12)
            .padding(.top, 10)
            .padding(.bottom, 22)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(palette.background)
    }

    private func settingSection<Content: View>(
        title: LocalizedStringKey,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.system(size: 9, weight: .semibold, design: .rounded))
                .foregroundStyle(palette.dim)
            content()
        }
    }

    private func optionPill(
        title: LocalizedStringKey,
        isSelected: Bool,
        accent: Color,
        action: @escaping () -> Void
    ) -> some View {
        Button {
            WatchHaptics.play(.slideTexture)
            action()
        } label: {
            Text(title)
                .font(.system(size: 10, weight: .bold, design: .rounded))
                .foregroundStyle(isSelected ? accent : palette.sub)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 7)
                .padding(.horizontal, 4)
                .background(
                    isSelected ? accent.opacity(0.18) : palette.statBackground,
                    in: RoundedRectangle(cornerRadius: 9, style: .continuous)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .stroke(isSelected ? accent.opacity(0.65) : palette.cardStroke, lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
    }
}
