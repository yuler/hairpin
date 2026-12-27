import Foundation
import HairpinKit
import Observation
import SwiftUI

/// Full visual color palette for Hairpin across both OLED Dark and Daylight Light themes.
struct HPThemePalette: Equatable, Sendable {
    let theme: AppTheme
    let background: Color
    let barBackground: Color
    let statBackground: Color
    let ghostBackground: Color
    let trackTrackBg: Color

    let primaryText: Color
    let dim: Color
    let sub: Color
    let gold: Color
    let cyan: Color
    let cyanLight: Color
    let cyanButtonInk: Color
    let goldButtonInk: Color
    let red: Color
    let redLight: Color
    let tailLight: Color
    let green: Color
    let hairline: Color
    let cardStroke: Color

    // Track canvas & mini-map colors
    let roadWall: Color
    let roadAsphalt: Color
    let normalSkid: Color
    let carBody: Color
    let carCabin: Color
    let miniRoadBase: Color
    let miniTraceDefault: Color
    let miniCardTop: Color
    let miniCardBottom: Color

    static let dark = HPThemePalette(
        theme: .dark,
        background: Color.black,
        barBackground: Color(red: 17 / 255, green: 17 / 255, blue: 20 / 255),
        statBackground: Color(red: 20 / 255, green: 20 / 255, blue: 23 / 255),
        ghostBackground: Color(red: 28 / 255, green: 28 / 255, blue: 30 / 255),
        trackTrackBg: Color(red: 39 / 255, green: 39 / 255, blue: 42 / 255),
        primaryText: Color.white,
        dim: Color(red: 142 / 255, green: 142 / 255, blue: 147 / 255),
        sub: Color(red: 161 / 255, green: 161 / 255, blue: 170 / 255),
        gold: Color(red: 251 / 255, green: 191 / 255, blue: 36 / 255),
        cyan: Color(red: 56 / 255, green: 189 / 255, blue: 248 / 255),
        cyanLight: Color(red: 125 / 255, green: 211 / 255, blue: 252 / 255),
        cyanButtonInk: Color(red: 4 / 255, green: 19 / 255, blue: 28 / 255),
        goldButtonInk: Color(red: 9 / 255, green: 9 / 255, blue: 11 / 255),
        red: Color(red: 255 / 255, green: 69 / 255, blue: 58 / 255),
        redLight: Color(red: 255 / 255, green: 105 / 255, blue: 97 / 255),
        tailLight: Color(red: 255 / 255, green: 59 / 255, blue: 48 / 255),
        green: Color(red: 48 / 255, green: 209 / 255, blue: 88 / 255),
        hairline: Color.white.opacity(0.10),
        cardStroke: Color.white.opacity(0.10),
        roadWall: Color.white.opacity(0.86),
        roadAsphalt: Color.black,
        normalSkid: Color.white,
        carBody: Color.white,
        carCabin: Color(red: 9 / 255, green: 9 / 255, blue: 11 / 255),
        miniRoadBase: Color.white.opacity(0.22),
        miniTraceDefault: Color.white.opacity(0.85),
        miniCardTop: Color.white.opacity(0.06),
        miniCardBottom: Color.white.opacity(0.015)
    )

    static let light = HPThemePalette(
        theme: .light,
        background: Color(red: 247 / 255, green: 247 / 255, blue: 245 / 255),
        barBackground: Color(red: 236 / 255, green: 236 / 255, blue: 232 / 255),
        statBackground: Color(red: 234 / 255, green: 234 / 255, blue: 230 / 255),
        ghostBackground: Color(red: 224 / 255, green: 224 / 255, blue: 219 / 255),
        trackTrackBg: Color(red: 210 / 255, green: 210 / 255, blue: 204 / 255),
        primaryText: Color(red: 17 / 255, green: 17 / 255, blue: 20 / 255),
        dim: Color(red: 99 / 255, green: 99 / 255, blue: 106 / 255),
        sub: Color(red: 72 / 255, green: 72 / 255, blue: 79 / 255),
        gold: Color(red: 217 / 255, green: 119 / 255, blue: 6 / 255),
        cyan: Color(red: 2 / 255, green: 132 / 255, blue: 199 / 255),
        cyanLight: Color(red: 3 / 255, green: 105 / 255, blue: 161 / 255),
        cyanButtonInk: Color.white,
        goldButtonInk: Color.white,
        red: Color(red: 220 / 255, green: 38 / 255, blue: 38 / 255),
        redLight: Color(red: 239 / 255, green: 68 / 255, blue: 68 / 255),
        tailLight: Color(red: 225 / 255, green: 29 / 255, blue: 72 / 255),
        green: Color(red: 21 / 255, green: 128 / 255, blue: 61 / 255),
        hairline: Color.black.opacity(0.10),
        cardStroke: Color.black.opacity(0.12),
        roadWall: Color(red: 24 / 255, green: 24 / 255, blue: 27 / 255).opacity(0.92),
        roadAsphalt: Color(red: 247 / 255, green: 247 / 255, blue: 245 / 255),
        normalSkid: Color(red: 24 / 255, green: 24 / 255, blue: 27 / 255),
        carBody: Color(red: 24 / 255, green: 24 / 255, blue: 27 / 255),
        carCabin: Color(red: 244 / 255, green: 244 / 255, blue: 245 / 255),
        miniRoadBase: Color.black.opacity(0.16),
        miniTraceDefault: Color.black.opacity(0.82),
        miniCardTop: Color.black.opacity(0.05),
        miniCardBottom: Color.black.opacity(0.015)
    )

