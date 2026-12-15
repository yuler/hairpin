import Foundation

/// Parameterized geometry profile controlling road width and corner cadence.
public struct TrackProfile: Sendable, Equatable, Codable {
    public let halfWidth: Double
    public let cornerCount: Int
    public let hairpinProbability: Double
    /// Optional cadence stride (e.g. `3` forces a hairpin every 3rd corner).
    public let forcedHairpinStride: Int?
    public let hairpinSwingRange: ClosedRange<Double>
    public let sCurveSwingRange: ClosedRange<Double>
    public let hairpinAdvanceRange: ClosedRange<Double>
    public let sCurveAdvanceRange: ClosedRange<Double>

    public init(
        halfWidth: Double,
        cornerCount: Int,
        hairpinProbability: Double,
        forcedHairpinStride: Int?,
        hairpinSwingRange: ClosedRange<Double>,
        sCurveSwingRange: ClosedRange<Double>,
        hairpinAdvanceRange: ClosedRange<Double>,
        sCurveAdvanceRange: ClosedRange<Double>
    ) {
        self.halfWidth = halfWidth
        self.cornerCount = cornerCount
        self.hairpinProbability = hairpinProbability
        self.forcedHairpinStride = forcedHairpinStride
        self.hairpinSwingRange = hairpinSwingRange
        self.sCurveSwingRange = sCurveSwingRange
        self.hairpinAdvanceRange = hairpinAdvanceRange
        self.sCurveAdvanceRange = sCurveAdvanceRange
    }

    /// Standard Daily Touge profile (matches original DailyTouge defaults exactly).
    public static let dailyStandard = TrackProfile(
        halfWidth: DailyTouge.defaultHalfWidth,
        cornerCount: 16,
        hairpinProbability: 0.55,
        forcedHairpinStride: 3,
        hairpinSwingRange: 105...148,
        sCurveSwingRange: 62...96,
        hairpinAdvanceRange: 135...175,
        sCurveAdvanceRange: 175...225
    )

    /// Wide road with flowing high-speed S-curves for onboarding and rhythm practice.
    public static let warmupFlow = TrackProfile(
        halfWidth: 38.5,
        cornerCount: 15,
        hairpinProbability: 0.18,
        forcedHairpinStride: nil,
        hairpinSwingRange: 86...114,
        sCurveSwingRange: 54...84,
        hairpinAdvanceRange: 172...210,
        sCurveAdvanceRange: 192...238
    )

    /// Balanced classic mountain pass benchmark with alternating S-curves and hairpins.
    public static let classicTouge = TrackProfile.dailyStandard

    /// High-density consecutive hairpins tuned for pendulum chains and handbrake entries.
    public static let hairpinRush = TrackProfile(
        halfWidth: 30.5,
        cornerCount: 18,
        hairpinProbability: 0.85,
        forcedHairpinStride: 2,
        hairpinSwingRange: 112...152,
        sCurveSwingRange: 75...104,
        hairpinAdvanceRange: 124...158,
        sCurveAdvanceRange: 156...188
    )

    /// Narrow, high-risk mountain gorge designed for close wall-tap sparks.
    public static let razorGorge = TrackProfile(
        halfWidth: 26.5,
        cornerCount: 18,
        hairpinProbability: 0.80,
        forcedHairpinStride: 2,
        hairpinSwingRange: 108...146,
        sCurveSwingRange: 74...102,
        hairpinAdvanceRange: 128...162,
        sCurveAdvanceRange: 154...186
    )
}

/// Four fixed-seed curated stages offering distinct road widths and corner rhythms.
public enum CuratedStage: String, CaseIterable, Sendable, Equatable, Hashable, Codable, Identifiable {
    case warmupFlow = "warmup_flow"
    case classicTouge = "classic_touge"
    case hairpinRush = "hairpin_rush"
    case razorGorge = "razor_gorge"

    public var id: String { rawValue }

    /// Fixed deterministic seed distinct from `YYYYMMDD` calendar seeds.
    public var seed: DailySeed {
        switch self {
        case .warmupFlow: return DailySeed(rawValue: 900_101)
        case .classicTouge: return DailySeed(rawValue: 900_202)
        case .hairpinRush: return DailySeed(rawValue: 900_303)
        case .razorGorge: return DailySeed(rawValue: 900_404)
        }
    }

    public var profile: TrackProfile {
        switch self {
        case .warmupFlow: return .warmupFlow
        case .classicTouge: return .classicTouge
        case .hairpinRush: return .hairpinRush
        case .razorGorge: return .razorGorge
        }
    }

    /// Compact stage badge shown in the top bar and result header (`S1`–`S4`).
    public var badgeTag: String {
        switch self {
        case .warmupFlow: return "S1"
        case .classicTouge: return "S2"
        case .hairpinRush: return "S3"
        case .razorGorge: return "S4"
        }
    }

    /// Localization key for the stage's display title.
    public var titleKey: String {
        switch self {
        case .warmupFlow: return "stage_warmup_flow"
        case .classicTouge: return "stage_classic_touge"
        case .hairpinRush: return "stage_hairpin_rush"
        case .razorGorge: return "stage_razor_gorge"
        }
    }
}

/// Playable track entry on the Watch Home carousel: today's Daily Touge or a curated stage.
public enum TrackSlot: Sendable, Equatable, Hashable, Codable, Identifiable {
    case daily(DailySeed)
    case curated(CuratedStage)

    public var id: String {
        switch self {
        case .daily(let seed):
            return "daily-\(seed.rawValue)"
        case .curated(let stage):
            return "stage-\(stage.rawValue)"
        }
    }

    public var seed: DailySeed {
        switch self {
        case .daily(let seed): return seed
        case .curated(let stage): return stage.seed
        }
    }

    public var profile: TrackProfile {
        switch self {
        case .daily: return .dailyStandard
        case .curated(let stage): return stage.profile
        }
    }

    /// Compact tag (`#MMDD` for daily, `S1`–`S4` for curated stages).
    public var shortTag: String {
        switch self {
        case .daily(let seed): return seed.shortTag
        case .curated(let stage): return stage.badgeTag
        }
    }

    public var isDaily: Bool {
        if case .daily = self { return true }
        return false
    }

    /// Default Watch Home carousel order: Daily Touge first, followed by all curated stages.
    public static func allSlots(for date: Date, calendar: Calendar = .current) -> [TrackSlot] {
        let daily = TrackSlot.daily(DailySeed.forDate(date, calendar: calendar))
        return [daily] + CuratedStage.allCases.map(TrackSlot.curated)
    }

    public func generateTrack() -> DailyTouge {
        DailyTouge.generate(seed: seed, profile: profile)
    }
}
