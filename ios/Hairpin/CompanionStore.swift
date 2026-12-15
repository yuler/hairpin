import Foundation
import HairpinKit
import Observation

/// Local persistence for iPhone Companion preferences and Watch-synced best track records.
@MainActor
@Observable
final class CompanionStore {
    private static let preferencesKey = "hairpin.ios.preferences.v1"
    private static let recordsKey = "hairpin.ios.records.v1"

    private(set) var preferences: HairpinPreferences
    private(set) var bestRecords: [String: SyncedBestRecord]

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
    }

    func makeSyncPayload() -> CompanionSyncPayload {
        CompanionSyncPayload(preferences: preferences, bestRecords: bestRecords)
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
}