    static func palette(for theme: AppTheme) -> HPThemePalette {
        switch theme {
        case .dark: .dark
        case .light: .light
        }
    }
}

private struct HPThemePaletteKey: EnvironmentKey {
    static let defaultValue: HPThemePalette = .dark
}

extension EnvironmentValues {
    var hpTheme: HPThemePalette {
        get { self[HPThemePaletteKey.self] }
        set { self[HPThemePaletteKey.self] = newValue }
    }
}

enum HPFormat {
    static func score(_ value: Int) -> String {
        value.formatted(.number.grouping(.automatic))
    }

    static func seconds(_ value: Double) -> String {
        let clamped = max(0, value)
        if clamped >= 60.0 {
            let mins = Int(clamped) / 60
            let rem = clamped - Double(mins * 60)
            return String(format: "%d:%04.1f", mins, rem)
        }
        return String(format: "%.1fs", clamped)
    }

    static func lapTime(_ value: Double) -> String {
        let clamped = max(0, value)
        if clamped >= 60.0 {
            let mins = Int(clamped) / 60
            let rem = clamped - Double(mins * 60)
            return String(format: "%d:%05.2f", mins, rem)
        }
        return String(format: "%.2fs", clamped)
    }
}

struct TrackBestRecord: Codable, Equatable {
    let slotID: String
    let bestScore: Int
    let bestTrace: [TraceSample]
}

private struct LegacyDailyBestRecord: Codable {
    let seedRawValue: Int
    let bestScore: Int
    let bestTrace: [TraceSample]
}

@MainActor
@Observable
final class TrackRecordStore {
    private static let legacyModeKey = "hairpin.controlMode"
    private static let preferencesKey = "hairpin.preferences.v1"
    private static let onboardingKey = "hairpin.hasCompletedOnboarding.v1"
    private static let campaignProgressKey = "hairpin.campaignProgress.v2"
    private static let slotBestKeyPrefix = "hairpin.trackBest.v2."

    private(set) var preferences: HairpinPreferences
    private(set) var bestRecords: [String: TrackBestRecord] = [:]
    private(set) var campaignProgress: CampaignProgress

    var hasCompletedOnboarding: Bool {
        didSet {
            UserDefaults.standard.set(hasCompletedOnboarding, forKey: Self.onboardingKey)
        }
    }

    var controlMode: ControlMode {
        get { preferences.controlMode }
        set { setControlMode(newValue) }
    }

    var theme: AppTheme {
        get { preferences.theme }
        set { setTheme(newValue) }
    }

    var language: AppLanguage {
        get { preferences.language }
        set { setLanguage(newValue) }
    }

    var crownSensitivityScale: Double {
        preferences.crownSensitivityScale
    }

    var rollMaxDegrees: Double {
        preferences.rollMaxDegrees
    }

    var scoreAttackDurationMinutes: Int {
        preferences.scoreAttackDurationMinutes
    }

