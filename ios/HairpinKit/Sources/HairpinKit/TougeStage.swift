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

    /// Sweeping 4→3 lane misty ridge with long flowing bends and fast transitions.
    public static let mistRidge = TrackProfile(
        halfWidth: 46.0,
        laneStages: [4, 3],
        cornerCount: 16,
        hairpinProbability: 0.42,
        forcedHairpinStride: 4,
        hairpinSwingRange: 98...136,
        sCurveSwingRange: 68...102,
        hairpinAdvanceRange: 152...188,
        sCurveAdvanceRange: 180...226
    )

    /// Technical 4→3 lane loose-gravel pass mixing medium hairpins and brisk S-bends.
    public static let gravelPass = TrackProfile(
        halfWidth: 42.0,
        laneStages: [4, 3],
        cornerCount: 17,
        hairpinProbability: 0.65,
        forcedHairpinStride: 3,
        hairpinSwingRange: 106...144,
        sCurveSwingRange: 68...98,
        hairpinAdvanceRange: 136...170,
        sCurveAdvanceRange: 164...204
    )

    /// Rhythmic 4→3→2 lane double-switchback pass built for continuous pendulum combos.
    public static let twinSwitchback = TrackProfile(
        halfWidth: 38.0,
        laneStages: [4, 3, 2],
        cornerCount: 18,
        hairpinProbability: 0.78,
        forcedHairpinStride: 2,
        hairpinSwingRange: 116...154,
        sCurveSwingRange: 72...100,
        hairpinAdvanceRange: 126...158,
        sCurveAdvanceRange: 156...192
    )

    /// High-altitude 3→2 lane frozen ridge with wide slip arcs and tight icy exits.
    public static let frostCrest = TrackProfile(
        halfWidth: 34.0,
        laneStages: [3, 2],
        cornerCount: 18,
        hairpinProbability: 0.72,
        forcedHairpinStride: 3,
        hairpinSwingRange: 104...142,
        sCurveSwingRange: 70...104,
        hairpinAdvanceRange: 132...166,
        sCurveAdvanceRange: 160...196
    )

    /// Ultimate 3→2 lane technical night pass with relentless hairpins and narrow guardrails.
    public static let midnightAbyss = TrackProfile(
        halfWidth: 32.0,
        laneStages: [3, 2],
        cornerCount: 19,
        hairpinProbability: 0.90,
        forcedHairpinStride: 2,
        hairpinSwingRange: 114...156,
        sCurveSwingRange: 78...108,
        hairpinAdvanceRange: 122...154,
        sCurveAdvanceRange: 148...180
    )
}

/// Nine fixed-seed curated stages (`S1`–`S9`) offering distinct road widths, surfaces, and corner rhythms.
/// Combined with today's Daily Touge, Drift Score Attack provides 10 playable routes.
public enum CuratedStage: String, CaseIterable, Sendable, Equatable, Hashable, Codable, Identifiable {
    case warmupFlow = "warmup_flow"
    case classicTouge = "classic_touge"
    case hairpinRush = "hairpin_rush"
    case razorGorge = "razor_gorge"
    case mistRidge = "mist_ridge"
    case gravelPass = "gravel_pass"
    case twinSwitchback = "twin_switchback"
    case frostCrest = "frost_crest"
    case midnightAbyss = "midnight_abyss"

    public var id: String { rawValue }

    /// Fixed deterministic seed distinct from `YYYYMMDD` calendar seeds.
    public var seed: DailySeed {
        switch self {
        case .warmupFlow: return DailySeed(rawValue: 900_101)
        case .classicTouge: return DailySeed(rawValue: 900_202)
        case .hairpinRush: return DailySeed(rawValue: 900_303)
        case .razorGorge: return DailySeed(rawValue: 900_404)
        case .mistRidge: return DailySeed(rawValue: 900_505)
        case .gravelPass: return DailySeed(rawValue: 900_606)
        case .twinSwitchback: return DailySeed(rawValue: 900_707)
        case .frostCrest: return DailySeed(rawValue: 900_808)
        case .midnightAbyss: return DailySeed(rawValue: 900_909)
        }
    }

    public var profile: TrackProfile {
        switch self {
        case .warmupFlow: return .warmupFlow
        case .classicTouge: return .classicTouge
        case .hairpinRush: return .hairpinRush
        case .razorGorge: return .razorGorge
        case .mistRidge: return .mistRidge
        case .gravelPass: return .gravelPass
        case .twinSwitchback: return .twinSwitchback
        case .frostCrest: return .frostCrest
        case .midnightAbyss: return .midnightAbyss
        }
    }

    /// Compact stage badge shown in the top bar and result header (`S1`–`S9`).
    public var badgeTag: String {
        switch self {
        case .warmupFlow: return "S1"
        case .classicTouge: return "S2"
        case .hairpinRush: return "S3"
        case .razorGorge: return "S4"
        case .mistRidge: return "S5"
        case .gravelPass: return "S6"
        case .twinSwitchback: return "S7"
        case .frostCrest: return "S8"
        case .midnightAbyss: return "S9"
        }
    }

    /// Localization key for the stage's display title.
    public var titleKey: String {
        switch self {
        case .warmupFlow: return "stage_warmup_flow"
        case .classicTouge: return "stage_classic_touge"
        case .hairpinRush: return "stage_hairpin_rush"
        case .razorGorge: return "stage_razor_gorge"
        case .mistRidge: return "stage_mist_ridge"
        case .gravelPass: return "stage_gravel_pass"
        case .twinSwitchback: return "stage_twin_switchback"
        case .frostCrest: return "stage_frost_crest"
        case .midnightAbyss: return "stage_midnight_abyss"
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

    /// Storage key isolating Drift Score Attack personal bests by `(route × durationMinutes)`.
    public func scoreAttackStorageKey(durationMinutes: Int) -> String {
        let clamped = HairpinPreferences.clampedScoreAttackDurationMinutes(durationMinutes)
        return "\(id)-d\(clamped)m"
    }

    /// All campaign slots in ascending order.
    public static var campaignSlots: [TrackSlot] {
        (1...CampaignCatalog.totalLevels).map(TrackSlot.campaign)
    }

    /// Score-attack slots: today's Daily Touge followed by all 9 curated stages (S1–S9), 10 routes total.
    public static func scoreAttackSlots(for date: Date, calendar: Calendar = .current) -> [TrackSlot] {
        let daily = TrackSlot.daily(DailySeed.forDate(date, calendar: calendar))
        return [daily] + CuratedStage.allCases.map(TrackSlot.curated)
    }

    /// Default Score Attack slots order: Daily Touge first, followed by all curated stages (preserved for compatibility).
    public static func allSlots(for date: Date, calendar: Calendar = .current) -> [TrackSlot] {
        scoreAttackSlots(for: date, calendar: calendar)
    }

    public func generateTrack(durationSeconds: Double = RunEngine.defaultScoreAttackDuration) -> DailyTouge {
        switch self {
        case .campaign(let levelNumber):
            return CampaignCatalog.generateTrack(for: levelNumber)
        case .daily, .curated:
            return DailyTouge.generate(seed: seed, profile: profile, durationSeconds: durationSeconds)
        }
    }
}
