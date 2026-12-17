import SwiftUI

/// iOS 26 transparent Liquid Glass circular button with colored outline & stroke icon (no solid fill).
struct PhoneGlassCircleButton: View {
    let systemName: String
    var iconSize: CGFloat = 15
    var diameter: CGFloat = 38
    var tint: Color? = nil
    var forceDarkSurface: Bool = false
    var accessibilityKey: LocalizedStringKey
    let action: () -> Void

    private var strokeColor: Color {
        if let tint { return tint.opacity(0.85) }
        return forceDarkSurface ? Color.white.opacity(0.32) : Color.primary.opacity(0.16)
    }

    private var iconColor: Color {
        tint ?? (forceDarkSurface ? .white : .primary)
    }

    var body: some View {
        if #available(iOS 26.0, *) {
            Button(action: action) {
                Image(systemName: systemName)
                    .font(.system(size: iconSize, weight: .semibold))
                    .foregroundStyle(iconColor)
                    .frame(width: max(22, diameter - 14), height: max(22, diameter - 14))
            }
            .buttonStyle(.glass)
            .buttonBorderShape(.circle)
            .overlay(Circle().stroke(strokeColor, lineWidth: tint != nil ? 1.3 : 0.8).allowsHitTesting(false))
            .accessibilityLabel(Text(accessibilityKey))
        } else {
            Button(action: action) {
                Image(systemName: systemName)
                    .font(.system(size: iconSize, weight: .semibold))
                    .foregroundStyle(iconColor)
                    .frame(width: diameter, height: diameter)
                    .background(
                        forceDarkSurface
                            ? AnyShapeStyle(Color.white.opacity(0.08))
                            : AnyShapeStyle(.ultraThinMaterial),
                        in: Circle()
                    )
                    .overlay(Circle().stroke(strokeColor, lineWidth: 1.3))
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text(accessibilityKey))
        }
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
        .frame(height: 34)

        if #available(iOS 26.0, *) {
            inner
                .glassEffect(.regular, in: Capsule())
                .overlay(
                    Capsule()
                        .stroke(strokeColor ?? .clear, lineWidth: strokeColor == nil ? 0 : 1.1)
                        .allowsHitTesting(false)
                )
        } else {
            inner
                .background(
                    forceDarkSurface
                        ? AnyShapeStyle(Color.black.opacity(0.52))
                        : AnyShapeStyle(.ultraThinMaterial),
                    in: Capsule()
                )
                .overlay(
                    Capsule().stroke(
                        strokeColor ?? (forceDarkSurface ? Color.white.opacity(0.24) : Color.primary.opacity(0.14)),
                        lineWidth: 1.1
                    )
                )
        }
    }
}

/// Interactive iOS 26 Liquid Glass capsule button using native `.buttonStyle(.glass)`
/// with clean translucent fallback on iOS < 26.
struct PhoneGlassCapsuleButton<Content: View>: View {
    var forceDarkSurface: Bool = false
    var strokeColor: Color? = nil
    var accessibilityKey: LocalizedStringKey
    let action: () -> Void
    @ViewBuilder let content: () -> Content

    var body: some View {
        if #available(iOS 26.0, *) {
            Button(action: action) {
                HStack(spacing: 5) {
                    content()
                }
                .padding(.horizontal, 4)
                .frame(minHeight: 20)
            }
            .buttonStyle(.glass)
            .buttonBorderShape(.capsule)
            .controlSize(.small)
            .overlay(
                Capsule()
                    .stroke(strokeColor ?? .clear, lineWidth: strokeColor == nil ? 0 : 1.1)
                    .allowsHitTesting(false)
            )
            .accessibilityLabel(Text(accessibilityKey))
        } else {
            Button(action: action) {
                HStack(spacing: 6) {
                    content()
                }
                .padding(.horizontal, 12)
                .frame(height: 34)
                .background(
                    forceDarkSurface
                        ? AnyShapeStyle(Color.black.opacity(0.52))
                        : AnyShapeStyle(.ultraThinMaterial),
                    in: Capsule()
                )
                .overlay(
                    Capsule().stroke(
                        strokeColor ?? (forceDarkSurface ? Color.white.opacity(0.24) : Color.primary.opacity(0.14)),
                        lineWidth: 1.1
                    )
                )
                .contentShape(Capsule())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text(accessibilityKey))
        }
    }
}

/// Outlined pure-icon Liquid Glass button for Pause & Disconnect overlays (clear glass + colored outline, zero solid fill).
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

    private var iconColor: Color {
        switch style {
        case .primary(let tint, _): tint
        case .glass(_, let iconColor): iconColor
        }
    }

    private var outlineColor: Color {
        switch style {
        case .primary(let tint, _): tint
        case .glass(let tint, _): tint ?? Color.white.opacity(0.55)
        }
    }

    var body: some View {
        if #available(iOS 26.0, *) {
            let innerSize = max(30, diameter - 16)
            Button(action: action) {
                Image(systemName: systemName)
                    .font(.system(size: iconSize, weight: .semibold))
                    .foregroundStyle(iconColor)
                    .frame(width: innerSize, height: innerSize)
            }
            .buttonStyle(.glass)
            .buttonBorderShape(.circle)
            .overlay(Circle().stroke(outlineColor, lineWidth: 1.8).allowsHitTesting(false))
            .accessibilityLabel(Text(accessibilityKey))
        } else {
            Button(action: action) {
                Image(systemName: systemName)
                    .font(.system(size: iconSize, weight: .semibold))
                    .foregroundStyle(iconColor)
                    .frame(width: diameter, height: diameter)
                    .background(Color.white.opacity(0.08), in: Circle())
                    .overlay(Circle().stroke(outlineColor, lineWidth: 1.8))
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text(accessibilityKey))
        }
    }
}

