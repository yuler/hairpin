import HairpinKit
import SwiftUI

/// Phone native control settings card: Touch vs Tilt mode, active sensitivity stepper,
/// touch-zone onboarding hints toggle, and CoreHaptics feedback toggle.
struct CompanionPhoneControlSettingsCard: View {
    let store: CompanionStore
    let syncManager: PhoneSyncManager
    let palette: CompanionPalette

    private var activeMode: PhoneControlMode { store.phoneControlMode }

    private var activeAccent: Color {
        activeMode == .touch ? palette.accentCyan : palette.accentGold
    }

    private var sensitivityDisplayValue: String {
        switch activeMode {
        case .touch:
            String(format: "%.1fx", store.preferences.phoneTouchSensitivityScale)
        case .tilt:
            "±\(Int(store.preferences.phoneTiltMaxDegrees.rounded()))°"
        }
    }

    private var sensitivityProgress: Double {
        switch activeMode {
        case .touch:
            store.preferences.phoneTouchSensitivityProgress
        case .tilt:
            store.preferences.phoneTiltSensitivityProgress
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text("section_phone_control")
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundStyle(palette.primaryText)
                Text("section_phone_control_sub")
                    .font(.system(size: 12, weight: .regular, design: .rounded))
                    .foregroundStyle(palette.secondaryText)
            }

            // Phone Control Mode: Touch (Default) vs Tilt
            SettingsInlineRow(title: "settings_phone_control_mode", palette: palette) {
                SettingsInlineSegmented(palette: palette) {
                    SettingsIconTextSegmentButton(
                        title: "phone_mode_touch_short",
                        isSelected: activeMode == .touch,
                        accent: palette.accentCyan,
                        palette: palette
                    ) {
                        Image(systemName: "hand.tap.fill")
                            .font(.system(size: 11, weight: .semibold))
                    } action: {
                        store.setPhoneControlMode(.touch)
                        syncManager.push(store.makeSyncPayload())
                    }

                    SettingsIconTextSegmentButton(
                        title: "phone_mode_tilt_short",
                        isSelected: activeMode == .tilt,
                        accent: palette.accentGold,
                        palette: palette
                    ) {
                        Image(systemName: "gyroscope")
                            .font(.system(size: 11, weight: .semibold))
                    } action: {
                        store.setPhoneControlMode(.tilt)
                        syncManager.push(store.makeSyncPayload())
                    }
                }
            }

            Divider().overlay(palette.cardStroke)

            // Active Mode Sensitivity Stepper + Visual Gauge
            VStack(alignment: .leading, spacing: 8) {
                SettingsInlineRow(title: "settings_phone_sensitivity", palette: palette) {
                    SettingsInlineSegmented(palette: palette) {
                        SettingsStepperButton(systemName: "minus", palette: palette) {
                            stepSensitivity(by: -1)
                        }

                        Text(sensitivityDisplayValue)
                            .font(.system(size: 12, weight: .bold, design: .monospaced))
                            .monospacedDigit()
                            .foregroundStyle(activeAccent)
                            .frame(minWidth: 48, minHeight: 30)
                            .background(
                                activeAccent.opacity(0.16),
                                in: RoundedRectangle(cornerRadius: 8, style: .continuous)
                            )

                        SettingsStepperButton(systemName: "plus", palette: palette) {
                            stepSensitivity(by: 1)
                        }
                    }
                }

                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(palette.cardStroke)
                        Capsule()
                            .fill(activeAccent)
                            .frame(width: max(8, geo.size.width * CGFloat(sensitivityProgress)))
                    }
                }
                .frame(height: 4)

