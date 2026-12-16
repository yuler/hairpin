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
    private static let recordsKey = "hairpin.ios.records.v1"
    private static let remoteRecordsKey = "hairpin.ios.remoteRecords.v1"
    private static let campaignProgressKey = "hairpin.ios.campaignProgress.v1"
    private static let remoteCameraModeKey = "hairpin.ios.remoteCameraMode.v1"

    private(set) var preferences: HairpinPreferences
    private(set) var bestRecords: [String: SyncedBestRecord]
    /// Best scores achieved via Watch Remote Control on iPhone (isolated from Watch-standalone scores).
    private(set) var remoteBestRecords: [String: SyncedBestRecord]
    private(set) var campaignProgress: CampaignProgress
    private(set) var remoteCameraMode: RemoteCameraMode

    var theme: AppTheme { preferences.theme }
    var language: AppLanguage { preferences.language }
    var controlMode: ControlMode { preferences.controlMode }

    init() {
        if let data = UserDefaults.standard.data(forKey: Self.preferencesKey),
           let saved = try? JSONDecoder().decode(HairpinPreferences.self, from: data) {
            self.preferences = saved
        } else {
            self.preferences = HairpinPreferences()
        }

        if let data = UserDefaults.standard.data(forKey: Self.recordsKey),
           let saved = try? JSONDecoder().decode([String: SyncedBestRecord].self, from: data) {
            self.bestRecords = saved
        } else {
            self.bestRecords = [:]
        }

        if let data = UserDefaults.standard.data(forKey: Self.remoteRecordsKey),
           let saved = try? JSONDecoder().decode([String: SyncedBestRecord].self, from: data) {
            self.remoteBestRecords = saved
        } else {
            self.remoteBestRecords = [:]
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

    /// Saves a Remote Control run score into `remoteBestRecords` (isolated from Watch-standalone scores).
    /// Returns `true` when this run beats the previous remote best for `slotID`.
    @discardableResult
    func recordRemoteRun(slotID: String, summary: RunSummary) -> Bool {
        let previous = remoteBestRecords[slotID]?.bestScore ?? 0
        let isNewBest = summary.score > previous
        if isNewBest {
            remoteBestRecords[slotID] = SyncedBestRecord(
                slotID: slotID,
                bestScore: summary.score,
                bestTrace: summary.trace,
                updatedAt: Date().timeIntervalSince1970
            )
            persistRemoteRecords()
        }
        return isNewBest
    }

    /// Records a Remote Control Campaign Time Trial completion (shares unlocks & stars with Watch,
    /// while isolating the iPhone Remote Control best time under `remoteBestTime`).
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
            isRemote: true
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
        if merged.campaignProgress != campaignProgress {
            campaignProgress = merged.campaignProgress
            persistCampaignProgress()
        }
    }

    func makeSyncPayload() -> CompanionSyncPayload {
        CompanionSyncPayload(
            preferences: preferences,
            bestRecords: bestRecords,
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
}
