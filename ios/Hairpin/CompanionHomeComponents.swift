import HairpinKit
import SwiftUI

/// Per-`InputSource` personal best filter pill bar shown above the Campaign & Score Attack lists.
struct HomePBSourceFilterBar: View {
    let sources: [InputSource]
    @Binding var selectedSource: InputSource
    let palette: CompanionPalette

    var body: some View {
        HStack(spacing: 8) {
            Text("home_pb_source_label")
                .font(.system(size: 11, weight: .bold, design: .rounded))
                .foregroundStyle(palette.secondaryText)

            Spacer(minLength: 4)

            HStack(spacing: 6) {
                ForEach(sources, id: \.self) { source in
                    let isSelected = selectedSource == source
                    let tint = pbTint(for: source)
                    Button {
                        selectedSource = source
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: source.iconName)
                                .font(.system(size: 10, weight: .bold))
                            Text(source.badgeTitleKey)
                                .font(.system(size: 11, weight: .bold, design: .rounded))
                        }
                        .foregroundStyle(isSelected ? tint : palette.secondaryText)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5)
                        .background(
                            isSelected ? tint.opacity(0.16) : palette.cardBg,
                            in: Capsule()
                        )
                        .overlay(
                            Capsule().stroke(
                                isSelected ? tint.opacity(0.55) : palette.cardStroke,
                                lineWidth: 1
                            )
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func pbTint(for source: InputSource) -> Color {
        switch source {
        case .phoneTouch: palette.accentCyan
        case .phoneTilt: palette.accentGold
        case .watchRemote, .watchCrown, .watchRoll: palette.accentGreen
        }
    }
}
