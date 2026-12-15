import HairpinKit
import SwiftUI

struct CompanionHomeView: View {
    let store: CompanionStore
    let syncManager: PhoneSyncManager

    @State private var slots: [TrackSlot]
    @State private var tracks: [String: DailyTouge]

    init(store: CompanionStore, syncManager: PhoneSyncManager) {
        self.store = store
        self.syncManager = syncManager
        let initialSlots = TrackSlot.allSlots(for: .now)
        var initialTracks: [String: DailyTouge] = [:]
        for slot in initialSlots {
            initialTracks[slot.id] = slot.generateTrack()
        }
        self._slots = State(initialValue: initialSlots)
        self._tracks = State(initialValue: initialTracks)
    }

    private var isDark: Bool { store.theme == .dark }

    private var bgColor: Color {
        isDark ? Color.black : Color(red: 247 / 255, green: 247 / 255, blue: 245 / 255)
    }

    private var cardBg: Color {
        isDark ? Color(red: 20 / 255, green: 20 / 255, blue: 23 / 255) : Color.white
    }

    private var cardStroke: Color {
        isDark ? Color.white.opacity(0.10) : Color.black.opacity(0.08)
    }

    private var primaryText: Color {
        isDark ? Color.white : Color(red: 17 / 255, green: 17 / 255, blue: 20 / 255)
    }

    private var secondaryText: Color {
        isDark ? Color(red: 152 / 255, green: 152 / 255, blue: 159 / 255) : Color(red: 99 / 255, green: 99 / 255, blue: 106 / 255)
    }

    private var accentCyan: Color {
        isDark ? Color(red: 56 / 255, green: 189 / 255, blue: 248 / 255) : Color(red: 2 / 255, green: 132 / 255, blue: 199 / 255)
    }

    private var accentGold: Color {
        isDark ? Color(red: 251 / 255, green: 191 / 255, blue: 36 / 255) : Color(red: 217 / 255, green: 119 / 255, blue: 6 / 255)
    }

    private var accentGreen: Color {
        isDark ? Color(red: 48 / 255, green: 209 / 255, blue: 88 / 255) : Color(red: 21 / 255, green: 128 / 255, blue: 61 / 255)
    }

