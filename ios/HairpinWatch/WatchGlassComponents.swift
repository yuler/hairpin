import SwiftUI

/// Top-left plain text title aligned horizontally with the watchOS top-right system clock.
/// On watchOS 26+, hides the shared Liquid Glass toolbar background so text renders cleanly
/// without a circular platter and without pushing content right-aligned under the clock.
struct WatchTopLeadingTitleToolbar: ToolbarContent {
    let title: LocalizedStringKey
    let color: Color
    var font: Font = .system(size: 13, weight: .heavy, design: .rounded)

    @ToolbarContentBuilder
    var body: some ToolbarContent {
        if #available(watchOS 26.0, *) {
            ToolbarItem(placement: .topBarLeading) {
                titleLabel
            }
            .sharedBackgroundVisibility(.hidden)
        } else {
            ToolbarItem(placement: .topBarLeading) {
                titleLabel
            }
        }
    }

    private var titleLabel: some View {
        Text(title)
            .font(font)
            .foregroundStyle(color)
            .lineLimit(1)
            .fixedSize(horizontal: true, vertical: false)
    }
}

/// Interactive circular Liquid Glass surface (watchOS 26+) with ultra-thin material fallback.
struct WatchLiquidGlassCircleModifier: ViewModifier {
    let strokeColor: Color

    func body(content: Content) -> some View {
        if #available(watchOS 26.0, *) {
            content
                .glassEffect(.regular.interactive(), in: Circle())
        } else {
            content
                .background(.ultraThinMaterial, in: Circle())
                .overlay(Circle().stroke(strokeColor, lineWidth: 1))
        }
    }
}

/// Standard watchOS 26 circular Liquid Glass icon button (prominent or regular glass),
/// with clean translucent / tinted circle fallbacks on watchOS < 26.
struct WatchGlassIconButton: View {
    enum Style {
        case prominent(tint: Color, iconColor: Color)
        case glass(tint: Color?, iconColor: Color, strokeColor: Color)
    }

    let systemName: String
    let iconSize: CGFloat
    let diameter: CGFloat
    let style: Style
    let accessibilityKey: LocalizedStringKey
    let action: () -> Void

    var body: some View {
        if #available(watchOS 26.0, *) {
            watchOS26Button
        } else {
            legacyButton
        }
    }

    @available(watchOS 26.0, *)
    @ViewBuilder
    private var watchOS26Button: some View {
        let innerFrame = max(24, diameter - 16)
        switch style {
        case .prominent(let tint, let iconColor):
            Button(action: action) {
                Image(systemName: systemName)
                    .font(.system(size: iconSize, weight: .bold))
                    .foregroundStyle(iconColor)
                    .frame(width: innerFrame, height: innerFrame)
            }
            .buttonStyle(.glassProminent)
            .buttonBorderShape(.circle)
            .tint(tint)
            .accessibilityLabel(Text(accessibilityKey))

        case .glass(let tint, let iconColor, _):
            let button = Button(action: action) {
                Image(systemName: systemName)
                    .font(.system(size: iconSize, weight: .bold))
                    .foregroundStyle(iconColor)
                    .frame(width: innerFrame, height: innerFrame)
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
                .overlay(Circle().stroke(legacyStroke, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(accessibilityKey))
    }

    private var legacyIconColor: Color {
        switch style {
        case .prominent(_, let iconColor): iconColor
        case .glass(_, let iconColor, _): iconColor
        }
    }

    private var legacyBackground: AnyShapeStyle {
        switch style {
        case .prominent(let tint, _):
            AnyShapeStyle(tint)
        case .glass(let tint, _, _):
            if let tint {
                AnyShapeStyle(tint.opacity(0.18))
            } else {
                AnyShapeStyle(.ultraThinMaterial)
            }
        }
    }

    private var legacyStroke: Color {
        switch style {
        case .prominent:
            .clear
        case .glass(let tint, _, let strokeColor):
            tint?.opacity(0.45) ?? strokeColor
        }
    }
}
