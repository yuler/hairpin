import Foundation
import HairpinKit
import Observation

/// Camera zoom preset for iPhone Remote Control racing.
enum RemoteCameraMode: String, Codable, CaseIterable, Sendable {
    case close
    case overview

    var toggled: RemoteCameraMode {
        self == .close ? .overview : .close
    }
}

/// Local persistence for iPhone Companion preferences and Watch-synced best track records.
@MainActor
@Observable
final class CompanionStore {
    private static let preferencesKey = "hairpin.ios.preferences.v1"
    private static let recordsKey = "hairpin.ios.records.v2"
    private static let remoteRecordsKey = "hairpin.ios.remoteRecords.v2"
    private static let personalBestsKey = "hairpin.ios.personalBests.v2"
    private static let campaignProgressKey = "hairpin.ios.campaignProgress.v2"
    private static let remoteCameraModeKey = "hairpin.ios.remoteCameraMode.v1"

    private(set) var preferences: HairpinPreferences
    private(set) var bestRecords: [String: SyncedBestRecord]
    /// Best scores achieved via Watch Remote Control on iPhone (isolated from Watch-standalone scores).
    private(set) var remoteBestRecords: [String: SyncedBestRecord]
    /// Independent 30s Score Attack personal bests split by `(slotID, InputSource)`.
    private(set) var personalBests: PersonalBestStore
    private(set) var campaignProgress: CampaignProgress
    private(set) var remoteCameraMode: RemoteCameraMode

    var theme: AppTheme { preferences.theme }
    var language: AppLanguage { preferences.language }
    var controlMode: ControlMode { preferences.controlMode }
    var phoneControlMode: PhoneControlMode { preferences.phoneControlMode }
    var autoTriggerNitro: Bool { preferences.autoTriggerNitro }
    var showMiniMap: Bool { preferences.showMiniMap }
    var scoreAttackDurationMinutes: Int { preferences.scoreAttackDurationMinutes }

    init() {
        if let data = UserDefaults.standard.data(forKey: Self.preferencesKey),
           let saved = try? JSONDecoder().decode(HairpinPreferences.self, from: data) {
            self.preferences = saved
        } else {
            self.preferences = HairpinPreferences()
        }

        let loadedBestRecords: [String: SyncedBestRecord]
        if let data = UserDefaults.standard.data(forKey: Self.recordsKey),
           let saved = try? JSONDecoder().decode([String: SyncedBestRecord].self, from: data) {
            loadedBestRecords = saved
        } else {
            loadedBestRecords = [:]
        }
        self.bestRecords = loadedBestRecords

        let loadedRemoteRecords: [String: SyncedBestRecord]
        if let data = UserDefaults.standard.data(forKey: Self.remoteRecordsKey),
           let saved = try? JSONDecoder().decode([String: SyncedBestRecord].self, from: data) {
            loadedRemoteRecords = saved
        } else {
            loadedRemoteRecords = [:]
        }
        self.remoteBestRecords = loadedRemoteRecords

        if let data = UserDefaults.standard.data(forKey: Self.personalBestsKey),
           let savedBests = try? JSONDecoder().decode(PersonalBestStore.self, from: data) {
            self.personalBests = savedBests
        } else {
            let migratedWatch = PersonalBestStore(legacyRecords: loadedBestRecords)
            let migratedRemote = PersonalBestStore(legacyRecords: loadedRemoteRecords, defaultSource: .watchRemote)
            self.personalBests = migratedWatch.merging(incoming: migratedRemote)
        }

        if let data = UserDefaults.standard.data(forKey: Self.campaignProgressKey),
           let savedCampaign = try? JSONDecoder().decode(CampaignProgress.self, from: data) {
            self.campaignProgress = savedCampaign
        } else {
            self.campaignProgress = CampaignProgress()
        }

        if let raw = UserDefaults.standard.string(forKey: Self.remoteCameraModeKey),
           let savedMode = RemoteCameraMode(rawValue: raw) {
            self.remoteCameraMode = savedMode
        } else {
            self.remoteCameraMode = .close
        }
    }

    func setRemoteCameraMode(_ mode: RemoteCameraMode) {
        guard remoteCameraMode != mode else { return }
        remoteCameraMode = mode
        UserDefaults.standard.set(mode.rawValue, forKey: Self.remoteCameraModeKey)
    }