    private var accentRed: Color {
        isDark ? Color(red: 255 / 255, green: 69 / 255, blue: 58 / 255) : Color(red: 220 / 255, green: 38 / 255, blue: 38 / 255)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    watchStatusCard
                    settingsCard
                    tracksSection
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .padding(.bottom, 32)
            }
            .background(bgColor.ignoresSafeArea())
            .navigationTitle("Hairpin")
            .navigationBarTitleDisplayMode(.large)
        }
        .tint(accentCyan)
    }

    // MARK: - Watch Connection Status

    private var watchStatusCard: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(statusTint.opacity(0.16))
                    .frame(width: 44, height: 44)
                Image(systemName: "applewatch")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(statusTint)
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(statusTitleKey)
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundStyle(primaryText)
                Text(statusSubtitleKey)
                    .font(.system(size: 12, weight: .regular, design: .rounded))
                    .foregroundStyle(secondaryText)
            }

            Spacer(minLength: 8)

            Button {
                syncManager.push(store.makeSyncPayload())
            } label: {
                Image(systemName: "arrow.triangle.2.circlepath")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(accentCyan)
                    .padding(9)
                    .background(accentCyan.opacity(0.14), in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text("sync_now"))
        }
        .padding(14)
        .background(cardBg, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(cardStroke, lineWidth: 1)
        )
    }

    private var statusTint: Color {
        if syncManager.isReachable { return accentGreen }
        if syncManager.isPaired && syncManager.isWatchAppInstalled { return accentCyan }
        return secondaryText
    }

    private var statusTitleKey: LocalizedStringKey {
        if syncManager.isReachable { return "watch_status_connected" }
        if syncManager.isPaired && syncManager.isWatchAppInstalled { return "watch_status_paired" }
        if syncManager.isPaired { return "watch_status_not_installed" }
        return "watch_status_unpaired"
    }

    private var statusSubtitleKey: LocalizedStringKey {
        if syncManager.isReachable { return "watch_status_connected_sub" }
        if syncManager.isPaired && syncManager.isWatchAppInstalled { return "watch_status_paired_sub" }
        if syncManager.isPaired { return "watch_status_not_installed_sub" }
        return "watch_status_unpaired_sub"
    }

    // MARK: - Synced Watch Settings

    private var settingsCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 2) {
                Text("section_watch_settings")
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundStyle(primaryText)
                Text("section_watch_settings_sub")
                    .font(.system(size: 12, weight: .regular, design: .rounded))
                    .foregroundStyle(secondaryText)
            }

            // Theme: 1-line row (Label left, Moon / Sun pure icons right)
            settingRow(title: "settings_theme") {
                inlineSegmented {
                    iconSegmentButton(
                        systemImage: "moon.fill",
                        labelKey: "theme_dark_full",
                        isSelected: store.theme == .dark,
                        accent: accentCyan
                    ) {
                        store.setTheme(.dark)
                        syncManager.push(store.makeSyncPayload())
                    }
                    iconSegmentButton(
                        systemImage: "sun.max.fill",
                        labelKey: "theme_light_full",
                        isSelected: store.theme == .light,
                        accent: accentCyan
                    ) {
                        store.setTheme(.light)
                        syncManager.push(store.makeSyncPayload())
                    }
                }
            }

            Divider().overlay(cardStroke)

            // Language: 1-line row (Label left, Globe + Flags right)
            settingRow(title: "settings_language") {
                inlineSegmented {
                    iconSegmentButton(
                        systemImage: "globe",
                        labelKey: "lang_system",
                        isSelected: store.language == .system,
                        accent: accentCyan
                    ) {
                        store.setLanguage(.system)
                        syncManager.push(store.makeSyncPayload())
                    }
                    flagSegmentButton(
                        flag: "🇨🇳",
                        labelKey: "lang_zh",
                        isSelected: store.language == .zhHans,
                        accent: accentCyan
                    ) {
                        store.setLanguage(.zhHans)
                        syncManager.push(store.makeSyncPayload())
                    }
                    flagSegmentButton(
                        flag: "🇺🇸",
                        labelKey: "lang_en",
                        isSelected: store.language == .en,
                        accent: accentCyan
                    ) {
                        store.setLanguage(.en)
                        syncManager.push(store.makeSyncPayload())
                    }
                }
            }

            Divider().overlay(cardStroke)

            // Control Mode: 1-line row (Label left, Icon + ultra-short text right)
            settingRow(title: "settings_control") {
                inlineSegmented {
                    iconTextSegmentButton(
                        systemImage: "digitalcrown.arrow.clockwise",
                        title: "mode_crown_short",
                        isSelected: store.controlMode == .crown,
                        accent: accentCyan
                    ) {
                        store.setControlMode(.crown)
                        syncManager.push(store.makeSyncPayload())
                    }
                    iconTextSegmentButton(
                        systemImage: "arrow.triangle.2.circlepath",
                        title: "mode_roll_short",
                        isSelected: store.controlMode == .roll,
                        accent: accentGold
                    ) {
                        store.setControlMode(.roll)
                        syncManager.push(store.makeSyncPayload())
                    }
                }
            }
        }
        .padding(16)
        .background(cardBg, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(cardStroke, lineWidth: 1)
        )
    }

    private func settingRow<Control: View>(
        title: LocalizedStringKey,
        @ViewBuilder control: () -> Control
    ) -> some View {
        HStack(spacing: 12) {
            Text(title)
                .font(.system(size: 14, weight: .semibold, design: .rounded))
                .foregroundStyle(primaryText)
                .lineLimit(1)

            Spacer(minLength: 8)

            control()
        }
    }

    private func inlineSegmented<Content: View>(
        @ViewBuilder content: () -> Content
    ) -> some View {
        HStack(spacing: 3) {
            content()
        }
        .padding(3)
        .background(bgColor.opacity(0.75), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .stroke(cardStroke, lineWidth: 1)
        )
    }

    private func iconSegmentButton(
        systemImage: String,
        labelKey: LocalizedStringKey,
        isSelected: Bool,
        accent: Color,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(isSelected ? accent : secondaryText)
                .frame(minWidth: 38, minHeight: 30)
                .background(
                    isSelected ? accent.opacity(0.16) : Color.clear,
                    in: RoundedRectangle(cornerRadius: 8, style: .continuous)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .stroke(isSelected ? accent.opacity(0.55) : Color.clear, lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(labelKey))
    }

    private func flagSegmentButton(
        flag: String,
        labelKey: LocalizedStringKey,
        isSelected: Bool,
        accent: Color,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Text(flag)
                .font(.system(size: 16))
                .frame(minWidth: 38, minHeight: 30)
                .background(
                    isSelected ? accent.opacity(0.16) : Color.clear,
                    in: RoundedRectangle(cornerRadius: 8, style: .continuous)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .stroke(isSelected ? accent.opacity(0.55) : Color.clear, lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(labelKey))
    }

    private func iconTextSegmentButton(
        systemImage: String,
        title: LocalizedStringKey,
        isSelected: Bool,
        accent: Color,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Image(systemName: systemImage)
                    .font(.system(size: 12, weight: .semibold))
                Text(title)
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .lineLimit(1)
            }
            .foregroundStyle(isSelected ? accent : secondaryText)
            .padding(.horizontal, 10)
            .frame(minHeight: 30)
            .background(
                isSelected ? accent.opacity(0.16) : Color.clear,
                in: RoundedRectangle(cornerRadius: 8, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .stroke(isSelected ? accent.opacity(0.55) : Color.clear, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Tracks & Synced Best Scores

    private var tracksSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("section_tracks")
                .font(.system(size: 16, weight: .bold, design: .rounded))
                .foregroundStyle(primaryText)
                .padding(.horizontal, 2)

            ForEach(slots) { slot in
                trackRow(for: slot)
            }
        }
    }

    private func trackRow(for slot: TrackSlot) -> some View {
        let track = tracks[slot.id] ?? slot.generateTrack()
        let record = store.bestRecords[slot.id]

        return HStack(spacing: 12) {
            CompanionMiniTrackView(
                track: track,
                trace: record?.bestTrace,
                isDark: isDark,
                gold: accentGold,
                green: accentGreen,
                red: accentRed
            )
            .frame(width: 78, height: 52)
            .background(bgColor.opacity(0.75), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .stroke(cardStroke, lineWidth: 1)
            )

            VStack(alignment: .leading, spacing: 3) {
                trackTitle(for: slot)

                Text(slot.shortTag)
                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                    .foregroundStyle(secondaryText)
            }

            Spacer(minLength: 8)

            VStack(alignment: .trailing, spacing: 2) {
                Text(record.map { $0.bestScore.formatted(.number.grouping(.automatic)) } ?? "--")
                    .font(.system(size: 16, weight: .heavy, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(record != nil ? accentGold : secondaryText)

                Text("best_score_label")
                    .font(.system(size: 10, weight: .medium, design: .rounded))
                    .foregroundStyle(secondaryText)
            }
        }
        .padding(12)
        .background(cardBg, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(cardStroke, lineWidth: 1)
        )
    }

    @ViewBuilder
    private func trackTitle(for slot: TrackSlot) -> some View {
        switch slot {
        case .daily(let seed):
            Text("daily_touge_title \(seed.shortTag)")
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundStyle(primaryText)
        case .curated(let stage):
            HStack(spacing: 5) {
                Text(stage.badgeTag)
                    .font(.system(size: 10, weight: .heavy, design: .monospaced))
                    .foregroundStyle(accentCyan)
                    .padding(.horizontal, 5)
                    .padding(.vertical, 2)
                    .background(accentCyan.opacity(0.15), in: Capsule())
                Text(LocalizedStringKey(stage.titleKey))
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundStyle(primaryText)
            }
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
