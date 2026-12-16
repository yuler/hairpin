import HairpinKit
import SwiftUI

/// Standalone Settings screen managing both iPhone and Apple Watch preferences (1:1 from 03-remote-control B01b).
struct CompanionSettingsView: View {
    let store: CompanionStore
    let syncManager: PhoneSyncManager

    @State private var showThemeTip: Bool = false

    private var palette: CompanionPalette { CompanionPalette(isDark: store.theme == .dark) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                watchConnectionCard
                garageCosmeticsCard
                settingsCard
            }
            .padding(.horizontal, 16)
            .padding(.top, 10)
            .padding(.bottom, 32)
        }
        .background(palette.bgColor.ignoresSafeArea())
        .navigationTitle(Text("settings_nav_title"))
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: - Watch Connection Status & Sync

    private var watchConnectionCard: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(statusTint.opacity(0.16))
                    .frame(width: 42, height: 42)
                Image(systemName: "applewatch")
                    .font(.system(size: 19, weight: .semibold))
                    .foregroundStyle(statusTint)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(statusTitleKey)
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundStyle(palette.primaryText)
                    .lineLimit(1)
                Text(statusSubtitleKey)
                    .font(.system(size: 12, weight: .regular, design: .rounded))
                    .foregroundStyle(palette.secondaryText)
                    .lineLimit(1)
            }

            Spacer(minLength: 8)

            PhoneGlassCircleButton(
                systemName: "arrow.triangle.2.circlepath",
                iconSize: 14,
                diameter: 34,
                tint: palette.accentCyan,
                accessibilityKey: "sync_now"
            ) {
                syncManager.push(store.makeSyncPayload())
            }
        }
        .padding(14)
        .background(palette.cardBg, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(palette.cardStroke, lineWidth: 1))
    }

    private var statusTint: Color {
        if syncManager.isReachable { return palette.accentGreen }
        if syncManager.isPaired && syncManager.isWatchAppInstalled { return palette.accentCyan }
        return palette.secondaryText
    }

    private var statusTitleKey: LocalizedStringKey {
        if syncManager.isReachable { return "watch_status_connected" }
        if syncManager.isPaired && syncManager.isWatchAppInstalled { return "watch_status_paired" }
        if syncManager.isPaired { return "watch_status_not_installed" }
        return "watch_status_unpaired"
    }

    private var statusSubtitleKey: LocalizedStringKey {
        if syncManager.isReachable { return "watch_status_connected_sub" }
        if syncManager.isPaired && syncManager.isWatchAppInstalled { return "watch_status_paired_sub" }
        if syncManager.isPaired { return "watch_status_not_installed_sub" }
        return "watch_status_unpaired_sub"
    }

    // MARK: - Star Milestone Garage & Cosmetics

    private var garageCosmeticsCard: some View {
        let totalStars = store.campaignProgress.totalStars
        let current = store.preferences.cosmetics

        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("garage_title")
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundStyle(palette.primaryText)
                Spacer()
                Text("★ \(totalStars)/\(store.campaignProgress.maxPossibleStars)")
                    .font(.system(size: 12, weight: .heavy, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(palette.accentGold)
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("garage_livery")
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(palette.secondaryText)

                HStack(spacing: 8) {
                    ForEach(CarLivery.allCases) { livery in
                        let unlocked = livery.isUnlocked(totalStars: totalStars)
                        let selected = current.livery == livery
                        Button {
                            guard unlocked else { return }
                            store.setCosmetics(CosmeticSelection(livery: livery, trail: current.trail))
                            syncManager.push(store.makeSyncPayload())
                        } label: {
                            VStack(spacing: 4) {
                                Circle()
                                    .fill(Color(red: livery.primaryColor.r, green: livery.primaryColor.g, blue: livery.primaryColor.b))
                                    .frame(width: 22, height: 22)
                                    .overlay(
                                        Circle().stroke(selected ? palette.accentCyan : palette.cardStroke, lineWidth: selected ? 2.5 : 1)
                                    )
                                Text(unlocked ? "✓" : "\(livery.requiredStars)★")
                                    .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                    .foregroundStyle(selected ? palette.accentCyan : palette.secondaryText)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 6)
                            .background(selected ? palette.accentCyan.opacity(0.12) : palette.bgColor.opacity(0.6), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .opacity(unlocked ? 1.0 : 0.45)
                        }
                        .buttonStyle(.plain)
                        .disabled(!unlocked)
                    }
                }
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("garage_trail")
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(palette.secondaryText)

                HStack(spacing: 8) {
                    ForEach(TrailStyle.allCases) { trail in
                        let unlocked = trail.isUnlocked(totalStars: totalStars)
                        let selected = current.trail == trail
                        Button {
                            guard unlocked else { return }
                            store.setCosmetics(CosmeticSelection(livery: current.livery, trail: trail))
                            syncManager.push(store.makeSyncPayload())
                        } label: {
                            VStack(spacing: 4) {
                                Capsule()
                                    .fill(Color(red: trail.primaryColor.r, green: trail.primaryColor.g, blue: trail.primaryColor.b))
                                    .frame(width: 24, height: 8)
                                Text(unlocked ? "✓" : "\(trail.requiredStars)★")
                                    .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                    .foregroundStyle(selected ? palette.accentGold : palette.secondaryText)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(selected ? palette.accentGold.opacity(0.14) : palette.bgColor.opacity(0.6), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .opacity(unlocked ? 1.0 : 0.45)
                        }
                        .buttonStyle(.plain)
                        .disabled(!unlocked)
                    }
                }
            }
        }
        .padding(14)
        .background(palette.cardBg, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(palette.cardStroke, lineWidth: 1))
    }

    // MARK: - Unified iPhone & Watch Settings

    private var settingsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text("section_watch_settings")
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundStyle(palette.primaryText)
                Text("section_watch_settings_sub")
                    .font(.system(size: 12, weight: .regular, design: .rounded))
                    .foregroundStyle(palette.secondaryText)
            }

            // Theme (iPhone only + `?` popover)
            HStack(spacing: 12) {
                HStack(spacing: 6) {
                    Text("settings_theme")
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .foregroundStyle(palette.primaryText)

                    Button {
                        showThemeTip.toggle()
                    } label: {
                        Image(systemName: "questionmark.circle")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(palette.secondaryText)
                            .frame(width: 22, height: 22)
                            .contentShape(Circle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Text("theme_iphone_only_a11y"))
                    .popover(isPresented: $showThemeTip, arrowEdge: .top) {
                        Text("theme_iphone_only_tip")
                            .font(.system(size: 12, weight: .medium, design: .rounded))
                            .foregroundStyle(palette.primaryText)
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: 240, alignment: .leading)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 10)
                            .presentationCompactAdaptation(.popover)
                    }
                }

                Spacer(minLength: 8)

                inlineSegmented {
                    iconSegmentButton("moon.fill", labelKey: "theme_dark_full", isSelected: store.theme == .dark, accent: palette.accentCyan) {
                        store.setTheme(.dark)
                        syncManager.push(store.makeSyncPayload())
                    }
                    iconSegmentButton("sun.max.fill", labelKey: "theme_light_full", isSelected: store.theme == .light, accent: palette.accentCyan) {
                        store.setTheme(.light)
                        syncManager.push(store.makeSyncPayload())
                    }
                }
            }
            .frame(height: 38)

            Divider().overlay(palette.cardStroke)

            // Language
            settingRow(title: "settings_language") {
                inlineSegmented {
                    iconSegmentButton("globe", labelKey: "lang_system", isSelected: store.language == .system, accent: palette.accentCyan) {
                        applyLanguage(.system)
                    }
                    flagSegmentButton("🇨🇳", labelKey: "lang_zh", isSelected: store.language == .zhHans, accent: palette.accentCyan) {
                        applyLanguage(.zhHans)
                    }
                    flagSegmentButton("🇺🇸", labelKey: "lang_en", isSelected: store.language == .en, accent: palette.accentCyan) {
                        applyLanguage(.en)
                    }
                }
            }

            Divider().overlay(palette.cardStroke)

            // Control Mode
            settingRow(title: "settings_control") {
                inlineSegmented {
                    customIconTextSegmentButton(title: "mode_crown_short", isSelected: store.controlMode == .crown, accent: palette.accentCyan) {
                        Image(systemName: "digitalcrown.arrow.clockwise")
                            .font(.system(size: 12, weight: .semibold))
                            .frame(width: 14, height: 14)
                    } action: {
                        store.setControlMode(.crown)
                        syncManager.push(store.makeSyncPayload())
                    }

                    customIconTextSegmentButton(title: "mode_roll_short", isSelected: store.controlMode == .roll, accent: palette.accentGold) {
                        WristRollIcon(lineWidth: 2.0)
                            .frame(width: 18, height: 18)
                    } action: {
                        store.setControlMode(.roll)
                        syncManager.push(store.makeSyncPayload())
                    }
                }
            }

            Divider().overlay(palette.cardStroke)

            // Steering Sensitivity stepper (synced bidirectionally with Apple Watch)
            settingRow(title: "settings_sensitivity") {
                inlineSegmented {
                    stepperButton("minus") {
                        stepSensitivity(by: -1)
                    }

                    Text(sensitivityDisplayValue)
                        .font(.system(size: 12, weight: .bold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(store.controlMode == .crown ? palette.accentCyan : palette.accentGold)
                        .frame(minWidth: 46, minHeight: 30)
                        .background(
                            (store.controlMode == .crown ? palette.accentCyan : palette.accentGold).opacity(0.16),
                            in: RoundedRectangle(cornerRadius: 8, style: .continuous)
                        )

                    stepperButton("plus") {
                        stepSensitivity(by: 1)
                    }
                }
            }

            Divider().overlay(palette.cardStroke)

            // iPhone Remote Race Camera Mode (Close vs Overview)
            settingRow(title: "settings_camera_mode") {
                inlineSegmented {
                    customIconTextSegmentButton(title: "camera_close_short", isSelected: store.remoteCameraMode == .close, accent: palette.accentCyan) {
                        Image(systemName: "arrow.down.right.and.arrow.up.left")
                            .font(.system(size: 11, weight: .semibold))
                    } action: {
                        store.setRemoteCameraMode(.close)
                    }

                    customIconTextSegmentButton(title: "camera_overview_short", isSelected: store.remoteCameraMode == .overview, accent: palette.accentGold) {
                        Image(systemName: "arrow.up.left.and.arrow.down.right")
                            .font(.system(size: 11, weight: .semibold))
                    } action: {
                        store.setRemoteCameraMode(.overview)
                    }
                }
            }
        }
        .padding(16)
        .background(palette.cardBg, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(palette.cardStroke, lineWidth: 1))
    }

    private var sensitivityDisplayValue: String {
        switch store.controlMode {
        case .crown:
            String(format: "%.1fx", store.preferences.crownSensitivityScale)
        case .roll:
            "±\(Int(store.preferences.rollMaxDegrees.rounded()))°"
        }
    }

    private func stepSensitivity(by delta: Int) {
        switch store.controlMode {
        case .crown:
            store.stepCrownSensitivity(by: delta)
        case .roll:
            store.stepRollSensitivity(by: delta)
        }
        syncManager.push(store.makeSyncPayload())
    }

    private func applyLanguage(_ language: AppLanguage) {
        var transaction = Transaction()
        transaction.disablesAnimations = true
        withTransaction(transaction) {
            store.setLanguage(language)
        }
        syncManager.push(store.makeSyncPayload())
    }

    private func settingRow<Control: View>(title: LocalizedStringKey, @ViewBuilder control: () -> Control) -> some View {
        HStack(spacing: 12) {
            Text(title)
                .font(.system(size: 14, weight: .semibold, design: .rounded))
                .foregroundStyle(palette.primaryText)
                .lineLimit(1)
            Spacer(minLength: 8)
            control()
        }
        .frame(height: 38)
    }

    private func inlineSegmented<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        HStack(spacing: 3) {
            content()
        }
        .padding(3)
        .frame(height: 36)
        .background(palette.bgColor.opacity(0.75), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 11, style: .continuous).stroke(palette.cardStroke, lineWidth: 1))
    }

    private func stepperButton(_ systemName: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(palette.primaryText)
                .frame(width: 30, height: 30)
        }
        .buttonStyle(.plain)
    }

    private func iconSegmentButton(_ systemImage: String, labelKey: LocalizedStringKey, isSelected: Bool, accent: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(isSelected ? accent : palette.secondaryText)
                .frame(width: 38, height: 30)
                .background(isSelected ? accent.opacity(0.16) : Color.clear, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).stroke(isSelected ? accent.opacity(0.55) : Color.clear, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(labelKey))
    }

    private func flagSegmentButton(_ flag: String, labelKey: LocalizedStringKey, isSelected: Bool, accent: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(flag)
                .font(.system(size: 15))
                .frame(width: 38, height: 30)
                .background(isSelected ? accent.opacity(0.16) : Color.clear, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).stroke(isSelected ? accent.opacity(0.55) : Color.clear, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(labelKey))
    }

    private func customIconTextSegmentButton<Icon: View>(
        title: LocalizedStringKey,
        isSelected: Bool,
        accent: Color,
        @ViewBuilder icon: () -> Icon,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 4) {
                icon()
                Text(title)
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .lineLimit(1)
            }
            .foregroundStyle(isSelected ? accent : palette.secondaryText)
            .padding(.horizontal, 10)
            .frame(height: 30)
            .background(isSelected ? accent.opacity(0.16) : Color.clear, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).stroke(isSelected ? accent.opacity(0.55) : Color.clear, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }
}
