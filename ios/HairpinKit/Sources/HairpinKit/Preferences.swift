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

    public static let defaultPhoneTouchSensitivityScale: Double = 1.0
    public static let phoneTouchSensitivityRange: ClosedRange<Double> = 0.6...1.6
    public static let phoneTouchSensitivitySteps: [Double] = [0.6, 0.8, 1.0, 1.2, 1.4, 1.6]

    public static let defaultPhoneTiltMaxDegrees: Double = 25.0
    /// Ordered from lowest sensitivity (calmest, ±33°) to highest sensitivity (sharpest, ±17°).
    public static let phoneTiltMaxDegreesSteps: [Double] = [33.0, 29.0, 25.0, 21.0, 17.0]
    public static let phoneTiltMaxDegreesRange: ClosedRange<Double> = 17.0...33.0

    public static let defaultScoreAttackDurationMinutes: Int = 3
    public static let scoreAttackDurationMinuteSteps: [Int] = [1, 2, 3, 4, 5]
    public static let scoreAttackDurationMinuteRange: ClosedRange<Int> = 1...5

    /// Visual appearance for iPhone Companion (Apple Watch always stays pure OLED dark).
    public var theme: AppTheme
    public var language: AppLanguage
    public var controlMode: ControlMode
    /// Digital Crown steering sensitivity multiplier (`0.6...1.6`, default `1.0`).
    public var crownSensitivityScale: Double
    /// Wrist roll full-lock angle in degrees (`[38, 34, 30, 26, 22]`, default `30.0`; smaller = more sensitive).
    public var rollMaxDegrees: Double
    /// Active iPhone native steering mode (`.touch` default or `.tilt`).
    public var phoneControlMode: PhoneControlMode
    /// iPhone touch hold steering sensitivity multiplier (`0.6...1.6`, default `1.0`).
    public var phoneTouchSensitivityScale: Double
    /// iPhone landscape tilt full-lock angle in degrees (`[33, 29, 25, 21, 17]`, default `25.0`; smaller = more sensitive).
    public var phoneTiltMaxDegrees: Double
    /// Shows left/right touch zone hint overlays on race start (default `true`).
    public var showTouchZoneHints: Bool
    /// Enables CoreHaptics road/drift feedback on iPhone (default `true`).
    public var phoneHapticsEnabled: Bool
    /// Automatically fires Nitro as soon as charge reaches 100% (default `false` = manual tap/double-tap).
    public var autoTriggerNitro: Bool
    /// Shows the live in-race mini-map (iPhone full card / Watch edge corner progress rail; default `true`).
    public var showMiniMap: Bool
    /// Drift Score Attack countdown duration in whole minutes (`1...5`, default `3`).
    public var scoreAttackDurationMinutes: Int
    /// Active car livery & drift trail cosmetic loadout (unlocked via Campaign star milestones).
    public var cosmetics: CosmeticSelection
    /// Unix timestamp (seconds) of the latest local edit for last-write-wins merging.
    public var updatedAt: TimeInterval

    public var scoreAttackDurationSeconds: Double {
        Double(Self.clampedScoreAttackDurationMinutes(scoreAttackDurationMinutes)) * 60.0
    }

    private enum CodingKeys: String, CodingKey {
        case theme
        case language
        case controlMode
        case crownSensitivityScale
        case rollMaxDegrees
        case phoneControlMode
        case phoneTouchSensitivityScale
        case phoneTiltMaxDegrees
        case showTouchZoneHints
        case phoneHapticsEnabled
        case autoTriggerNitro
        case showMiniMap
        case scoreAttackDurationMinutes
        case cosmetics
        case updatedAt
    }

    public init(
        theme: AppTheme = .dark,
        language: AppLanguage = .system,
        controlMode: ControlMode = .crown,
        crownSensitivityScale: Double = HairpinPreferences.defaultCrownSensitivityScale,
        rollMaxDegrees: Double = HairpinPreferences.defaultRollMaxDegrees,
        phoneControlMode: PhoneControlMode = .touch,
        phoneTouchSensitivityScale: Double = HairpinPreferences.defaultPhoneTouchSensitivityScale,
        phoneTiltMaxDegrees: Double = HairpinPreferences.defaultPhoneTiltMaxDegrees,
        showTouchZoneHints: Bool = true,
        phoneHapticsEnabled: Bool = true,
        autoTriggerNitro: Bool = false,
        showMiniMap: Bool = true,
        scoreAttackDurationMinutes: Int = HairpinPreferences.defaultScoreAttackDurationMinutes,
        cosmetics: CosmeticSelection = .default,
        updatedAt: TimeInterval = 0
    ) {
        self.theme = theme
        self.language = language
        self.controlMode = controlMode
        self.crownSensitivityScale = Self.clampedCrownSensitivity(crownSensitivityScale)
        self.rollMaxDegrees = Self.nearestRollMaxDegrees(rollMaxDegrees)
        self.phoneControlMode = phoneControlMode
        self.phoneTouchSensitivityScale = Self.clampedPhoneTouchSensitivity(phoneTouchSensitivityScale)
        self.phoneTiltMaxDegrees = Self.nearestPhoneTiltMaxDegrees(phoneTiltMaxDegrees)
        self.showTouchZoneHints = showTouchZoneHints
        self.phoneHapticsEnabled = phoneHapticsEnabled
        self.autoTriggerNitro = autoTriggerNitro
        self.showMiniMap = showMiniMap
        self.scoreAttackDurationMinutes = Self.clampedScoreAttackDurationMinutes(scoreAttackDurationMinutes)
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
        self.phoneControlMode = try container.decodeIfPresent(PhoneControlMode.self, forKey: .phoneControlMode)
            ?? .touch
        let rawPhoneTouch = try container.decodeIfPresent(Double.self, forKey: .phoneTouchSensitivityScale)
            ?? Self.defaultPhoneTouchSensitivityScale
        let rawPhoneTilt = try container.decodeIfPresent(Double.self, forKey: .phoneTiltMaxDegrees)
            ?? Self.defaultPhoneTiltMaxDegrees
        self.phoneTouchSensitivityScale = Self.clampedPhoneTouchSensitivity(rawPhoneTouch)
        self.phoneTiltMaxDegrees = Self.nearestPhoneTiltMaxDegrees(rawPhoneTilt)
        self.showTouchZoneHints = try container.decodeIfPresent(Bool.self, forKey: .showTouchZoneHints) ?? true
        self.phoneHapticsEnabled = try container.decodeIfPresent(Bool.self, forKey: .phoneHapticsEnabled) ?? true
        self.autoTriggerNitro = try container.decodeIfPresent(Bool.self, forKey: .autoTriggerNitro) ?? false
        self.showMiniMap = try container.decodeIfPresent(Bool.self, forKey: .showMiniMap) ?? true
        let rawDuration = try container.decodeIfPresent(Int.self, forKey: .scoreAttackDurationMinutes)
            ?? Self.defaultScoreAttackDurationMinutes
        self.scoreAttackDurationMinutes = Self.clampedScoreAttackDurationMinutes(rawDuration)
        self.cosmetics = try container.decodeIfPresent(CosmeticSelection.self, forKey: .cosmetics) ?? .default
        self.updatedAt = try container.decodeIfPresent(TimeInterval.self, forKey: .updatedAt) ?? 0
    }

    public static func clampedScoreAttackDurationMinutes(_ value: Int) -> Int {
        max(scoreAttackDurationMinuteRange.lowerBound, min(scoreAttackDurationMinuteRange.upperBound, value))
    }

    public static func steppedScoreAttackDurationMinutes(from current: Int, by delta: Int) -> Int {
        clampedScoreAttackDurationMinutes(clampedScoreAttackDurationMinutes(current) + delta)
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

    /// Normalized `[0, 1]` fill ratio for the Roll DPI progress bar (`0` = ±38° calm, `1` = ±22° sharp).
    public var rollSensitivityProgress: Double {
        let idx = Self.rollMaxDegreesSteps.firstIndex(of: Self.nearestRollMaxDegrees(rollMaxDegrees)) ?? 2
        guard Self.rollMaxDegreesSteps.count > 1 else { return 0.5 }
        return Double(idx) / Double(Self.rollMaxDegreesSteps.count - 1)
    }

    public static func clampedPhoneTouchSensitivity(_ value: Double) -> Double {
        let clamped = Math2D.clamp(
            value,
            min: phoneTouchSensitivityRange.lowerBound,
            max: phoneTouchSensitivityRange.upperBound
        )
        return (clamped * 10.0).rounded() / 10.0
    }

    public static func nearestPhoneTiltMaxDegrees(_ value: Double) -> Double {
        phoneTiltMaxDegreesSteps.min(by: { abs($0 - value) < abs($1 - value) }) ?? defaultPhoneTiltMaxDegrees
    }

    /// Returns the next phone touch sensitivity scale when stepping by `delta` (`+1` = sharper, `-1` = calmer).
    public static func steppedPhoneTouchSensitivity(from current: Double, by delta: Int) -> Double {
        let clamped = clampedPhoneTouchSensitivity(current)
        let idx = phoneTouchSensitivitySteps.enumerated().min(by: {
            abs($0.element - clamped) < abs($1.element - clamped)
        })?.offset ?? 2
        let nextIdx = max(0, min(phoneTouchSensitivitySteps.count - 1, idx + delta))
        return phoneTouchSensitivitySteps[nextIdx]
    }

    /// Returns the next phone tilt full-lock angle when stepping sensitivity by `delta` (`+1` = smaller angle / sharper).
    public static func steppedPhoneTiltMaxDegrees(from current: Double, by delta: Int) -> Double {
        let nearest = nearestPhoneTiltMaxDegrees(current)
        let idx = phoneTiltMaxDegreesSteps.firstIndex(of: nearest) ?? 2
        let nextIdx = max(0, min(phoneTiltMaxDegreesSteps.count - 1, idx + delta))
        return phoneTiltMaxDegreesSteps[nextIdx]
    }

    /// Normalized `[0, 1]` fill ratio for the phone touch sensitivity progress bar.
    public var phoneTouchSensitivityProgress: Double {
        let span = Self.phoneTouchSensitivityRange.upperBound - Self.phoneTouchSensitivityRange.lowerBound
        guard span > 0 else { return 0.5 }
        return Math2D.clamp(
            (phoneTouchSensitivityScale - Self.phoneTouchSensitivityRange.lowerBound) / span,
            min: 0,
            max: 1
        )
    }

    /// Normalized `[0, 1]` fill ratio for the phone tilt sensitivity progress bar (`0` = ±33° calm, `1` = ±17° sharp).
    public var phoneTiltSensitivityProgress: Double {
        let idx = Self.phoneTiltMaxDegreesSteps.firstIndex(of: Self.nearestPhoneTiltMaxDegrees(phoneTiltMaxDegrees)) ?? 2
        guard Self.phoneTiltMaxDegreesSteps.count > 1 else { return 0.5 }
        return Double(idx) / Double(Self.phoneTiltMaxDegreesSteps.count - 1)
    }

    /// Last-write-wins merge: adopts `incoming` only if it is strictly newer.
    public func merging(incoming: HairpinPreferences) -> HairpinPreferences {
        incoming.updatedAt > updatedAt ? incoming : self
    }
}

