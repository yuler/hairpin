import Foundation

/// Parameterized geometry profile controlling road width, lane progression, and corner cadence.
public struct TrackProfile: Sendable, Equatable, Codable {
    public let halfWidth: Double
    /// Progressive lane-count stages along the track (e.g. `[4, 3, 2]`).
    public let laneStages: [Int]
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
        laneStages: [Int]? = nil,
        cornerCount: Int,
        hairpinProbability: Double,
        forcedHairpinStride: Int?,
        hairpinSwingRange: ClosedRange<Double>,
        sCurveSwingRange: ClosedRange<Double>,
        hairpinAdvanceRange: ClosedRange<Double>,
        sCurveAdvanceRange: ClosedRange<Double>
    ) {
        self.halfWidth = halfWidth
        if let laneStages, !laneStages.isEmpty {
            self.laneStages = laneStages
        } else {
            let inferred = max(
                TrackLaneMetrics.minLanes,
                min(TrackLaneMetrics.maxLanes, Int(TrackLaneMetrics.continuousLanes(forHalfWidth: halfWidth).rounded()))
            )
            self.laneStages = [inferred]
        }
        self.cornerCount = cornerCount
        self.hairpinProbability = hairpinProbability
        self.forcedHairpinStride = forcedHairpinStride
        self.hairpinSwingRange = hairpinSwingRange
        self.sCurveSwingRange = sCurveSwingRange
        self.hairpinAdvanceRange = hairpinAdvanceRange
        self.sCurveAdvanceRange = sCurveAdvanceRange
    }

    /// Standard Daily Touge profile: starts 4 lanes wide, narrows to 3 lanes mid-pass and 2 lanes late.
    public static let dailyStandard = TrackProfile(
        halfWidth: DailyTouge.defaultHalfWidth,
        laneStages: [4, 3, 2],
        cornerCount: 16,
        hairpinProbability: 0.55,
        forcedHairpinStride: 3,
        hairpinSwingRange: 105...148,
        sCurveSwingRange: 62...96,
        hairpinAdvanceRange: 135...175,
        sCurveAdvanceRange: 175...225
    )

    /// Wide 5→4 lane road with flowing high-speed S-curves for onboarding and rhythm practice.
    public static let warmupFlow = TrackProfile(
        halfWidth: 56.0,
        laneStages: [5, 4],
        cornerCount: 15,
        hairpinProbability: 0.18,
        forcedHairpinStride: nil,
        hairpinSwingRange: 86...114,
        sCurveSwingRange: 54...84,
        hairpinAdvanceRange: 172...210,
        sCurveAdvanceRange: 192...238
    )

    /// Balanced classic mountain pass benchmark tapering from 4 lanes down to 3 lanes.
    public static let classicTouge = TrackProfile(
        halfWidth: 44.0,
        laneStages: [4, 3],
        cornerCount: 16,
        hairpinProbability: 0.55,
        forcedHairpinStride: 3,
        hairpinSwingRange: 105...148,
        sCurveSwingRange: 62...96,
        hairpinAdvanceRange: 135...175,
        sCurveAdvanceRange: 175...225
    )

    /// High-density consecutive hairpins narrowing 4→3→2 lanes for pendulum chains and handbrake entries.
    public static let hairpinRush = TrackProfile(
        halfWidth: 38.0,
        laneStages: [4, 3, 2],
        cornerCount: 18,
        hairpinProbability: 0.85,
        forcedHairpinStride: 2,
        hairpinSwingRange: 112...152,
        sCurveSwingRange: 75...104,
        hairpinAdvanceRange: 124...158,
        sCurveAdvanceRange: 156...188
    )

    /// Narrow 3→2 lane high-risk mountain gorge designed for close wall-tap sparks.
    public static let razorGorge = TrackProfile(
        halfWidth: 32.0,
        laneStages: [3, 2],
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

/// Playable track entry: a 50-level Campaign Time Trial stage, today's Daily Touge, or a curated 30s stage.
public enum TrackSlot: Sendable, Equatable, Hashable, Codable, Identifiable {
    case daily(DailySeed)
    case curated(CuratedStage)
    case campaign(Int)

    public var id: String {
        switch self {
        case .daily(let seed):
            return "daily-\(seed.rawValue)"
        case .curated(let stage):
            return "stage-\(stage.rawValue)"
        case .campaign(let levelNumber):
            return "campaign-\(levelNumber)"
        }
    }

    public var seed: DailySeed {
        switch self {
        case .daily(let seed): return seed
        case .curated(let stage): return stage.seed
        case .campaign(let levelNumber): return CampaignCatalog.level(levelNumber).seed
        }
    }

    public var profile: TrackProfile {
        switch self {
        case .daily: return .dailyStandard
        case .curated(let stage): return stage.profile
        case .campaign: return .dailyStandard
        }
    }

    /// Compact tag (`#MMDD` for daily, `S1`–`S4` for curated stages, `L1`–`L50` for campaign levels).
    public var shortTag: String {
        switch self {
        case .daily(let seed): return seed.shortTag
        case .curated(let stage): return stage.badgeTag
        case .campaign(let levelNumber): return "L\(levelNumber)"
        }
    }

    public var isDaily: Bool {
        if case .daily = self { return true }
        return false
    }

    public var isCampaign: Bool {
        if case .campaign = self { return true }
        return false
    }

    public var campaignLevel: CampaignLevel? {
        if case .campaign(let number) = self {
            return CampaignCatalog.level(number)
        }
        return nil
    }

    public var runMode: RunMode {
        isCampaign ? .timeTrial : .scoreAttack30s
    }

    /// Resolves a slot ID string back to a `TrackSlot` (supports `daily-*`, `stage-*`, `campaign-*`).
    public static func from(slotID: String, date: Date = .now, calendar: Calendar = .current) -> TrackSlot? {
        if slotID.hasPrefix("campaign-"), let num = Int(slotID.dropFirst("campaign-".count)),
           (1...CampaignCatalog.totalLevels).contains(num) {
            return .campaign(num)
        }
        if slotID.hasPrefix("stage-") {
            let raw = String(slotID.dropFirst("stage-".count))
            if let stage = CuratedStage(rawValue: raw) {
                return .curated(stage)
            }
        }
        if slotID.hasPrefix("daily-"), let raw = Int(slotID.dropFirst("daily-".count)) {
            return .daily(DailySeed(rawValue: raw))
        }
        return allSlots(for: date, calendar: calendar).first { $0.id == slotID }
    }

    /// All 50 campaign slots in ascending order.
    public static var campaignSlots: [TrackSlot] {
        (1...CampaignCatalog.totalLevels).map(TrackSlot.campaign)
    }

    /// Score-attack 30s slots: today's Daily Touge followed by all curated stages (S1–S4).
    public static func scoreAttackSlots(for date: Date, calendar: Calendar = .current) -> [TrackSlot] {
        let daily = TrackSlot.daily(DailySeed.forDate(date, calendar: calendar))
        return [daily] + CuratedStage.allCases.map(TrackSlot.curated)
    }

    /// Default 30s slots order: Daily Touge first, followed by all curated stages (preserved for compatibility).
    public static func allSlots(for date: Date, calendar: Calendar = .current) -> [TrackSlot] {
        scoreAttackSlots(for: date, calendar: calendar)
    }

    public func generateTrack() -> DailyTouge {
        switch self {
        case .campaign(let levelNumber):
            return CampaignCatalog.generateTrack(for: levelNumber)
        case .daily, .curated:
            return DailyTouge.generate(seed: seed, profile: profile)
        }
    }
}
