import HairpinKit
import SwiftUI

/// Color palette for the iPhone Companion app (adapts to Dark OLED and Light Ink).
struct CompanionPalette {
    let isDark: Bool

    var bgColor: Color {
        isDark ? Color.black : Color(red: 247 / 255, green: 247 / 255, blue: 245 / 255)
    }

    var cardBg: Color {
        isDark ? Color(red: 20 / 255, green: 20 / 255, blue: 23 / 255) : Color.white
    }

    var cardStroke: Color {
        isDark ? Color.white.opacity(0.10) : Color.black.opacity(0.08)
    }

    var primaryText: Color {
        isDark ? Color.white : Color(red: 17 / 255, green: 17 / 255, blue: 20 / 255)
    }

    var secondaryText: Color {
        isDark ? Color(red: 152 / 255, green: 152 / 255, blue: 159 / 255) : Color(red: 99 / 255, green: 99 / 255, blue: 106 / 255)
    }

    var accentCyan: Color {
        isDark ? Color(red: 56 / 255, green: 189 / 255, blue: 248 / 255) : Color(red: 2 / 255, green: 132 / 255, blue: 199 / 255)
    }

    var accentGold: Color {
        isDark ? Color(red: 251 / 255, green: 191 / 255, blue: 36 / 255) : Color(red: 217 / 255, green: 119 / 255, blue: 6 / 255)
    }

    var accentGreen: Color {
        isDark ? Color(red: 48 / 255, green: 209 / 255, blue: 88 / 255) : Color(red: 21 / 255, green: 128 / 255, blue: 61 / 255)
    }

    var accentRed: Color {
        isDark ? Color(red: 255 / 255, green: 69 / 255, blue: 58 / 255) : Color(red: 220 / 255, green: 38 / 255, blue: 38 / 255)
    }
}

/// Track list & miniature track silhouette previews for the iPhone Companion app.
struct CompanionTracksSection: View {
    let slots: [TrackSlot]
    let tracks: [String: DailyTouge]
    let personalBests: PersonalBestStore
    let selectedInputSource: InputSource
    let selectedDurationMinutes: Int
    let isWatchPaired: Bool
    let palette: CompanionPalette
    let onSelectDurationMinutes: (Int) -> Void
    let onStartTrack: (TrackSlot, InputSource) -> Void

