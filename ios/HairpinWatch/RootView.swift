import HairpinKit
import SwiftUI

private enum AppScreen {
    case home
    case ready
    case running(neutralRoll: Double)
    case result(summary: RunSummary, isNewBest: Bool)
}

struct RootView: View {
    @State private var screen: AppScreen = .home
    @State private var slots: [TrackSlot]
    @State private var tracks: [String: DailyTouge]
    @State private var selectedSlotID: String
    @State private var store: TrackRecordStore
    @State private var rollMonitor = WristRollMonitor()

    init() {
        let initialSlots = TrackSlot.allSlots(for: .now)
        var initialTracks: [String: DailyTouge] = [:]
        for slot in initialSlots {
            initialTracks[slot.id] = slot.generateTrack()
        }
        self._slots = State(initialValue: initialSlots)
        self._tracks = State(initialValue: initialTracks)
        self._selectedSlotID = State(initialValue: initialSlots[0].id)
        self._store = State(initialValue: TrackRecordStore(slots: initialSlots))
    }

    private var activeSlot: TrackSlot {
        slots.first { $0.id == selectedSlotID } ?? slots[0]
    }

    private var activeTrack: DailyTouge {
        tracks[activeSlot.id] ?? activeSlot.generateTrack()
    }

    var body: some View {
        Group {
            switch screen {
            case .home:
                HomeView(
                    slots: slots,
                    tracks: tracks,
                    bestRecords: store.bestRecords,
                    selectedSlotID: $selectedSlotID,
                    mode: store.controlMode,
                    onStart: {
                        refreshDailyTrackIfNeeded()
                        screen = .ready
                    },
                    onToggleMode: {
                        store.controlMode = store.controlMode.toggled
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
                        store.controlMode = store.controlMode.toggled
                    }
                )
            }
        }
        .ignoresSafeArea()
        .toolbar(.hidden, for: .navigationBar)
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
