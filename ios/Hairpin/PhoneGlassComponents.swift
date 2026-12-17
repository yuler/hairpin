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
