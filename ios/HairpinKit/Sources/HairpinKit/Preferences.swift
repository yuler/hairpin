import Foundation

/// Visual appearance synced across iPhone Companion and Apple Watch.
/// Defaults to `.dark` (pure OLED black); `.light` provides a high-contrast daylight/ink style.
public enum AppTheme: String, Codable, CaseIterable, Sendable, Identifiable {
    case dark
    case light

    public var id: String { rawValue }
}

/// In-app language override synced across iPhone Companion and Apple Watch.
/// Takes effect immediately via SwiftUI `.environment(\.locale, ...)` without changing OS language.
public enum AppLanguage: String, Codable, CaseIterable, Sendable, Identifiable {
    case system
    case zhHans = "zh-Hans"
    case en

    public var id: String { rawValue }

    /// Locale identifier for explicit overrides, or `nil` when following system settings.
    public var localeIdentifier: String? {
        switch self {
        case .system: nil
        case .zhHans: "zh-Hans"
        case .en: "en"
        }
    }

    public var resolvedLocale: Locale {
        if let localeIdentifier {
            return Locale(identifier: localeIdentifier)
        }
        return .autoupdatingCurrent
    }
}

/// User preferences shared bidirectionally between iPhone and Apple Watch.
public struct HairpinPreferences: Codable, Equatable, Sendable {
    public static let defaultCrownSensitivityScale: Double = 1.0
    public static let crownSensitivityRange: ClosedRange<Double> = 0.6...1.6
    public static let crownSensitivityStep: Double = 0.2
    public static let crownSensitivitySteps: [Double] = [0.6, 0.8, 1.0, 1.2, 1.4, 1.6]

    public static let defaultRollMaxDegrees: Double = 30.0
    /// Ordered from lowest sensitivity (calmest, ±38°) to highest sensitivity (sharpest, ±22°).
    public static let rollMaxDegreesSteps: [Double] = [38.0, 34.0, 30.0, 26.0, 22.0]
    public static let rollMaxDegreesRange: ClosedRange<Double> = 22.0...38.0

    /// Visual appearance for iPhone Companion (Apple Watch always stays pure OLED dark).
    public var theme: AppTheme
    public var language: AppLanguage
    public var controlMode: ControlMode
    /// Digital Crown steering sensitivity multiplier (`0.6...1.6`, default `1.0`).
    public var crownSensitivityScale: Double
    /// Wrist roll full-lock angle in degrees (`[33, 29, 25, 21, 18]`, default `25.0`; smaller = more sensitive).
    public var rollMaxDegrees: Double
    /// Active car livery & drift trail cosmetic loadout (unlocked via Campaign star milestones).
    public var cosmetics: CosmeticSelection
    /// Unix timestamp (seconds) of the latest local edit for last-write-wins merging.
    public var updatedAt: TimeInterval

    private enum CodingKeys: String, CodingKey {
        case theme
        case language
        case controlMode
        case crownSensitivityScale
        case rollMaxDegrees
        case cosmetics
        case updatedAt
    }

    public init(
        theme: AppTheme = .dark,
        language: AppLanguage = .system,
        controlMode: ControlMode = .crown,
        crownSensitivityScale: Double = HairpinPreferences.defaultCrownSensitivityScale,
        rollMaxDegrees: Double = HairpinPreferences.defaultRollMaxDegrees,
        cosmetics: CosmeticSelection = .default,
        updatedAt: TimeInterval = 0
    ) {
        self.theme = theme
        self.language = language
        self.controlMode = controlMode
        self.crownSensitivityScale = Self.clampedCrownSensitivity(crownSensitivityScale)
        self.rollMaxDegrees = Self.nearestRollMaxDegrees(rollMaxDegrees)
        self.cosmetics = cosmetics
        self.updatedAt = updatedAt
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.theme = try container.decodeIfPresent(AppTheme.self, forKey: .theme) ?? .dark
        self.language = try container.decodeIfPresent(AppLanguage.self, forKey: .language) ?? .system
        self.controlMode = try container.decodeIfPresent(ControlMode.self, forKey: .controlMode) ?? .crown
        let rawCrown = try container.decodeIfPresent(Double.self, forKey: .crownSensitivityScale)
            ?? Self.defaultCrownSensitivityScale
        let rawRoll = try container.decodeIfPresent(Double.self, forKey: .rollMaxDegrees)
            ?? Self.defaultRollMaxDegrees
        self.crownSensitivityScale = Self.clampedCrownSensitivity(rawCrown)
        self.rollMaxDegrees = Self.nearestRollMaxDegrees(rawRoll)
        self.cosmetics = try container.decodeIfPresent(CosmeticSelection.self, forKey: .cosmetics) ?? .default
        self.updatedAt = try container.decodeIfPresent(TimeInterval.self, forKey: .updatedAt) ?? 0
    }

    public static func clampedCrownSensitivity(_ value: Double) -> Double {
        let clamped = Math2D.clamp(
            value,
            min: crownSensitivityRange.lowerBound,
            max: crownSensitivityRange.upperBound
        )
        return (clamped * 10.0).rounded() / 10.0
    }

    public static func nearestRollMaxDegrees(_ value: Double) -> Double {
        rollMaxDegreesSteps.min(by: { abs($0 - value) < abs($1 - value) }) ?? defaultRollMaxDegrees
    }

