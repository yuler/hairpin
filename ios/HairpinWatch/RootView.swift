import HairpinKit
import SwiftUI

private enum AppScreen {
    case onboarding
    case home
    case campaignPicker
    case curatedStages
    case ready
    case running(neutralRoll: Double)
    case result(summary: RunSummary, isNewBest: Bool)
    case remoteControl(initialSlotID: String)
}

private enum LaunchOrigin {
    case campaignHome
    case campaignPicker
    case scoreAttackHome
    case curatedStages
}

struct RootView: View {
    @State private var screen: AppScreen
    @State private var slots: [TrackSlot]
    @State private var tracks: [String: DailyTouge]
    @State private var activeSlot: TrackSlot
    @State private var homePage: WatchHomePage = .campaign
    @State private var launchOrigin: LaunchOrigin = .campaignHome
    @State private var onboardingStartsAtPractice: Bool = false
    @State private var store: TrackRecordStore
    @State private var rollMonitor = WristRollMonitor()
    @State private var syncManager = WatchSyncManager()

    init() {
        let initialSlots = TrackSlot.scoreAttackSlots(for: .now)
        let initialStore = TrackRecordStore(slots: initialSlots)
        let durationSecs = initialStore.preferences.scoreAttackDurationSeconds
        var initialTracks: [String: DailyTouge] = [:]
        for slot in initialSlots {
            initialTracks[slot.id] = slot.generateTrack(durationSeconds: durationSecs)
        }
        let continueSlot = TrackSlot.campaign(initialStore.campaignProgress.continueLevelNumber)
        initialTracks[continueSlot.id] = continueSlot.generateTrack()

        self._slots = State(initialValue: initialSlots)
        self._tracks = State(initialValue: initialTracks)
        self._activeSlot = State(initialValue: continueSlot)
        self._store = State(initialValue: initialStore)
        self._screen = State(initialValue: initialStore.hasCompletedOnboarding ? .home : .onboarding)
    }

    private var dailySlot: TrackSlot {
        slots[0]
    }

    private var curatedSlots: [TrackSlot] {
        Array(slots.dropFirst())
    }

    private var continueLevel: CampaignLevel {
        CampaignCatalog.level(store.campaignProgress.continueLevelNumber)
    }