    private var sourceAccent: Color {
        switch selectedInputSource {
        case .phoneTouch: palette.accentCyan
        case .phoneTilt: palette.accentGold
        case .watchRemote, .watchCrown, .watchRoll: palette.accentGreen
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Text("section_tracks")
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundStyle(palette.primaryText)
                    .lineLimit(1)
                    .frame(height: 22, alignment: .leading)

                Spacer(minLength: 6)

                durationSelectorBar
            }
            .padding(.horizontal, 2)

            ForEach(slots) { slot in
                trackRow(for: slot)
            }
        }
    }

    private var durationSelectorBar: some View {
        HStack(spacing: 4) {
            ForEach(HairpinPreferences.scoreAttackDurationMinuteSteps, id: \.self) { mins in
                let isSelected = mins == selectedDurationMinutes
                Button {
                    onSelectDurationMinutes(mins)
                } label: {
                    Text("\(mins)m")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(isSelected ? Color.black : palette.secondaryText)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(
                            isSelected ? palette.accentCyan : palette.cardBg,
                            in: Capsule()
                        )
                        .overlay(
                            Capsule().stroke(
                                isSelected ? palette.accentCyan : palette.cardStroke,
                                lineWidth: 1
                            )
                        )
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func trackRow(for slot: TrackSlot) -> some View {
        let track = tracks[slot.id] ?? slot.generateTrack(durationSeconds: Double(selectedDurationMinutes) * 60.0)
        let pbKey = slot.scoreAttackStorageKey(durationMinutes: selectedDurationMinutes)
        let record = personalBests.record(for: pbKey, source: selectedInputSource)
        let previewTrace = record?.bestTrace ?? personalBests.highestRecord(for: pbKey)?.bestTrace

        return Button {
            onStartTrack(slot, selectedInputSource)
        } label: {
            HStack(spacing: 12) {
                CompanionMiniTrackView(
                    track: track,
                    trace: previewTrace,
                    isDark: palette.isDark,
                    gold: palette.accentGold,
                    green: palette.accentGreen,
                    red: palette.accentRed
                )
                .frame(width: 78, height: 52)
                .background(palette.bgColor.opacity(0.75), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .stroke(palette.cardStroke, lineWidth: 1)
                )

                VStack(alignment: .leading, spacing: 5) {
                    trackTitle(for: slot)

                    if !track.mechanicTags.isEmpty {
                        MechanicTagsRow(tags: track.mechanicTags, palette: palette)
                    }

                    HStack(spacing: 6) {
                        HStack(spacing: 3) {
                            Image(systemName: selectedInputSource.iconName)
                                .font(.system(size: 9.5, weight: .bold))
                            Text(selectedInputSource.badgeTitleKey)
                                .font(.system(size: 10, weight: .bold, design: .rounded))
                        }
                        .foregroundStyle(sourceAccent)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(sourceAccent.opacity(0.14), in: Capsule())

                        Text(record.map { $0.bestScore.formatted(.number.grouping(.automatic)) } ?? "--")
                            .font(.system(size: 12, weight: .bold, design: .monospaced))
                            .monospacedDigit()
                            .foregroundStyle(record != nil ? palette.accentGold : palette.secondaryText)
                            .lineLimit(1)
                    }
                }

                Spacer(minLength: 8)

                Image(systemName: "play.fill")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(sourceAccent)
                    .frame(width: 34, height: 34)
                    .background(sourceAccent.opacity(0.14), in: Circle())
                    .overlay(Circle().stroke(sourceAccent.opacity(0.35), lineWidth: 1))
            }
            .padding(12)
            .background(palette.cardBg, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(palette.cardStroke, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .contextMenu {
            if isWatchPaired && selectedInputSource != .watchRemote {
                Button {
                    onStartTrack(slot, .watchRemote)
                } label: {
                    Label("mode_remote_play_title", systemImage: "applewatch")
                }
            }
        }
    }

    @ViewBuilder
    private func trackTitle(for slot: TrackSlot) -> some View {
        switch slot {
        case .daily(let seed):
            Text("daily_touge_title \(seed.shortTag)")
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundStyle(palette.primaryText)
                .lineLimit(1)
                .minimumScaleFactor(0.85)
        case .curated(let stage):
            HStack(spacing: 5) {
                Text(stage.badgeTag)
                    .font(.system(size: 10, weight: .heavy, design: .monospaced))
                    .foregroundStyle(palette.accentCyan)
                    .padding(.horizontal, 5)
                    .padding(.vertical, 2)
                    .background(palette.accentCyan.opacity(0.15), in: Capsule())
                Text(LocalizedStringKey(stage.titleKey))
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundStyle(palette.primaryText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
            }
        case .campaign(let levelNumber):
            Text("L\(levelNumber)")
                .font(.system(size: 14, weight: .bold, design: .monospaced))
                .foregroundStyle(palette.primaryText)
                .lineLimit(1)
        }
    }
}

/// Miniature track silhouette preview for the iPhone Companion track list.
private struct CompanionMiniTrackView: View {
    let track: DailyTouge
    let trace: [TraceSample]?
    let isDark: Bool
    let gold: Color
    let green: Color
    let red: Color

    var body: some View {
        Canvas { context, size in
            let pts = track.normalizedMiniPoints(count: 56)
            guard pts.count >= 2 else { return }

            let pad: CGFloat = 9
            let drawW = max(10, size.width - pad * 2)
            let drawH = max(10, size.height - pad * 2)

            func mapPoint(_ p: Vec2) -> CGPoint {
                CGPoint(x: pad + CGFloat(p.x) * drawW, y: pad + CGFloat(p.y) * drawH)
            }

            var path = Path()
            path.move(to: mapPoint(pts[0]))
            for p in pts.dropFirst() {
                path.addLine(to: mapPoint(p))
            }

            context.stroke(
                path,
                with: .color(isDark ? Color.white.opacity(0.20) : Color.black.opacity(0.14)),
                style: StrokeStyle(lineWidth: 6, lineCap: .round, lineJoin: .round)
            )

            if let trace, trace.count >= 2 {
                for idx in 1..<trace.count {
                    let a = trace[idx - 1]
                    let b = trace[idx]
                    var seg = Path()
                    seg.move(to: mapPoint(Vec2(x: a.x, y: a.y)))
                    seg.addLine(to: mapPoint(Vec2(x: b.x, y: b.y)))
                    let color = (a.isApex || b.isApex)
                        ? gold
                        : (isDark ? Color.white.opacity(0.85) : Color.black.opacity(0.75))
                    context.stroke(seg, with: .color(color), style: StrokeStyle(lineWidth: 1.8, lineCap: .round))
                }
            } else {
                context.stroke(
                    path,
                    with: .color(gold),
                    style: StrokeStyle(lineWidth: 1.8, lineCap: .round, lineJoin: .round)
                )
            }

            let start = mapPoint(pts[0])
            let end = mapPoint(pts[pts.count - 1])
            let r: CGFloat = 2.6
            context.fill(Path(ellipseIn: CGRect(x: start.x - r, y: start.y - r, width: r * 2, height: r * 2)), with: .color(green))
            context.fill(Path(ellipseIn: CGRect(x: end.x - r, y: end.y - r, width: r * 2, height: r * 2)), with: .color(red))
        }
    }
}