// MARK: - Prototype 04 Liquid Glass Shell & Surfaces

/// Ambient radial glow backdrop matching `.lg-page` / `.lg-ambient` in Prototype 04.
struct PhoneLiquidGlassBackdrop: View {
    let isDark: Bool

    var body: some View {
        ZStack {
            (isDark ? Color(red: 0.02, green: 0.03, blue: 0.06) : Color(red: 0.94, green: 0.95, blue: 0.98))
                .ignoresSafeArea()

            RadialGradient(
                colors: [
                    Color(red: 0.22, green: 0.74, blue: 0.97).opacity(isDark ? 0.16 : 0.12),
                    Color.clear
                ],
                center: .topLeading,
                startRadius: 10,
                endRadius: 320
            )
            .ignoresSafeArea()

            RadialGradient(
                colors: [
                    Color(red: 0.98, green: 0.75, blue: 0.14).opacity(isDark ? 0.12 : 0.10),
                    Color.clear
                ],
                center: .topTrailing,
                startRadius: 10,
                endRadius: 280
            )
            .ignoresSafeArea()

            RadialGradient(
                colors: [
                    Color(red: 0.29, green: 0.87, blue: 0.50).opacity(isDark ? 0.09 : 0.08),
                    Color.clear
                ],
                center: .bottomLeading,
                startRadius: 10,
                endRadius: 300
            )
            .ignoresSafeArea()
        }
    }
}

/// Translucent Liquid Glass card container (`cornerRadius: 20`) matching `.p-card` in Prototype 04.
struct PhoneGlassCard<Content: View>: View {
    let isDark: Bool
    var cornerRadius: CGFloat = 20
    var accentStroke: Color? = nil
    var padding: CGFloat = 15
    @ViewBuilder let content: () -> Content

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        let strokeColor = accentStroke ?? (isDark ? Color.white.opacity(0.14) : Color.black.opacity(0.08))

        content()
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                isDark
                    ? AnyShapeStyle(Color.white.opacity(0.06))
                    : AnyShapeStyle(.ultraThinMaterial),
                in: shape
            )
            .overlay(
                shape.stroke(strokeColor, lineWidth: accentStroke != nil ? 1.2 : 1)
            )
    }
}

/// Full-width capsule Liquid Glass button matching `.p-btn` in Prototype 04 (`ghost`, `cyan`, `gold`).
struct PhoneGlassPillButton<Content: View>: View {
    enum Variant {
        case ghost
        case cyan
        case gold
    }

    let variant: Variant
    let isDark: Bool
    var isDisabled: Bool = false
    let action: () -> Void
    @ViewBuilder let content: () -> Content

    private var fillColor: Color {
        switch variant {
        case .ghost:
            return isDark ? Color.white.opacity(0.08) : Color.black.opacity(0.05)
        case .cyan:
            return Color(red: 0.22, green: 0.74, blue: 0.97).opacity(isDark ? 0.20 : 0.16)
        case .gold:
            return Color(red: 0.98, green: 0.75, blue: 0.14).opacity(isDark ? 0.24 : 0.20)
        }
    }

    private var strokeColor: Color {
        switch variant {
        case .ghost:
            return isDark ? Color.white.opacity(0.18) : Color.black.opacity(0.12)
        case .cyan:
            return Color(red: 0.22, green: 0.74, blue: 0.97).opacity(0.65)
        case .gold:
            return Color(red: 0.98, green: 0.75, blue: 0.14).opacity(0.72)
        }
    }

    private var textColor: Color {
        switch variant {
        case .ghost:
            return isDark ? .white : .primary
        case .cyan:
            return isDark ? Color(red: 0.45, green: 0.85, blue: 1.0) : Color(red: 0.02, green: 0.48, blue: 0.76)
        case .gold:
            return isDark ? Color(red: 0.99, green: 0.82, blue: 0.30) : Color(red: 0.65, green: 0.44, blue: 0.02)
        }
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                content()
            }
            .font(.system(size: 14, weight: .bold, design: .rounded))
            .foregroundStyle(textColor)
            .padding(.horizontal, 16)
            .frame(maxWidth: .infinity)
            .frame(height: 44)
            .background(fillColor, in: Capsule())
            .overlay(Capsule().stroke(strokeColor, lineWidth: 1.2))
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .disabled(isDisabled)
        .opacity(isDisabled ? 0.45 : 1.0)
    }
}
