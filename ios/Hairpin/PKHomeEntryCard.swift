import SwiftUI

/// Entry card on the portrait Home screen launching the Game Center 1v1 real-time PK lobby.
struct PKHomeEntryCard: View {
    let palette: CompanionPalette
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [palette.accentCyan.opacity(0.22), palette.accentGold.opacity(0.18)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 46, height: 46)
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .stroke(palette.accentCyan.opacity(0.55), lineWidth: 1.2)
                        )
                    Image(systemName: "flag.2.crossed.fill")
                        .font(.system(size: 19, weight: .bold))
                        .foregroundStyle(palette.accentCyan)
                }

                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Text("pk_home_entry_title")
                            .font(.system(size: 16, weight: .heavy, design: .rounded))
                            .foregroundStyle(palette.primaryText)
                            .lineLimit(1)

                        Text("Game Center")
                            .font(.system(size: 10, weight: .bold, design: .rounded))
                            .foregroundStyle(palette.accentGold)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2.5)
                            .background(palette.accentGold.opacity(0.14), in: Capsule())
                            .overlay(Capsule().stroke(palette.accentGold.opacity(0.4), lineWidth: 0.9))
                    }

                    Text("pk_home_entry_sub")
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundStyle(palette.secondaryText)
                        .lineLimit(1)
                }

                Spacer(minLength: 4)

                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(palette.secondaryText)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 13)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(palette.cardBg, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(palette.accentCyan.opacity(0.35), lineWidth: 1.1)
            )
        }
        .buttonStyle(.plain)
    }
}