/// Track best score & trace synced between Apple Watch and iPhone Companion.
public struct SyncedBestRecord: Codable, Equatable, Sendable {
    public let slotID: String
    public let bestScore: Int
    public let bestTrace: [TraceSample]
    public let updatedAt: TimeInterval
    public let inputSource: InputSource

    private enum CodingKeys: String, CodingKey {
        case slotID
        case bestScore
        case bestTrace
        case updatedAt
        case inputSource
    }

    public init(
        slotID: String,
        bestScore: Int,
        bestTrace: [TraceSample],
        updatedAt: TimeInterval = 0,
        inputSource: InputSource = .watchCrown
    ) {
        self.slotID = slotID
        self.bestScore = bestScore
        self.bestTrace = bestTrace
        self.updatedAt = updatedAt
        self.inputSource = inputSource
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.slotID = try container.decode(String.self, forKey: .slotID)
        self.bestScore = try container.decode(Int.self, forKey: .bestScore)
        self.bestTrace = try container.decode([TraceSample].self, forKey: .bestTrace)
        self.updatedAt = try container.decodeIfPresent(TimeInterval.self, forKey: .updatedAt) ?? 0
        self.inputSource = try container.decodeIfPresent(InputSource.self, forKey: .inputSource) ?? .watchCrown
    }
}

