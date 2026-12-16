import SwiftUI

/// iOS 26 Liquid Glass circular button with translucent specular fallback on iOS 17–25.
struct PhoneGlassCircleButton: View {
    let systemName: String
    var iconSize: CGFloat = 15
    var diameter: CGFloat = 38
    var tint: Color? = nil
    var forceDarkSurface: Bool = false
    var accessibilityKey: LocalizedStringKey
    let action: () -> Void

    var body: some View {
        if #available(iOS 26.0, *) {
            iOS26Button
        } else {
            legacyButton
        }
    }

    @available(iOS 26.0, *)
    @ViewBuilder
    private var iOS26Button: some View {
        let button = Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: iconSize, weight: .bold))
                .foregroundStyle(tint ?? (forceDarkSurface ? .white : .primary))
                .frame(width: max(22, diameter - 14), height: max(22, diameter - 14))
        }
        .buttonStyle(.glass)
        .buttonBorderShape(.circle)
        .accessibilityLabel(Text(accessibilityKey))

        if let tint {
            button.tint(tint)
        } else {
            button
        }
    }

    private var legacyButton: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: iconSize, weight: .bold))
                .foregroundStyle(tint ?? (forceDarkSurface ? .white : .primary))
                .frame(width: diameter, height: diameter)
                .background(
                    forceDarkSurface
                        ? AnyShapeStyle(Color.black.opacity(0.58))
                        : AnyShapeStyle(.ultraThinMaterial),
                    in: Circle()
                )
                .overlay(
                    Circle().stroke(
                        forceDarkSurface ? Color.white.opacity(0.24) : Color.primary.opacity(0.12),
                        lineWidth: 1
                    )
                )
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(accessibilityKey))
    }
}

/// iOS 26 Liquid Glass capsule container for Navigation Bar status/HUD pills.
struct PhoneGlassCapsule<Content: View>: View {
    var forceDarkSurface: Bool = false
    var strokeColor: Color? = nil
    @ViewBuilder let content: () -> Content

    var body: some View {
        let inner = HStack(spacing: 6) {
            content()
        }
        .padding(.horizontal, 12)
        .frame(height: 36)

        if #available(iOS 26.0, *) {
            inner
                .glassEffect(.regular, in: Capsule())
                .overlay(
                    Capsule().stroke(strokeColor ?? .clear, lineWidth: strokeColor == nil ? 0 : 1)
                )
        } else {
            inner
                .background(
                    forceDarkSurface
                        ? AnyShapeStyle(Color.black.opacity(0.62))
                        : AnyShapeStyle(.ultraThinMaterial),
                    in: Capsule()
                )
                .overlay(
                    Capsule().stroke(
                        strokeColor ?? (forceDarkSurface ? Color.white.opacity(0.22) : Color.primary.opacity(0.12)),
                        lineWidth: 1
                    )
                )
        }
    }
}

/// Pure-icon Liquid Glass action button for Pause & Disconnect overlays (1:1 with Watch `01-mvp`).
struct PhoneGlassActionIconButton: View {
    enum Style {
        case primary(tint: Color, iconColor: Color)
        case glass(tint: Color?, iconColor: Color)
    }

    let systemName: String
    let iconSize: CGFloat
    let diameter: CGFloat
    let style: Style
    let accessibilityKey: LocalizedStringKey
    let action: () -> Void

    var body: some View {
        if #available(iOS 26.0, *) {
            iOS26Button
        } else {
            legacyButton
        }
    }

    @available(iOS 26.0, *)
    @ViewBuilder
    private var iOS26Button: some View {
        let innerSize = max(28, diameter - 18)
        switch style {
        case .primary(let tint, let iconColor):
            Button(action: action) {
                Image(systemName: systemName)
                    .font(.system(size: iconSize, weight: .bold))
                    .foregroundStyle(iconColor)
                    .frame(width: innerSize, height: innerSize)
            }
            .buttonStyle(.glassProminent)
            .buttonBorderShape(.circle)
            .tint(tint)
            .accessibilityLabel(Text(accessibilityKey))

        case .glass(let tint, let iconColor):
            let button = Button(action: action) {
                Image(systemName: systemName)
                    .font(.system(size: iconSize, weight: .bold))
                    .foregroundStyle(iconColor)
                    .frame(width: innerSize, height: innerSize)
            }
            .buttonStyle(.glass)
            .buttonBorderShape(.circle)
            .accessibilityLabel(Text(accessibilityKey))

            if let tint {
                button.tint(tint)
            } else {
                button
            }
        }
    }

    private var legacyButton: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: iconSize, weight: .bold))
                .foregroundStyle(legacyIconColor)
                .frame(width: diameter, height: diameter)
                .background(legacyBackground, in: Circle())
                .overlay(Circle().stroke(legacyStroke, lineWidth: 1.2))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(accessibilityKey))
    }

    private var legacyIconColor: Color {
        switch style {
        case .primary(_, let iconColor): iconColor
        case .glass(_, let iconColor): iconColor
        }
    }

    private var legacyBackground: AnyShapeStyle {
        switch style {
        case .primary(let tint, _): AnyShapeStyle(tint)
        case .glass(let tint, _):
            if let tint { AnyShapeStyle(tint.opacity(0.22)) } else { AnyShapeStyle(Color.white.opacity(0.14)) }
        }
    }

    private var legacyStroke: Color {
        switch style {
        case .primary: .clear
        case .glass(let tint, _): tint?.opacity(0.5) ?? Color.white.opacity(0.28)
        }
    }
}