    private func track(for slot: TrackSlot) -> DailyTouge {
        tracks[slot.id] ?? slot.generateTrack(durationSeconds: store.preferences.scoreAttackDurationSeconds)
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
                            homePage = onboardingStartsAtPractice ? .settings : .campaign
                            screen = .home
                        }
                    )

                case .home:
                    let continueSlot = TrackSlot.campaign(continueLevel.number)
                    HomeView(
                        campaignProgress: store.campaignProgress,
                        continueLevel: continueLevel,
                        continueTrack: track(for: continueSlot),
                        dailySlot: dailySlot,
                        dailyTrack: track(for: dailySlot),
                        dailyBestRecord: store.bestRecord(for: dailySlot),
                        curatedStageCount: curatedSlots.count,
                        selectedPage: $homePage,
                        preferences: store.preferences,
                        isPhoneReachable: syncManager.isReachable,
                        onStartCampaignLevel: { levelNum in
                            launchCampaignLevel(levelNum, origin: .campaignHome)
                        },
                        onOpenCampaignPicker: {
                            screen = .campaignPicker
                        },
                        onStartDaily: {
                            refreshDailyTrackIfNeeded()
                            activeSlot = dailySlot
                            launchOrigin = .scoreAttackHome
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
                        onToggleMiniMap: { enabled in
                            store.setShowMiniMap(enabled)
                            syncManager.push(store.makeSyncPayload())
                        },
                        onSelectCosmetics: { cosmetics in
                            store.setCosmetics(cosmetics)
                            syncManager.push(store.makeSyncPayload())
                        },
                        onOpenOnboarding: {
                            onboardingStartsAtPractice = true
                            screen = .onboarding
                        },
                        onOpenCuratedStages: {
                            screen = .curatedStages
                        },
                        onCycleScoreAttackDuration: {
                            cycleScoreAttackDuration()
                        },
                        onOpenRemoteControl: { slot in
                            screen = .remoteControl(initialSlotID: slot.id)
                        }
                    )

                case .campaignPicker:
                    CampaignPickerView(
                        progress: store.campaignProgress,
                        initialChapter: continueLevel.chapter,
                        onSelectLevel: { levelNum in
                            launchCampaignLevel(levelNum, origin: .campaignPicker)
                        },
                        onBack: {
                            homePage = .campaign
                            screen = .home
                        }
                    )

                case .curatedStages:
                    CuratedStagesView(
                        stages: curatedSlots,
                        tracks: tracks,
                        bestRecords: store.bestRecords,
                        durationMinutes: store.scoreAttackDurationMinutes,
                        onCycleDuration: {
                            cycleScoreAttackDuration()
                        },
                        onSelectStage: { slot in
                            activeSlot = slot
                            launchOrigin = .curatedStages
                            screen = .ready
                        },
                        onBack: {
                            homePage = .scoreAttack
                            screen = .home
                        }
                    )

                case .ready:
                    ReadyView(
                        mode: store.controlMode,
                        rollMaxDegrees: store.rollMaxDegrees,
                        rollMonitor: rollMonitor,
                        slot: activeSlot,
                        scoreAttackDurationMinutes: store.scoreAttackDurationMinutes,
                        onBack: returnToLaunchOrigin,
                        onLaunch: { neutralRoll in
                            screen = .running(neutralRoll: neutralRoll)
                        }
                    )

                case .running(let neutralRoll):
                    RunView(
                        track: track(for: activeSlot),
                        mode: store.controlMode,
                        runMode: activeSlot.runMode,
                        scoreAttackDuration: store.preferences.scoreAttackDurationSeconds,
                        starThresholds: activeSlot.campaignLevel?.starThresholds,
                        chapterTheme: activeSlot.campaignLevel.map { ChapterTheme.theme(for: $0.chapter) },
                        ghostRecording: activeSlot.campaignLevel.flatMap { store.campaignProgress.records[$0.number]?.bestGhost },
                        cosmetics: store.preferences.cosmetics,
                        neutralRoll: neutralRoll,
                        crownSensitivityScale: store.crownSensitivityScale,
                        rollMaxDegrees: store.rollMaxDegrees,
                        autoTriggerNitro: store.preferences.autoTriggerNitro,
                        showMiniMap: store.preferences.showMiniMap,
                        rollMonitor: rollMonitor,
                        onRestart: {
                            refreshDailyTrackIfNeeded()
                            screen = .ready
                        },
                        onExit: returnToLaunchOrigin,
                        onFinish: { summary in
                            let isNewBest: Bool
                            if case .campaign(let levelNum) = activeSlot {
                                let outcome = store.recordCampaignRun(levelNumber: levelNum, summary: summary)
                                isNewBest = outcome.isNewBestTime
                                syncManager.push(store.makeSyncPayload())
                                // Pre-cache next level track for snappy "Next Level" transition.
                                if levelNum < CampaignCatalog.totalLevels {
                                    let nextSlot = TrackSlot.campaign(levelNum + 1)
                                    tracks[nextSlot.id] = nextSlot.generateTrack()
                                }
                            } else {
                                isNewBest = store.record(summary: summary, for: activeSlot)
                                if isNewBest {
                                    syncManager.push(store.makeSyncPayload())
                                }
                            }
                            screen = .result(summary: summary, isNewBest: isNewBest)
                        }
                    )

                case .result(let summary, let isNewBest):
                    let nextAction: (() -> Void)? = {
                        guard case .campaign(let levelNum) = activeSlot,
                              levelNum < CampaignCatalog.totalLevels,
                              store.campaignProgress.isUnlocked(levelNum + 1) else {
                            return nil
                        }
                        return {
                            launchCampaignLevel(levelNum + 1, origin: launchOrigin)
                        }
                    }()

                    ResultView(
                        slot: activeSlot,
                        track: track(for: activeSlot),
                        summary: summary,
                        isNewBest: isNewBest,
                        currentMode: store.controlMode,
                        onNextLevel: nextAction,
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
                    let prevMins = store.scoreAttackDurationMinutes
                    store.applySyncedPayload(incoming)
                    if store.scoreAttackDurationMinutes != prevMins {
                        regenerateScoreAttackTracks()
                    }
                },
                onReceivePing: {
                    WatchHaptics.play(.driftStart)
                }
            )
            attachIdleRemoteCommandHandler()
            syncManager.push(store.makeSyncPayload())
        }
    }

    private func launchCampaignLevel(_ levelNumber: Int, origin: LaunchOrigin) {
        let slot = TrackSlot.campaign(levelNumber)
        if tracks[slot.id] == nil {
            tracks[slot.id] = slot.generateTrack()
        }
        activeSlot = slot
        launchOrigin = origin
        screen = .ready
    }

    private func attachIdleRemoteCommandHandler() {
        syncManager.setRemoteCommandHandler { command in
            switch command {
            case .openLobby(let slotID, _):
                WatchHaptics.play(.driftStart)
                screen = .remoteControl(initialSlotID: slotID)
            case .launchStandalone(let slotID):
                refreshDailyTrackIfNeeded()
                let resolved = TrackSlot.from(slotID: slotID) ?? TrackSlot.campaign(continueLevel.number)
                if tracks[resolved.id] == nil {
                    tracks[resolved.id] = resolved.generateTrack(durationSeconds: store.preferences.scoreAttackDurationSeconds)
                }
                activeSlot = resolved
                launchOrigin = resolved.isCampaign ? .campaignHome : .scoreAttackHome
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
        case .campaignHome:
            homePage = .campaign
            let nextSlot = TrackSlot.campaign(continueLevel.number)
            if tracks[nextSlot.id] == nil {
                tracks[nextSlot.id] = nextSlot.generateTrack()
            }
            activeSlot = nextSlot
            screen = .home
        case .campaignPicker:
            screen = .campaignPicker
        case .curatedStages:
            screen = .curatedStages
        case .scoreAttackHome:
            homePage = .scoreAttack
            activeSlot = dailySlot
            screen = .home
        }
    }

    private func cycleScoreAttackDuration() {
        let current = store.scoreAttackDurationMinutes
        let next = current >= HairpinPreferences.scoreAttackDurationMinuteRange.upperBound
            ? HairpinPreferences.scoreAttackDurationMinuteRange.lowerBound
            : (current + 1)
        store.setScoreAttackDurationMinutes(next)
        syncManager.push(store.makeSyncPayload())
        regenerateScoreAttackTracks()
    }

    private func regenerateScoreAttackTracks() {
        let durationSecs = store.preferences.scoreAttackDurationSeconds
        var updated = tracks
        for slot in slots {
            updated[slot.id] = slot.generateTrack(durationSeconds: durationSecs)
        }
        tracks = updated
    }

    private func refreshDailyTrackIfNeeded() {
        let today = DailySeed.forDate(.now)
        let todaySlot = TrackSlot.daily(today)
        guard let first = slots.first, first != todaySlot else { return }

        let wasOnDaily = (activeSlot.id == first.id)
        tracks.removeValue(forKey: first.id)
        slots[0] = todaySlot
        tracks[todaySlot.id] = todaySlot.generateTrack(durationSeconds: store.preferences.scoreAttackDurationSeconds)
        if wasOnDaily {
            activeSlot = todaySlot
        }
        store.reload(slots: slots)
    }
}
