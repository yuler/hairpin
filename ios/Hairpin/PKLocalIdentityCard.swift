import SwiftUI

/// Circular player initial avatar badge (zero Game Center dependency).
struct PKPlayerAvatar: View {
    let photo: UIImage?
    let initial: String
    let tint: Color
    var size: CGFloat = 40
    var isDimmed: Bool = false
    var secondaryText: Color = .secondary

    var body: some View {
        Group {
            if let photo {
                Image(uiImage: photo)
                    .resizable()
                    .scaledToFill()
            } else {
                Text(initial)
                    .font(.system(size: size * 0.4, weight: .black, design: .rounded))
                    .foregroundStyle(isDimmed ? secondaryText : tint)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(tint.opacity(isDimmed ? 0.10 : 0.18))
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .overlay(Circle().stroke(tint.opacity(isDimmed ? 0.25 : 0.55), lineWidth: size > 24 ? 1.2 : 1))
    }

    static func initial(of name: String?, fallback: String) -> String {
        name?.first.map { String($0).uppercased() } ?? fallback
    }
}

/// Editable local driver identity card shown in the PK lobby menu.
struct PKLocalIdentityCard: View {
    let displayName: String
    let isDark: Bool
    let palette: CompanionPalette
    let onEditName: () -> Void

    var body: some View {
        Button(action: onEditName) {
            PhoneGlassCard(isDark: isDark, cornerRadius: 20, padding: 13) {
                HStack(spacing: 12) {
                    PKPlayerAvatar(
                        photo: nil,
                        initial: PKPlayerAvatar.initial(of: displayName, fallback: "D"),
                        tint: palette.accentGold,
                        size: 44
                    )
                    VStack(alignment: .leading, spacing: 2) {
                        Text(displayName)
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                            .foregroundStyle(palette.primaryText)
                            .lineLimit(1)
                        Label("pk_local_driver_subtitle", systemImage: "wifi")
                            .font(.system(size: 12, weight: .medium, design: .rounded))
                            .foregroundStyle(palette.secondaryText)
                    }
                    Spacer(minLength: 8)
                    Image(systemName: "pencil")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(palette.secondaryText)
                }
            }
        }
        .buttonStyle(.plain)
    }
}

/// Prominent cancel button shown while waiting for an opponent.
struct PKCancelWaitingButton: View {
    let isDark: Bool
    let action: () -> Void

    var body: some View {
        PhoneGlassPillButton(variant: .ghost, isDark: isDark, action: action) {
            Label("pk_cancel_waiting", systemImage: "xmark.circle")
        }
    }
}

/// Discovered nearby LAN/AWDL rooms list shown at the top of the Join screen for one-tap connect.
struct PKNearbyRoomsCard: View {
    let rooms: [PKNearbyRoom]
    let isDark: Bool
    let palette: CompanionPalette
    let onSelect: (PKNearbyRoom) -> Void

    var body: some View {
        PhoneGlassCard(isDark: isDark, cornerRadius: 20, accentStroke: palette.accentCyan.opacity(0.45), padding: 12) {
            VStack(alignment: .leading, spacing: 8) {
                Label("pk_nearby_rooms", systemImage: "dot.radiowaves.left.and.right")
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundStyle(palette.accentCyan)

                ForEach(rooms) { room in
                    Button {
                        onSelect(room)
                    } label: {
                        HStack(spacing: 10) {
                            PKPlayerAvatar(
                                photo: nil,
                                initial: PKPlayerAvatar.initial(of: room.hostName, fallback: "H"),
                                tint: palette.accentCyan,
                                size: 32
                            )
                            VStack(alignment: .leading, spacing: 1) {
                                Text(room.hostName)
                                    .font(.system(size: 14, weight: .bold, design: .rounded))
                                    .foregroundStyle(palette.primaryText)
                                Text("LAN · #\(room.roomCode)")
                                    .font(.system(size: 11.5, weight: .semibold, design: .monospaced))
                                    .foregroundStyle(palette.accentCyan)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundStyle(palette.secondaryText)
                        }
                        .padding(.vertical, 4)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}
