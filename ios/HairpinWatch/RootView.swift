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
    @State private var track: DailyTouge
    @State private var store: DailyRecordStore
    @State private var rollMonitor = WristRollMonitor()

    init() {
        let seed = DailySeed.forDate(.now)
        self._track = State(initialValue: DailyTouge.generate(seed: seed))
        self._store = State(initialValue: DailyRecordStore(todaySeed: seed))
    }

    var body: some View {
        Group {
            switch screen {
            case .home:
                HomeView(
                    track: track,
                    bestRecord: store.todayBest,
                    mode: store.controlMode,
                    onStart: {
                        refreshTrackForTodayIfNeeded()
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
                    track: track,
                    mode: store.controlMode,
                    neutralRoll: neutralRoll,
                    rollMonitor: rollMonitor,
                    onFinish: { summary in
                        let isNewBest = store.record(summary: summary)
                        screen = .result(summary: summary, isNewBest: isNewBest)
                    }
                )

            case .result(let summary, let isNewBest):
                ResultView(
                    track: track,
                    summary: summary,
                    isNewBest: isNewBest,
                    currentMode: store.controlMode,
                    onRaceAgain: {
                        refreshTrackForTodayIfNeeded()
                        screen = .ready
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

    private func refreshTrackForTodayIfNeeded() {
        let today = DailySeed.forDate(.now)
        if track.seed != today {
            track = DailyTouge.generate(seed: today)
            store.reload(for: today)
        }
    }
}
