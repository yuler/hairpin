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

/// Compact watchOS 26 Liquid Glass button (circle or capsule) using native `.buttonStyle(.glass)`
/// so tap gestures are never swallowed by `.glassEffect(.interactive())` inside `.buttonStyle(.plain)`.
struct WatchGlassCompactButton<Label: View>: View {
    enum ShapeKind {
        case circle
        case capsule
    }

    let shape: ShapeKind
    let strokeColor: Color
    let accessibilityKey: LocalizedStringKey
    let action: () -> Void
    @ViewBuilder let label: () -> Label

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
        switch shape {
        case .circle:
            Button(action: action) {
                label()
                    .frame(width: 18, height: 18)
            }
            .buttonStyle(.glass)
            .buttonBorderShape(.circle)
            .controlSize(.mini)
            .overlay(Circle().stroke(strokeColor, lineWidth: 1).allowsHitTesting(false))
            .accessibilityLabel(Text(accessibilityKey))

        case .capsule:
            Button(action: action) {
                label()
                    .padding(.horizontal, 4)
                    .frame(minHeight: 18)
            }
            .buttonStyle(.glass)
            .buttonBorderShape(.capsule)
            .controlSize(.mini)
            .overlay(Capsule().stroke(strokeColor, lineWidth: 1).allowsHitTesting(false))
            .accessibilityLabel(Text(accessibilityKey))
        }
    }

    @ViewBuilder
    private var legacyButton: some View {
        switch shape {
        case .circle:
            Button(action: action) {
                label()
                    .frame(width: 30, height: 30)
                    .background(.ultraThinMaterial, in: Circle())
                    .overlay(Circle().stroke(strokeColor, lineWidth: 1))
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text(accessibilityKey))

        case .capsule:
            Button(action: action) {
                label()
                    .padding(.horizontal, 8)
                    .frame(minWidth: 30, minHeight: 26)
                    .background(.ultraThinMaterial, in: Capsule())
                    .overlay(Capsule().stroke(strokeColor, lineWidth: 1))
                    .contentShape(Capsule())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text(accessibilityKey))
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