    /// Saves a run score under its exact `InputSource` in `personalBests`.
    /// Returns `true` when this run beats the previous personal best for `(slotID, summary.inputSource)`.
    @discardableResult
    func recordRun(slotID: String, summary: RunSummary) -> Bool {
        let now = Date().timeIntervalSince1970
        let isNewBest = personalBests.recordScore(
            slotID: slotID,
            source: summary.inputSource,
            score: summary.score,
            trace: summary.trace,
            updatedAt: now
        )
        if isNewBest {
            persistPersonalBests()
            if summary.inputSource == .watchRemote {
                remoteBestRecords[slotID] = SyncedBestRecord(
                    slotID: slotID,
                    bestScore: summary.score,
                    bestTrace: summary.trace,
                    updatedAt: now,
                    inputSource: .watchRemote
                )
                persistRemoteRecords()
            }
        }
        return isNewBest
    }

    /// Saves a Remote Control run score into `remoteBestRecords` and `personalBests` under `.watchRemote`.
    /// Returns `true` when this run beats the previous remote best for `slotID`.
    @discardableResult
    func recordRemoteRun(slotID: String, summary: RunSummary) -> Bool {
        let remoteSummary = RunSummary(
            seed: summary.seed,
            score: summary.score,
            maxCombo: summary.maxCombo,
            maxSlipDegrees: summary.maxSlipDegrees,
            apexCount: summary.apexCount,
            wallTapCount: summary.wallTapCount,
            driftChainCount: summary.driftChainCount,
            wallHitCount: summary.wallHitCount,
            nitroCount: summary.nitroCount,
            mode: summary.mode,
            inputSource: .watchRemote,
            runMode: summary.runMode,
            elapsedTime: summary.elapsedTime,
            starsEarned: summary.starsEarned,
            trace: summary.trace,
            ghost: summary.ghost
        )
        return recordRun(slotID: slotID, summary: remoteSummary)
    }

    /// Records a Campaign Time Trial completion under its exact `InputSource` (shares unlocks & stars).
    @discardableResult
    func recordRemoteCampaignRun(
        levelNumber: Int,
        summary: RunSummary
    ) -> (isNewBestTime: Bool, starsEarned: Int, unlockedNext: Bool) {
        let outcome = campaignProgress.recordCompletion(
            levelNumber: levelNumber,
            elapsedTime: summary.elapsedTime,
            trace: summary.trace,
            ghost: summary.ghost,
            inputSource: summary.inputSource
        )
        persistCampaignProgress()
        return outcome
    }

    func setCosmetics(_ cosmetics: CosmeticSelection) {
        guard preferences.cosmetics != cosmetics else { return }
        preferences.cosmetics = cosmetics
        preferences.updatedAt = Date().timeIntervalSince1970
        persistPreferences()
    }

    func setTheme(_ theme: AppTheme) {
        guard preferences.theme != theme else { return }
        preferences.theme = theme
        preferences.updatedAt = Date().timeIntervalSince1970
        persistPreferences()
    }

    func setLanguage(_ language: AppLanguage) {
        guard preferences.language != language else { return }
        preferences.language = language
        preferences.updatedAt = Date().timeIntervalSince1970
        persistPreferences()
    }

    func setControlMode(_ mode: ControlMode) {
        guard preferences.controlMode != mode else { return }
        preferences.controlMode = mode
        preferences.updatedAt = Date().timeIntervalSince1970
        persistPreferences()
    }

    func stepCrownSensitivity(by delta: Int) {
        let next = HairpinPreferences.steppedCrownSensitivity(
            from: preferences.crownSensitivityScale,
            by: delta
        )
        guard next != preferences.crownSensitivityScale else { return }
        preferences.crownSensitivityScale = next
        preferences.updatedAt = Date().timeIntervalSince1970
        persistPreferences()
    }

    func stepRollSensitivity(by delta: Int) {
        let next = HairpinPreferences.steppedRollMaxDegrees(
            from: preferences.rollMaxDegrees,
            by: delta
        )
        guard next != preferences.rollMaxDegrees else { return }
        preferences.rollMaxDegrees = next
        preferences.updatedAt = Date().timeIntervalSince1970
        persistPreferences()
    }