                Text(activeMode == .touch ? "settings_phone_touch_sens_hint" : "settings_phone_tilt_sens_hint")
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundStyle(palette.secondaryText)
            }

            Divider().overlay(palette.cardStroke)

            // Auto-Trigger Nitro Toggle (Prototype 05)
            Toggle(
                isOn: Binding(
                    get: { store.preferences.autoTriggerNitro },
                    set: { newValue in
                        store.setAutoTriggerNitro(newValue)
                        syncManager.push(store.makeSyncPayload())
                    }
                )
            ) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("settings_auto_trigger_nitro")
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .foregroundStyle(palette.primaryText)
                    Text("settings_auto_trigger_nitro_sub")
                        .font(.system(size: 11, weight: .regular, design: .rounded))
                        .foregroundStyle(palette.secondaryText)
                }
            }
            .tint(palette.accentGreen)

            Divider().overlay(palette.cardStroke)

            // Live Mini-Map Toggle (synced to Apple Watch)
            Toggle(
                isOn: Binding(
                    get: { store.preferences.showMiniMap },
                    set: { newValue in
                        store.setShowMiniMap(newValue)
                        syncManager.push(store.makeSyncPayload())
                    }
                )
            ) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("settings_live_minimap")
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .foregroundStyle(palette.primaryText)
                    Text("settings_live_minimap_sub")
                        .font(.system(size: 11, weight: .regular, design: .rounded))
                        .foregroundStyle(palette.secondaryText)
                }
            }
            .tint(palette.accentGreen)

            Divider().overlay(palette.cardStroke)

            // Touch Zone Hints Toggle
            Toggle(
                isOn: Binding(
                    get: { store.preferences.showTouchZoneHints },
                    set: { newValue in
                        store.setShowTouchZoneHints(newValue)
                        syncManager.push(store.makeSyncPayload())
                    }
                )
            ) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("settings_touch_zone_hints")
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .foregroundStyle(palette.primaryText)
                    Text("settings_touch_zone_hints_sub")
                        .font(.system(size: 11, weight: .regular, design: .rounded))
                        .foregroundStyle(palette.secondaryText)
                }
            }
            .tint(palette.accentGreen)

            Divider().overlay(palette.cardStroke)

            // Phone CoreHaptics Feedback Toggle
            Toggle(
                isOn: Binding(
                    get: { store.preferences.phoneHapticsEnabled },
                    set: { newValue in
                        store.setPhoneHapticsEnabled(newValue)
                        syncManager.push(store.makeSyncPayload())
                    }
                )
            ) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("settings_phone_haptics")
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .foregroundStyle(palette.primaryText)
                    Text("settings_phone_haptics_sub")
                        .font(.system(size: 11, weight: .regular, design: .rounded))
                        .foregroundStyle(palette.secondaryText)
                }
            }
            .tint(palette.accentGreen)
        }
        .padding(16)
        .background(
            store.theme == .dark ? AnyShapeStyle(Color.white.opacity(0.06)) : AnyShapeStyle(.ultraThinMaterial),
            in: RoundedRectangle(cornerRadius: 20, style: .continuous)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(store.theme == .dark ? Color.white.opacity(0.14) : palette.cardStroke, lineWidth: 1)
        )
    }

    private func stepSensitivity(by delta: Int) {
        switch activeMode {
        case .touch:
            store.stepPhoneTouchSensitivity(by: delta)
        case .tilt:
            store.stepPhoneTiltSensitivity(by: delta)
        }
        syncManager.push(store.makeSyncPayload())
    }
}

// MARK: - Shared Compact Settings Controls

struct SettingsInlineRow<Control: View>: View {
    let title: LocalizedStringKey
    let palette: CompanionPalette
    @ViewBuilder let control: () -> Control

    var body: some View {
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
}

struct SettingsInlineSegmented<Content: View>: View {
    let palette: CompanionPalette
    @ViewBuilder let content: () -> Content

    var body: some View {
        HStack(spacing: 3) {
            content()
        }
        .padding(3)
        .frame(height: 36)
        .background(palette.bgColor.opacity(0.75), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 11, style: .continuous).stroke(palette.cardStroke, lineWidth: 1))
    }
}

struct SettingsStepperButton: View {
    let systemName: String
    let palette: CompanionPalette
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(palette.primaryText)
                .frame(width: 30, height: 30)
        }
        .buttonStyle(.plain)
    }
}

struct SettingsIconTextSegmentButton<Icon: View>: View {
    let title: LocalizedStringKey
    let isSelected: Bool
    let accent: Color
    let palette: CompanionPalette
    @ViewBuilder let icon: () -> Icon
    let action: () -> Void

    var body: some View {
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