/// Full WatchConnectivity sync envelope exchanged between iPhone and Apple Watch.
/// Version `v2` intentionally resets legacy 50-level / 30s-only progress across paired devices
/// while keeping user preferences intact.
public struct CompanionSyncPayload: Codable, Equatable, Sendable {
    public static let contextKey = "hairpin.sync.payload.v2"
    public static let pingMessageKey = "hairpin.sync.ping.v1"

    public static func makePingMessage() -> [String: Any] {
        [pingMessageKey: true]
    }

    public static func isPingMessage(_ message: [String: Any]) -> Bool {
        (message[pingMessageKey] as? Bool) == true
    }

    public var preferences: HairpinPreferences
    public var bestRecords: [String: SyncedBestRecord]
    /// Independent 30s Score Attack personal bests split by `(slotID, InputSource)`.
    public var personalBests: PersonalBestStore
    public var campaignProgress: CampaignProgress

    private enum CodingKeys: String, CodingKey {
        case preferences
        case bestRecords
        case personalBests
        case campaignProgress
    }

    public init(
        preferences: HairpinPreferences = HairpinPreferences(),
        bestRecords: [String: SyncedBestRecord] = [:],
        personalBests: PersonalBestStore? = nil,
        campaignProgress: CampaignProgress = CampaignProgress()
    ) {
        self.preferences = preferences
        self.bestRecords = bestRecords
        self.personalBests = personalBests ?? PersonalBestStore(legacyRecords: bestRecords)
        self.campaignProgress = campaignProgress
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.preferences = try container.decodeIfPresent(HairpinPreferences.self, forKey: .preferences)
            ?? HairpinPreferences()
        let decodedLegacy = try container.decodeIfPresent([String: SyncedBestRecord].self, forKey: .bestRecords)
            ?? [:]
        self.bestRecords = decodedLegacy
        self.personalBests = try container.decodeIfPresent(PersonalBestStore.self, forKey: .personalBests)
            ?? PersonalBestStore(legacyRecords: decodedLegacy)
        self.campaignProgress = try container.decodeIfPresent(CampaignProgress.self, forKey: .campaignProgress)
            ?? CampaignProgress()
    }

    /// Merges preferences via last-write-wins, 30s track records by highest score (both legacy and per-source),
    /// and campaign progress monotonically.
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
        let mergedPersonalBests = personalBests.merging(incoming: incoming.personalBests)
        let mergedCampaign = campaignProgress.merging(incoming: incoming.campaignProgress)
        return CompanionSyncPayload(
            preferences: mergedPrefs,
            bestRecords: mergedRecords,
            personalBests: mergedPersonalBests,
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
