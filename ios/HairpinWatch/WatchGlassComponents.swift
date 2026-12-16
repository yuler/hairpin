import SwiftUI

/// Top-left plain text title aligned horizontally with the watchOS top-right system clock.
/// Using `.topBarLeading` with plain `Text` keeps titles left-aligned on the clock row
/// instead of watchOS's default `.navigationTitle` right-aligned placement under the clock.
struct WatchTopLeadingTitleToolbar: ToolbarContent {
    let title: LocalizedStringKey
    let color: Color
    var font: Font = .system(size: 13, weight: .heavy, design: .rounded)

    var body: some ToolbarContent {
        ToolbarItem(placement: .topBarLeading) {
            Text(title)
                .font(font)
                .foregroundStyle(color)
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)
                .offset(y: -3)
        }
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
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: iconSize, weight: .semibold))
                .foregroundStyle(outlineIconColor)
                .frame(width: innerFrame, height: innerFrame)
        }
        .buttonStyle(.glass)
        .buttonBorderShape(.circle)
        .overlay(
            Circle()
                .stroke(outlineStrokeColor, lineWidth: 1.6)
                .allowsHitTesting(false)
        )
        .accessibilityLabel(Text(accessibilityKey))
    }

    private var legacyButton: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: iconSize, weight: .semibold))
                .foregroundStyle(outlineIconColor)
                .frame(width: diameter, height: diameter)
                .background(Color.white.opacity(0.07), in: Circle())
                .overlay(Circle().stroke(outlineStrokeColor, lineWidth: 1.6))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(accessibilityKey))
    }

    private var outlineIconColor: Color {
        switch style {
        case .prominent(let tint, _): tint
        case .glass(_, let iconColor, _): iconColor
        }
    }

    private var outlineStrokeColor: Color {
        switch style {
        case .prominent(let tint, _): tint
        case .glass(let tint, _, let strokeColor): tint ?? strokeColor
        }
    }
}
