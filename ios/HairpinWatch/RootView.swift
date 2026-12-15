import HairpinKit
import SwiftUI

private enum AppScreen {
    case onboarding
    case home
    case ready
    case running(neutralRoll: Double)
    case result(summary: RunSummary, isNewBest: Bool)
}

struct RootView: View {
    @State private var screen: AppScreen
    @State private var slots: [TrackSlot]
    @State private var tracks: [String: DailyTouge]
    @State private var selectedSlotID: String
    @State private var store: TrackRecordStore
    @State private var rollMonitor = WristRollMonitor()
    @State private var syncManager = WatchSyncManager()

    init() {
        let initialSlots = TrackSlot.allSlots(for: .now)
        var initialTracks: [String: DailyTouge] = [:]
        for slot in initialSlots {
            initialTracks[slot.id] = slot.generateTrack()
        }
        let initialStore = TrackRecordStore(slots: initialSlots)
        self._slots = State(initialValue: initialSlots)
        self._tracks = State(initialValue: initialTracks)
        self._selectedSlotID = State(initialValue: initialSlots[0].id)
        self._store = State(initialValue: initialStore)
        self._screen = State(initialValue: initialStore.hasCompletedOnboarding ? .home : .onboarding)
    }

    private var activeSlot: TrackSlot {
        slots.first { $0.id == selectedSlotID } ?? slots[0]
    }

    private var activeTrack: DailyTouge {
        tracks[activeSlot.id] ?? activeSlot.generateTrack()
    }

    var body: some View {
        let palette = HPThemePalette.palette(for: store.theme)

        ZStack {
            palette.background.ignoresSafeArea()

            Group {
                switch screen {
                case .onboarding:
                    OnboardingView(
                        initialMode: store.controlMode,
                        rollMonitor: rollMonitor,
                        onSelectMode: { mode in
                            store.setControlMode(mode)
                            syncManager.push(store.makeSyncPayload())
                        },
                        onComplete: {
                            store.hasCompletedOnboarding = true
                            screen = .home
                        }
                    )

                case .home:
                    HomeView(
                        slots: slots,
                        tracks: tracks,
                        bestRecords: store.bestRecords,
                        selectedSlotID: $selectedSlotID,
                        preferences: store.preferences,
                        isPhoneReachable: syncManager.isReachable,
                        onStart: {
                            refreshDailyTrackIfNeeded()
                            screen = .ready
                        },
                        onSelectTheme: { theme in
                            store.setTheme(theme)
                            syncManager.push(store.makeSyncPayload())
                        },
                        onSelectLanguage: { language in
                            store.setLanguage(language)
                            syncManager.push(store.makeSyncPayload())
                        },
                        onSelectMode: { mode in
                            store.setControlMode(mode)
                            syncManager.push(store.makeSyncPayload())
                        },
                        onOpenOnboarding: {
                            screen = .onboarding
                        }
                    )

                case .ready:
                    ReadyView(
                        mode: store.controlMode,
                        rollMonitor: rollMonitor,
                        onLaunch: { neutralRoll in
                            screen = .running(neutralRoll: neutralRoll)
                        }
                    )

                case .running(let neutralRoll):
                    RunView(
                        track: activeTrack,
                        mode: store.controlMode,
                        neutralRoll: neutralRoll,
                        rollMonitor: rollMonitor,
                        onFinish: { summary in
                            let isNewBest = store.record(summary: summary, for: activeSlot)
                            if isNewBest {
                                syncManager.push(store.makeSyncPayload())
                            }
                            screen = .result(summary: summary, isNewBest: isNewBest)
                        }
                    )

                case .result(let summary, let isNewBest):
                    ResultView(
                        slot: activeSlot,
                        track: activeTrack,
                        summary: summary,
                        isNewBest: isNewBest,
                        currentMode: store.controlMode,
                        onRaceAgain: {
                            refreshDailyTrackIfNeeded()
                            screen = .ready
                        },
                        onBackHome: {
                            refreshDailyTrackIfNeeded()
                            screen = .home
                        },
                        onToggleMode: {
                            store.setControlMode(store.controlMode.toggled)
                            syncManager.push(store.makeSyncPayload())
                        }
                    )
                }
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .environment(\.hpTheme, palette)
        .environment(\.locale, store.language.resolvedLocale)
        .preferredColorScheme(store.theme == .dark ? .dark : .light)
        .onAppear {
            syncManager.activate { incoming in
                store.applySyncedPayload(incoming)
            }
            syncManager.push(store.makeSyncPayload())
        }
    }

    private func refreshDailyTrackIfNeeded() {
        let today = DailySeed.forDate(.now)
        let todaySlot = TrackSlot.daily(today)
        guard let first = slots.first, first != todaySlot else { return }

        let wasOnDaily = (selectedSlotID == first.id)
        tracks.removeValue(forKey: first.id)
        slots[0] = todaySlot
        tracks[todaySlot.id] = todaySlot.generateTrack()
        if wasOnDaily {
            selectedSlotID = todaySlot.id
        }
        store.reload(slots: slots)
    }
}