    /// Returns the next crown sensitivity scale when stepping by `delta` (`+1` = more sensitive, `-1` = calmer).
    public static func steppedCrownSensitivity(from current: Double, by delta: Int) -> Double {
        let clamped = clampedCrownSensitivity(current)
        let idx = crownSensitivitySteps.enumerated().min(by: {
            abs($0.element - clamped) < abs($1.element - clamped)
        })?.offset ?? 2
        let nextIdx = max(0, min(crownSensitivitySteps.count - 1, idx + delta))
        return crownSensitivitySteps[nextIdx]
    }

    /// Returns the next roll full-lock angle when stepping sensitivity by `delta` (`+1` = smaller angle / more sensitive).
    public static func steppedRollMaxDegrees(from current: Double, by delta: Int) -> Double {
        let nearest = nearestRollMaxDegrees(current)
        let idx = rollMaxDegreesSteps.firstIndex(of: nearest) ?? 2
        let nextIdx = max(0, min(rollMaxDegreesSteps.count - 1, idx + delta))
        return rollMaxDegreesSteps[nextIdx]
    }

    /// Normalized `[0, 1]` fill ratio for the Crown DPI progress bar.
    public var crownSensitivityProgress: Double {
        let span = Self.crownSensitivityRange.upperBound - Self.crownSensitivityRange.lowerBound
        guard span > 0 else { return 0.5 }
        return Math2D.clamp(
            (crownSensitivityScale - Self.crownSensitivityRange.lowerBound) / span,
            min: 0,
            max: 1
        )
    }

    /// Normalized `[0, 1]` fill ratio for the Roll DPI progress bar (`0` = ±33° calm, `1` = ±18° sharp).
    public var rollSensitivityProgress: Double {
        let idx = Self.rollMaxDegreesSteps.firstIndex(of: Self.nearestRollMaxDegrees(rollMaxDegrees)) ?? 2
        guard Self.rollMaxDegreesSteps.count > 1 else { return 0.5 }
        return Double(idx) / Double(Self.rollMaxDegreesSteps.count - 1)
    }

    /// Last-write-wins merge: adopts `incoming` only if it is strictly newer.
    public func merging(incoming: HairpinPreferences) -> HairpinPreferences {
        incoming.updatedAt > updatedAt ? incoming : self
    }
}

/// Track best score & trace synced from Apple Watch to iPhone Companion.
public struct SyncedBestRecord: Codable, Equatable, Sendable {
    public let slotID: String
    public let bestScore: Int
    public let bestTrace: [TraceSample]
    public let updatedAt: TimeInterval

    public init(
        slotID: String,
        bestScore: Int,
        bestTrace: [TraceSample],
        updatedAt: TimeInterval = 0
    ) {
        self.slotID = slotID
        self.bestScore = bestScore
        self.bestTrace = bestTrace
        self.updatedAt = updatedAt
    }
}

/// Full WatchConnectivity sync envelope exchanged between iPhone and Apple Watch.
public struct CompanionSyncPayload: Codable, Equatable, Sendable {
    public static let contextKey = "hairpin.sync.payload.v1"
    public static let pingMessageKey = "hairpin.sync.ping.v1"

    public static func makePingMessage() -> [String: Any] {
        [pingMessageKey: true]
    }

    public static func isPingMessage(_ message: [String: Any]) -> Bool {
        (message[pingMessageKey] as? Bool) == true
    }

    public var preferences: HairpinPreferences
    public var bestRecords: [String: SyncedBestRecord]
    public var campaignProgress: CampaignProgress

    private enum CodingKeys: String, CodingKey {
        case preferences
        case bestRecords
        case campaignProgress
    }

    public init(
        preferences: HairpinPreferences = HairpinPreferences(),
        bestRecords: [String: SyncedBestRecord] = [:],
        campaignProgress: CampaignProgress = CampaignProgress()
    ) {
        self.preferences = preferences
        self.bestRecords = bestRecords
        self.campaignProgress = campaignProgress
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.preferences = try container.decodeIfPresent(HairpinPreferences.self, forKey: .preferences)
            ?? HairpinPreferences()
        self.bestRecords = try container.decodeIfPresent([String: SyncedBestRecord].self, forKey: .bestRecords)
            ?? [:]
        self.campaignProgress = try container.decodeIfPresent(CampaignProgress.self, forKey: .campaignProgress)
            ?? CampaignProgress()
    }

    /// Merges preferences via last-write-wins, 30s track records by highest score, and campaign progress monotonically.
    public func merging(incoming: CompanionSyncPayload) -> CompanionSyncPayload {
        let mergedPrefs = preferences.merging(incoming: incoming.preferences)
        var mergedRecords = bestRecords
        for (slotID, candidate) in incoming.bestRecords {
            if let existing = mergedRecords[slotID] {
                if candidate.bestScore > existing.bestScore
                    || (candidate.bestScore == existing.bestScore && candidate.updatedAt > existing.updatedAt) {
                    mergedRecords[slotID] = candidate
                }
            } else {
                mergedRecords[slotID] = candidate
            }
        }
        let mergedCampaign = campaignProgress.merging(incoming: incoming.campaignProgress)
        return CompanionSyncPayload(
            preferences: mergedPrefs,
            bestRecords: mergedRecords,
            campaignProgress: mergedCampaign
        )
    }

    /// Encodes into a property-list-safe dictionary for `WCSession` application context / messages.
    public func encodeToContext() -> [String: Any]? {
        guard let data = try? JSONEncoder().encode(self) else { return nil }
        return [Self.contextKey: data]
    }

    /// Decodes from a `WCSession` application context or message dictionary.
    public static func decode(fromContext context: [String: Any]) -> CompanionSyncPayload? {
        guard let data = context[contextKey] as? Data else { return nil }
        return try? JSONDecoder().decode(CompanionSyncPayload.self, from: data)
    }
}