    func setPhoneControlMode(_ mode: PhoneControlMode) {
        guard preferences.phoneControlMode != mode else { return }
        preferences.phoneControlMode = mode
        preferences.updatedAt = Date().timeIntervalSince1970
        persistPreferences()
    }

    func setShowTouchZoneHints(_ show: Bool) {
        guard preferences.showTouchZoneHints != show else { return }
        preferences.showTouchZoneHints = show
        preferences.updatedAt = Date().timeIntervalSince1970
        persistPreferences()
    }

    func setPhoneHapticsEnabled(_ enabled: Bool) {
        guard preferences.phoneHapticsEnabled != enabled else { return }
        preferences.phoneHapticsEnabled = enabled
        preferences.updatedAt = Date().timeIntervalSince1970
        persistPreferences()
    }

    func setAutoTriggerNitro(_ enabled: Bool) {
        guard preferences.autoTriggerNitro != enabled else { return }
        preferences.autoTriggerNitro = enabled
        preferences.updatedAt = Date().timeIntervalSince1970
        persistPreferences()
    }

    func setShowMiniMap(_ enabled: Bool) {
        guard preferences.showMiniMap != enabled else { return }
        preferences.showMiniMap = enabled
        preferences.updatedAt = Date().timeIntervalSince1970
        persistPreferences()
    }

    func setScoreAttackDurationMinutes(_ minutes: Int) {
        let clamped = HairpinPreferences.clampedScoreAttackDurationMinutes(minutes)
        guard preferences.scoreAttackDurationMinutes != clamped else { return }
        preferences.scoreAttackDurationMinutes = clamped
        preferences.updatedAt = Date().timeIntervalSince1970
        persistPreferences()
    }

    func stepPhoneTouchSensitivity(by delta: Int) {
        let next = HairpinPreferences.steppedPhoneTouchSensitivity(
            from: preferences.phoneTouchSensitivityScale,
            by: delta
        )
        guard next != preferences.phoneTouchSensitivityScale else { return }
        preferences.phoneTouchSensitivityScale = next
        preferences.updatedAt = Date().timeIntervalSince1970
        persistPreferences()
    }

    func stepPhoneTiltSensitivity(by delta: Int) {
        let next = HairpinPreferences.steppedPhoneTiltMaxDegrees(
            from: preferences.phoneTiltMaxDegrees,
            by: delta
        )
        guard next != preferences.phoneTiltMaxDegrees else { return }
        preferences.phoneTiltMaxDegrees = next
        preferences.updatedAt = Date().timeIntervalSince1970
        persistPreferences()
    }

    func applySyncedPayload(_ payload: CompanionSyncPayload) {
        let merged = makeSyncPayload().merging(incoming: payload)
        if merged.preferences != preferences {
            preferences = merged.preferences
            persistPreferences()
        }
        if merged.bestRecords != bestRecords {
            bestRecords = merged.bestRecords
            persistRecords()
        }
        if merged.personalBests != personalBests {
            personalBests = merged.personalBests
            persistPersonalBests()
        }
        if merged.campaignProgress != campaignProgress {
            campaignProgress = merged.campaignProgress
            persistCampaignProgress()
        }
    }

    func makeSyncPayload() -> CompanionSyncPayload {
        CompanionSyncPayload(
            preferences: preferences,
            bestRecords: bestRecords,
            personalBests: personalBests,
            campaignProgress: campaignProgress
        )
    }

    private func persistCampaignProgress() {
        if let data = try? JSONEncoder().encode(campaignProgress) {
            UserDefaults.standard.set(data, forKey: Self.campaignProgressKey)
        }
    }

    private func persistPreferences() {
        if let data = try? JSONEncoder().encode(preferences) {
            UserDefaults.standard.set(data, forKey: Self.preferencesKey)
        }
    }

    private func persistRecords() {
        if let data = try? JSONEncoder().encode(bestRecords) {
            UserDefaults.standard.set(data, forKey: Self.recordsKey)
        }
    }

    private func persistRemoteRecords() {
        if let data = try? JSONEncoder().encode(remoteBestRecords) {
            UserDefaults.standard.set(data, forKey: Self.remoteRecordsKey)
        }
    }

    private func persistPersonalBests() {
        if let data = try? JSONEncoder().encode(personalBests) {
            UserDefaults.standard.set(data, forKey: Self.personalBestsKey)
        }
    }
}
