import HairpinKit
import SwiftUI

private enum AppScreen {
    case onboarding
    case home
    case curatedStages
    case ready
    case running(neutralRoll: Double)
    case result(summary: RunSummary, isNewBest: Bool)
    case remoteControl(initialSlotID: String)
}

private enum LaunchOrigin {
    case dailyHome
    case curatedStages
}

struct RootView: View {
    @State private var screen: AppScreen
    @State private var slots: [TrackSlot]
    @State private var tracks: [String: DailyTouge]
    @State private var selectedSlotID: String
    @State private var homePage: WatchHomePage = .daily
    @State private var launchOrigin: LaunchOrigin = .dailyHome
    @State private var onboardingStartsAtPractice: Bool = false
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

    private var dailySlot: TrackSlot {
        slots[0]
    }

    private var curatedSlots: [TrackSlot] {
        Array(slots.dropFirst())
    }

    private var activeSlot: TrackSlot {
        slots.first { $0.id == selectedSlotID } ?? slots[0]
    }

    private var activeTrack: DailyTouge {
        tracks[activeSlot.id] ?? activeSlot.generateTrack()
    }

    var body: some View {
        // Apple Watch permanently stays pure OLED dark per watchOS HIG.
        let palette = HPThemePalette.dark

        ZStack {
            palette.background.ignoresSafeArea()

            Group {
                switch screen {
                case .onboarding:
                    OnboardingView(
                        initialMode: store.controlMode,
                        crownSensitivityScale: store.crownSensitivityScale,
                        rollMaxDegrees: store.rollMaxDegrees,
                        startAtPractice: onboardingStartsAtPractice,
                        rollMonitor: rollMonitor,
                        onSelectMode: { mode in
                            store.setControlMode(mode)
                            syncManager.push(store.makeSyncPayload())
                        },
                        onStepCrownSensitivity: { delta in
                            let next = HairpinPreferences.steppedCrownSensitivity(
                                from: store.crownSensitivityScale,
                                by: delta
                            )
                            store.setCrownSensitivityScale(next)
                            syncManager.push(store.makeSyncPayload())
                        },
                        onStepRollSensitivity: { delta in
                            let next = HairpinPreferences.steppedRollMaxDegrees(
                                from: store.rollMaxDegrees,
                                by: delta
                            )
                            store.setRollMaxDegrees(next)
                            syncManager.push(store.makeSyncPayload())
                        },
                        onBack: {
                            homePage = .settings
                            screen = .home
                        },
                        onComplete: {
                            store.hasCompletedOnboarding = true
                            homePage = onboardingStartsAtPractice ? .settings : .daily
                            screen = .home
                        }
                    )

                case .home:
                    HomeView(
                        dailySlot: dailySlot,
                        dailyTrack: tracks[dailySlot.id] ?? dailySlot.generateTrack(),
                        dailyBestRecord: store.bestRecords[dailySlot.id],
                        curatedStageCount: curatedSlots.count,
                        selectedPage: $homePage,
                        preferences: store.preferences,
                        isPhoneReachable: syncManager.isReachable,
                        onStartDaily: {
                            refreshDailyTrackIfNeeded()
                            selectedSlotID = dailySlot.id
                            launchOrigin = .dailyHome
                            screen = .ready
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
                            onboardingStartsAtPractice = true
                            screen = .onboarding
                        },
                        onOpenCuratedStages: {
                            screen = .curatedStages
                        },
                        onOpenRemoteControl: {
                            screen = .remoteControl(initialSlotID: dailySlot.id)
                        }
                    )

                case .curatedStages:
                    CuratedStagesView(
                        stages: curatedSlots,
                        tracks: tracks,
                        bestRecords: store.bestRecords,
                        onSelectStage: { slot in
                            selectedSlotID = slot.id
                            launchOrigin = .curatedStages
                            screen = .ready
                        },
                        onBack: {
                            homePage = .settings
                            screen = .home
                        }
                    )

                case .ready:
                    ReadyView(
                        mode: store.controlMode,
                        rollMaxDegrees: store.rollMaxDegrees,
                        rollMonitor: rollMonitor,
                        onBack: returnToLaunchOrigin,
                        onLaunch: { neutralRoll in
                            screen = .running(neutralRoll: neutralRoll)
                        }
                    )

                case .running(let neutralRoll):
                    RunView(
                        track: activeTrack,
                        mode: store.controlMode,
                        neutralRoll: neutralRoll,
                        crownSensitivityScale: store.crownSensitivityScale,
                        rollMaxDegrees: store.rollMaxDegrees,
                        rollMonitor: rollMonitor,
                        onRestart: {
                            refreshDailyTrackIfNeeded()
                            screen = .ready
                        },
                        onExit: returnToLaunchOrigin,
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
                        onBackHome: returnToLaunchOrigin,
                        onToggleMode: {
                            store.setControlMode(store.controlMode.toggled)
                            syncManager.push(store.makeSyncPayload())
                        }
                    )

                case .remoteControl(let initialSlotID):
                    RemoteControllerView(
                        initialSlotID: initialSlotID,
                        mode: store.controlMode,
                        crownSensitivityScale: store.crownSensitivityScale,
                        rollMaxDegrees: store.rollMaxDegrees,
                        rollMonitor: rollMonitor,
                        syncManager: syncManager,
                        onExit: {
                            attachIdleRemoteCommandHandler()
                            screen = .home
                        }
                    )
                }
            }
        }
        .environment(\.hpTheme, palette)
        .environment(\.locale, store.language.resolvedLocale)
        .preferredColorScheme(.dark)
        .onAppear {
            syncManager.activate(
                onReceivePayload: { incoming in
                    store.applySyncedPayload(incoming)
                },
                onReceivePing: {
                    WatchHaptics.play(.driftStart)
                }
            )
            attachIdleRemoteCommandHandler()
            syncManager.push(store.makeSyncPayload())
        }
    }

    private func attachIdleRemoteCommandHandler() {
        syncManager.setRemoteCommandHandler { command in
            switch command {
            case .openLobby(let slotID, _):
                WatchHaptics.play(.driftStart)
                screen = .remoteControl(initialSlotID: slotID)
            case .launchStandalone(let slotID):
                refreshDailyTrackIfNeeded()
                selectedSlotID = slots.first(where: { $0.id == slotID })?.id ?? dailySlot.id
                launchOrigin = .dailyHome
                WatchHaptics.play(.driftStart)
                screen = .ready
            case .startCountdown(let slotID):
                screen = .remoteControl(initialSlotID: slotID)
            default:
                break
            }
        }
    }

    private func returnToLaunchOrigin() {
        refreshDailyTrackIfNeeded()
        switch launchOrigin {
        case .curatedStages:
            screen = .curatedStages
        case .dailyHome:
            homePage = .daily
            selectedSlotID = dailySlot.id
            screen = .home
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
