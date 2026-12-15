import HairpinKit
import SwiftUI

struct HomeView: View {
    private static let settingsPageID = "__settings__"

    @Environment(\.hpTheme) private var palette

    let slots: [TrackSlot]
    let tracks: [String: DailyTouge]
    let bestRecords: [String: TrackBestRecord]
    @Binding var selectedSlotID: String
    let preferences: HairpinPreferences
    let isPhoneReachable: Bool
    let onStart: () -> Void
    let onSelectTheme: (AppTheme) -> Void
    let onSelectLanguage: (AppLanguage) -> Void
    let onSelectMode: (ControlMode) -> Void
    let onOpenOnboarding: () -> Void

    @State private var selectedPageID: String
    @State private var crownSpin: Double = 0
    @State private var didTriggerCrownStart: Bool = false

    init(
        slots: [TrackSlot],
        tracks: [String: DailyTouge],
        bestRecords: [String: TrackBestRecord],
        selectedSlotID: Binding<String>,
        preferences: HairpinPreferences,
        isPhoneReachable: Bool,
        onStart: @escaping () -> Void,
        onSelectTheme: @escaping (AppTheme) -> Void,
        onSelectLanguage: @escaping (AppLanguage) -> Void,
        onSelectMode: @escaping (ControlMode) -> Void,
        onOpenOnboarding: @escaping () -> Void
    ) {
        self.slots = slots
        self.tracks = tracks
        self.bestRecords = bestRecords
        self._selectedSlotID = selectedSlotID
        self.preferences = preferences
        self.isPhoneReachable = isPhoneReachable
        self.onStart = onStart
        self.onSelectTheme = onSelectTheme
        self.onSelectLanguage = onSelectLanguage
        self.onSelectMode = onSelectMode
        self.onOpenOnboarding = onOpenOnboarding
        self._selectedPageID = State(initialValue: selectedSlotID.wrappedValue)
    }

    private var isOnSettingsPage: Bool {
        selectedPageID == Self.settingsPageID
    }

    var body: some View {
        TabView(selection: $selectedPageID) {
            ForEach(slots) { slot in
                stageCard(for: slot)
                    .tag(slot.id)
            }

            WatchSettingsView(
                preferences: preferences,
                isPhoneReachable: isPhoneReachable,
                onSelectTheme: onSelectTheme,
                onSelectLanguage: onSelectLanguage,
                onSelectMode: onSelectMode,
                onOpenOnboarding: onOpenOnboarding
            )
            .tag(Self.settingsPageID)
        }
        .tabViewStyle(.page(indexDisplayMode: .automatic))
        .background(palette.background)
        .focusable(!isOnSettingsPage)
        .digitalCrownRotation(
            $crownSpin,
            from: -100,
            through: 100,
            sensitivity: .medium,
            isContinuous: true,
            isHapticFeedbackEnabled: false
        )
        .onChange(of: crownSpin) { _, newValue in
            guard !isOnSettingsPage, !didTriggerCrownStart, abs(newValue) >= 0.45 else { return }
            didTriggerCrownStart = true
            WatchHaptics.play(.driftStart)
            onStart()
        }
        .onChange(of: selectedPageID) { _, newPage in
            crownSpin = 0
            didTriggerCrownStart = false
            if newPage != Self.settingsPageID {
                selectedSlotID = newPage
            }
        }
        .onChange(of: selectedSlotID) { _, newSlot in
            if !isOnSettingsPage && selectedPageID != newSlot {
                selectedPageID = newSlot
            }
        }
        .onAppear {
            crownSpin = 0
            didTriggerCrownStart = false
            if !isOnSettingsPage {
                selectedPageID = selectedSlotID
            }
        }
    }

    private func stageCard(for slot: TrackSlot) -> some View {
        let track = tracks[slot.id] ?? slot.generateTrack()
        let bestRecord = bestRecords[slot.id]
        let mode = preferences.controlMode

        return VStack(spacing: 6) {
            // Top bar: Track title + gold best score
            HStack(spacing: 4) {
                titleView(for: slot)

                Spacer(minLength: 4)

                Text(bestRecord.map { HPFormat.score($0.bestScore) } ?? "--")
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(palette.gold)
            }

            // Borderless mini-track silhouette with golden best trace
            MiniTrackView(
                track: track,
                trace: bestRecord?.bestTrace,
                goldHighlight: true,
                borderless: true
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(Rectangle())
            .onTapGesture(perform: onStart)

            // Primary cyan CTA button
            Button(action: onStart) {
                Text("start_cta")
                    .font(.system(size: 12, weight: .heavy, design: .rounded))
                    .foregroundStyle(palette.cyanButtonInk)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background(palette.cyan, in: Capsule())
            }
            .buttonStyle(.plain)

            // Bottom mode badge + quick mode toggle
            HStack(spacing: 8) {
                Text(mode == .crown ? "mode_crown_badge" : "mode_roll_badge")
                    .font(.system(size: 10, weight: .bold, design: .rounded))
                    .foregroundStyle(mode == .crown ? palette.cyan : palette.gold)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(
                        (mode == .crown ? palette.cyan : palette.gold).opacity(0.18),
                        in: Capsule()
                    )

                Button {
                    onSelectMode(mode.toggled)
                } label: {
                    Text(mode == .crown ? "switch_to_roll" : "switch_to_crown")
                        .font(.system(size: 10, weight: .semibold, design: .rounded))
                        .foregroundStyle(palette.dim)
                }
                .buttonStyle(.plain)
            }
            .padding(.top, 1)
        }
        .padding(.horizontal, 12)
        .padding(.top, 10)
        .padding(.bottom, 16)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(palette.background)
    }

    @ViewBuilder
    private func titleView(for slot: TrackSlot) -> some View {
        switch slot {
        case .daily(let seed):
            Text("daily_touge_title \(seed.shortTag)")
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .foregroundStyle(palette.dim)
                .lineLimit(1)
                .minimumScaleFactor(0.8)

        case .curated(let stage):
            HStack(spacing: 4) {
                Text(stage.badgeTag)
                    .font(.system(size: 9, weight: .heavy, design: .monospaced))
                    .foregroundStyle(palette.cyan)
                    .padding(.horizontal, 4)
                    .padding(.vertical, 1)
                    .background(palette.cyan.opacity(0.16), in: Capsule())

                Text(LocalizedStringKey(stage.titleKey))
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .foregroundStyle(palette.dim)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
        }
    }
}