    init(slots: [TrackSlot]) {
        if let data = UserDefaults.standard.data(forKey: Self.preferencesKey),
           let saved = try? JSONDecoder().decode(HairpinPreferences.self, from: data) {
            self.preferences = saved
        } else if let raw = UserDefaults.standard.string(forKey: Self.legacyModeKey),
                  let savedMode = ControlMode(rawValue: raw) {
            self.preferences = HairpinPreferences(controlMode: savedMode)
        } else {
            self.preferences = HairpinPreferences()
        }
        self.hasCompletedOnboarding = UserDefaults.standard.bool(forKey: Self.onboardingKey)
        if let data = UserDefaults.standard.data(forKey: Self.campaignProgressKey),
           let savedCampaign = try? JSONDecoder().decode(CampaignProgress.self, from: data) {
            self.campaignProgress = savedCampaign
        } else {
            self.campaignProgress = CampaignProgress()
        }
        reload(slots: slots)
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

    func setCrownSensitivityScale(_ scale: Double) {
        let clamped = HairpinPreferences.clampedCrownSensitivity(scale)
        guard preferences.crownSensitivityScale != clamped else { return }
        preferences.crownSensitivityScale = clamped
        preferences.updatedAt = Date().timeIntervalSince1970
        persistPreferences()
    }

    func setCosmetics(_ cosmetics: CosmeticSelection) {
        guard preferences.cosmetics != cosmetics else { return }
        preferences.cosmetics = cosmetics
        preferences.updatedAt = Date().timeIntervalSince1970
        persistPreferences()
    }

    func setShowMiniMap(_ enabled: Bool) {
        guard preferences.showMiniMap != enabled else { return }
        preferences.showMiniMap = enabled
        preferences.updatedAt = Date().timeIntervalSince1970
        persistPreferences()
    }

    func setRollMaxDegrees(_ degrees: Double) {
        let snapped = HairpinPreferences.nearestRollMaxDegrees(degrees)
        guard preferences.rollMaxDegrees != snapped else { return }
        preferences.rollMaxDegrees = snapped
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

    /// Merges an incoming sync payload from iPhone. Returns `true` if local state changed.
    @discardableResult
    func applySyncedPayload(_ payload: CompanionSyncPayload) -> Bool {
        let mergedPrefs = preferences.merging(incoming: payload.preferences)
        var changed = false
        if mergedPrefs != preferences {
            preferences = mergedPrefs
            persistPreferences()
            changed = true
        }
        for (slotID, incoming) in payload.bestRecords {
            let current = bestRecords[slotID]?.bestScore ?? -1
            if incoming.bestScore > current {
                let record = TrackBestRecord(
                    slotID: slotID,
                    bestScore: incoming.bestScore,
                    bestTrace: incoming.bestTrace
                )
                bestRecords[slotID] = record
                if let data = try? JSONEncoder().encode(record) {
                    UserDefaults.standard.set(data, forKey: Self.slotBestKeyPrefix + slotID)
                }
                changed = true
            }
        }
        let mergedCampaign = campaignProgress.merging(incoming: payload.campaignProgress)
        if mergedCampaign != campaignProgress {
            campaignProgress = mergedCampaign
            persistCampaignProgress()
            changed = true
        }
        return changed
    }

    func makeSyncPayload() -> CompanionSyncPayload {
        var syncedRecords: [String: SyncedBestRecord] = [:]
        for (slotID, rec) in bestRecords {
            syncedRecords[slotID] = SyncedBestRecord(
                slotID: slotID,
                bestScore: rec.bestScore,
                bestTrace: rec.bestTrace,
                updatedAt: preferences.updatedAt
            )
        }
        return CompanionSyncPayload(
            preferences: preferences,
            bestRecords: syncedRecords,
            campaignProgress: campaignProgress
        )
    }

    func reload(slots: [TrackSlot]) {
        var loaded: [String: TrackBestRecord] = [:]
        for slot in slots {
            for mins in HairpinPreferences.scoreAttackDurationMinuteSteps {
                let key = slot.scoreAttackStorageKey(durationMinutes: mins)
                if let record = Self.loadBest(forKey: key) {
                    loaded[key] = record
                }
            }
        }
        bestRecords = loaded
    }

    func bestRecord(for slot: TrackSlot, durationMinutes: Int? = nil) -> TrackBestRecord? {
        let mins = durationMinutes ?? scoreAttackDurationMinutes
        return bestRecords[slot.scoreAttackStorageKey(durationMinutes: mins)]
    }

    /// Saves a completed run if it beats the track's best score for the current duration. Returns `true` if a new best was set.
    @discardableResult
    func record(summary: RunSummary, for slot: TrackSlot, durationMinutes: Int? = nil) -> Bool {
        let key = slot.scoreAttackStorageKey(durationMinutes: durationMinutes ?? scoreAttackDurationMinutes)
        let previous = bestRecords[key]?.bestScore
        let isNewBest = previous == nil || summary.score > (previous ?? 0)
        if isNewBest {
            let record = TrackBestRecord(
                slotID: key,
                bestScore: summary.score,
                bestTrace: summary.trace
            )
            bestRecords[key] = record
            if let data = try? JSONEncoder().encode(record) {
                UserDefaults.standard.set(data, forKey: Self.slotBestKeyPrefix + key)
            }
        }
        return isNewBest
    }

    /// Records a completed Campaign Time Trial run and persists progress.
    @discardableResult
    func recordCampaignRun(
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

    private func persistCampaignProgress() {
        if let data = try? JSONEncoder().encode(campaignProgress) {
            UserDefaults.standard.set(data, forKey: Self.campaignProgressKey)
        }
    }

    private func persistPreferences() {
        UserDefaults.standard.set(preferences.controlMode.rawValue, forKey: Self.legacyModeKey)
        if let data = try? JSONEncoder().encode(preferences) {
            UserDefaults.standard.set(data, forKey: Self.preferencesKey)
        }
    }

    private static func loadBest(forKey key: String) -> TrackBestRecord? {
        if let data = UserDefaults.standard.data(forKey: slotBestKeyPrefix + key),
           let record = try? JSONDecoder().decode(TrackBestRecord.self, from: data) {
            return record
        }
        return nil
    }
}
