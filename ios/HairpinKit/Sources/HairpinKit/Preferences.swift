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
    public var theme: AppTheme
    public var language: AppLanguage
    public var controlMode: ControlMode
    /// Unix timestamp (seconds) of the latest local edit for last-write-wins merging.
    public var updatedAt: TimeInterval

    public init(
        theme: AppTheme = .dark,
        language: AppLanguage = .system,
        controlMode: ControlMode = .crown,
        updatedAt: TimeInterval = 0
    ) {
        self.theme = theme
        self.language = language
        self.controlMode = controlMode
        self.updatedAt = updatedAt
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

    public var preferences: HairpinPreferences
    public var bestRecords: [String: SyncedBestRecord]

    public init(
        preferences: HairpinPreferences = HairpinPreferences(),
        bestRecords: [String: SyncedBestRecord] = [:]
    ) {
        self.preferences = preferences
        self.bestRecords = bestRecords
    }

    /// Merges preferences via last-write-wins and track records by highest score.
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
        return CompanionSyncPayload(preferences: mergedPrefs, bestRecords: mergedRecords)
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
