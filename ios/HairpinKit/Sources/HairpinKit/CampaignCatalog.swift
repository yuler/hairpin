import Foundation

/// Five progressive 10-level chapters forming the 50-level Campaign.
public enum CampaignChapter: Int, CaseIterable, Codable, Equatable, Hashable, Sendable, Identifiable {
    case academy = 1   // Lv 1–10: Onboarding & control mastery (10–15s, pure asphalt)
    case canyon = 2    // Lv 11–20: Flowing speed & boost pads (18–22s)
    case monsoon = 3   // Lv 21–30: Technical double-apex & wet/gravel grip (20–25s)
    case gorge = 4     // Lv 31–40: Narrow choke points, obstacles & hairpins (25–30s)
    case summit = 5    // Lv 41–50: Extreme ice switchbacks & ultimate 3★ pace (28–35s)

    public var id: Int { rawValue }

    public var levelRange: ClosedRange<Int> {
        let start = (rawValue - 1) * 10 + 1
        return start...(start + 9)
    }

    public var titleKey: String {
        switch self {
        case .academy: return "chapter_1_title"
        case .canyon: return "chapter_2_title"
        case .monsoon: return "chapter_3_title"
        case .gorge: return "chapter_4_title"
        case .summit: return "chapter_5_title"
        }
    }

    public var badgeTag: String {
        "CH\(rawValue)"
    }

    public static func chapter(for levelNumber: Int) -> CampaignChapter {
        let clamped = max(1, min(50, levelNumber))
        let idx = (clamped - 1) / 10 + 1
        return CampaignChapter(rawValue: idx) ?? .academy
    }
}

/// Time-trial medal / star thresholds in seconds (lower finish time = more stars).
public struct StarThresholds: Sendable, Equatable, Hashable, Codable {
    public let threeStar: Double
    public let twoStar: Double
    public let oneStar: Double

    public init(threeStar: Double, twoStar: Double, oneStar: Double) {
        self.threeStar = threeStar
        self.twoStar = twoStar
        self.oneStar = oneStar
    }

    /// Crossing the finish line always grants at least 1 star; beating 2★/3★ targets awards higher medals.
    public func stars(for elapsedTime: Double) -> Int {
        if elapsedTime <= threeStar { return 3 }
        if elapsedTime <= twoStar { return 2 }
        return 1
    }

    /// Calibrates target finish times from track finish distance and chapter pace factor.
    public static func calibrated(finishDistance: Double, chapter: CampaignChapter) -> StarThresholds {
        // Nominal speed ~112 u/s; clean apex + nitro pace can average ~118–126 u/s.
        let goldSpeed: Double = switch chapter {
        case .academy: 92.0
        case .canyon: 102.0
        case .monsoon: 106.0
        case .gorge: 110.0
        case .summit: 114.0
        }
        let silverSpeed = goldSpeed * 0.86
        let bronzeSpeed = goldSpeed * 0.70

        let t3 = ((finishDistance / goldSpeed) * 10.0).rounded() / 10.0
        let t2 = ((finishDistance / silverSpeed) * 10.0).rounded() / 10.0
        let t1 = ((finishDistance / bronzeSpeed) * 10.0).rounded() / 10.0
        return StarThresholds(threeStar: max(5.0, t3), twoStar: max(t3 + 1.5, t2), oneStar: max(t2 + 2.5, t1))
    }
}

/// Metadata for a single Campaign level (1...50).
public struct CampaignLevel: Sendable, Equatable, Hashable, Codable, Identifiable {
    public let number: Int
    public let chapter: CampaignChapter
    public let seed: DailySeed
    /// Optional concise pre-run onboarding hint key (set for Lv 1–10).
    public let hintKey: String?
    public let hasGuideLine: Bool
    public let starThresholds: StarThresholds

    public var id: Int { number }
    public var slotID: String { "campaign-\(number)" }
    public var shortTag: String { "L\(number)" }

    public init(
        number: Int,
        chapter: CampaignChapter,
        seed: DailySeed,
        hintKey: String?,
        hasGuideLine: Bool,
        starThresholds: StarThresholds
    ) {
        self.number = number
        self.chapter = chapter
        self.seed = seed
        self.hintKey = hintKey
        self.hasGuideLine = hasGuideLine
        self.starThresholds = starThresholds
    }
}

/// Deterministic 50-level Campaign catalog with hand-crafted onboarding (Lv 1–10)
/// and chapter-templated mountain stages (Lv 11–50).
public enum CampaignCatalog {
    public static let totalLevels: Int = 50

    /// All 50 campaign levels in ascending order (`1...50`).
    public static let allLevels: [CampaignLevel] = (1...totalLevels).map { makeLevel($0) }

    public static func level(_ number: Int) -> CampaignLevel {
        let clamped = max(1, min(totalLevels, number))
        return allLevels[clamped - 1]
    }

    public static func levels(in chapter: CampaignChapter) -> [CampaignLevel] {
        chapter.levelRange.map { level($0) }
    }

    public static func generateTrack(for levelNumber: Int) -> DailyTouge {
        let lvl = level(levelNumber)
        let bp = blueprint(for: lvl.number)
        return DailyTouge.generate(blueprint: bp, includeGuideLine: lvl.hasGuideLine)
    }

    public static func blueprint(for levelNumber: Int) -> TrackBlueprint {
        let n = max(1, min(totalLevels, levelNumber))
        let seed = DailySeed(rawValue: 700_000 + n * 101)
        if n <= 10 {
            return onboardingBlueprint(level: n, seed: seed)
        }
        return chapterBlueprint(level: n, seed: seed)
    }

    // MARK: - Internal Builders

    private static func makeLevel(_ number: Int) -> CampaignLevel {
        let chapter = CampaignChapter.chapter(for: number)
        let seed = DailySeed(rawValue: 700_000 + number * 101)
        let hintKey: String? = number <= 10 ? "campaign_hint_\(number)" : nil
        let hasGuideLine = number <= 8
        let bp = blueprint(for: number)
        let estimatedDist = 120.0 + bp.segments.reduce(0.0) { $0 + $1.length }
        let thresholds = StarThresholds.calibrated(finishDistance: estimatedDist, chapter: chapter)
        return CampaignLevel(
            number: number,
            chapter: chapter,
            seed: seed,
            hintKey: hintKey,
            hasGuideLine: hasGuideLine,
            starThresholds: thresholds
        )
    }

    /// Hand-crafted onboarding levels 1–10 teaching one driving mechanic per stage (~10–15s each),
    /// starting 5 lanes wide and progressively tapering to 4 lanes (and 3 lanes in late Lv 8–10).
    private static func onboardingBlueprint(level: Int, seed: DailySeed) -> TrackBlueprint {
        let lanes5 = TrackLaneMetrics.halfWidth(forLanes: 5)
        let lanes4 = TrackLaneMetrics.halfWidth(forLanes: 4)
        let lanes3 = TrackLaneMetrics.halfWidth(forLanes: 3)
        let segments: [TrackSegmentSpec]

        switch level {
        case 1:
            // Lv 1: Gentle steering straight + soft right/left bends (5 → 4 lanes)
            segments = [
                .init(kind: .straight, length: 320, halfWidth: lanes5),
                .init(kind: .gentleCurve, length: 360, angleDegrees: 42, halfWidth: lanes5),
                .init(kind: .gentleCurve, length: 340, angleDegrees: -42, halfWidth: lanes4),
                .init(kind: .straight, length: 220, halfWidth: lanes4),
            ]
        case 2:
            // Lv 2: Left & right sweeping bends (5 → 4 lanes)
            segments = [
                .init(kind: .straight, length: 200, halfWidth: lanes5),
                .init(kind: .gentleCurve, length: 340, angleDegrees: -60, halfWidth: lanes5),
                .init(kind: .straight, length: 180, halfWidth: lanes4),
                .init(kind: .gentleCurve, length: 340, angleDegrees: 65, halfWidth: lanes4),
                .init(kind: .straight, length: 220, halfWidth: lanes4),
            ]
        case 3:
            // Lv 3: Flowing S-curve rhythm (5 → 4 lanes)
            segments = [
                .init(kind: .straight, length: 180, halfWidth: lanes5),
                .init(kind: .sCurve, length: 520, angleDegrees: 58, halfWidth: lanes5),
                .init(kind: .sCurve, length: 520, angleDegrees: -60, halfWidth: lanes4),
                .init(kind: .straight, length: 200, halfWidth: lanes4),
            ]
        case 4:
            // Lv 4: First drift initiation into a sweeping corner (5 → 4 lanes)
            segments = [
                .init(kind: .straight, length: 180, halfWidth: lanes5),
                .init(kind: .gentleCurve, length: 320, angleDegrees: 85, halfWidth: lanes5),
                .init(kind: .straight, length: 160, halfWidth: lanes4),
                .init(kind: .gentleCurve, length: 320, angleDegrees: -90, halfWidth: lanes4),
                .init(kind: .gentleCurve, length: 260, angleDegrees: 50, halfWidth: lanes4),
                .init(kind: .straight, length: 180, halfWidth: lanes4),
            ]
        case 5:
            // Lv 5: Holding the golden sweet-spot drift arc + early Boost Pad introduction (5 → 4 lanes)
            segments = [
                .init(kind: .straight, length: 160, halfWidth: lanes5),
                .init(kind: .doubleApex, length: 440, angleDegrees: 105, halfWidth: lanes5),
                .init(kind: .straight, length: 180, halfWidth: lanes4, hasBoostPad: true),
                .init(kind: .doubleApex, length: 440, angleDegrees: -105, halfWidth: lanes4),
                .init(kind: .straight, length: 200, halfWidth: lanes4),
            ]
        case 6:
            // Lv 6: Clipping the inner Apex + first Water (WATER) surface grip zone (5 → 4 lanes)
            segments = [
                .init(kind: .straight, length: 160, halfWidth: lanes5),
                .init(kind: .gentleCurve, length: 280, angleDegrees: -95, halfWidth: lanes5),
                .init(kind: .straight, length: 150, halfWidth: lanes4),
                .init(kind: .gentleCurve, length: 280, angleDegrees: 115, halfWidth: lanes4, surface: .wet),
                .init(kind: .gentleCurve, length: 280, angleDegrees: -95, halfWidth: lanes4),
                .init(kind: .straight, length: 220, halfWidth: lanes4),
            ]
        case 7:
            // Lv 7: First sharp Hairpin + early Boost Pad taste on the mid straight (5 → 4 lanes)
            segments = [
                .init(kind: .straight, length: 180, halfWidth: lanes5),
                .init(kind: .hairpin180, length: 320, angleDegrees: 140, halfWidth: lanes5),
                .init(kind: .straight, length: 180, halfWidth: lanes4, hasBoostPad: true),
                .init(kind: .hairpin180, length: 320, angleDegrees: -155, halfWidth: lanes4),
                .init(kind: .gentleCurve, length: 240, angleDegrees: 65, halfWidth: lanes4),
                .init(kind: .straight, length: 180, halfWidth: lanes4),
            ]
        case 8:
            // Lv 8: Chained pendulum drift through S-curves & light wet chicane (5 → 4 → 3 lanes)
            segments = [
                .init(kind: .straight, length: 150, halfWidth: lanes5),
                .init(kind: .sCurve, length: 420, angleDegrees: 72, halfWidth: lanes4),
                .init(kind: .chicane, length: 360, angleDegrees: -68, halfWidth: lanes4, surface: .wet),
                .init(kind: .sCurve, length: 420, angleDegrees: 70, halfWidth: lanes3),
                .init(kind: .straight, length: 180, halfWidth: lanes3, hasBoostPad: true),
            ]
        case 9:
            // Lv 9: First Obstacle avoidance + charge Nitro & unleash across finish boost pad (5 → 4 → 3 lanes)
            segments = [
                .init(kind: .straight, length: 140, halfWidth: lanes5),
                .init(kind: .hairpin180, length: 300, angleDegrees: -135, halfWidth: lanes4),
                .init(kind: .hairpin180, length: 300, angleDegrees: 150, halfWidth: lanes4, obstacleSide: 1),
                .init(kind: .gentleCurve, length: 240, angleDegrees: -75, halfWidth: lanes3),
                .init(kind: .straight, length: 440, halfWidth: lanes3, hasBoostPad: true),
            ]
        default:
            // Lv 10: Chapter 1 Graduation Mini-Pass combining basics with light wet & finish boost (5 → 4 → 3 lanes)
            segments = [
                .init(kind: .straight, length: 150, halfWidth: lanes5),
                .init(kind: .sCurve, length: 400, angleDegrees: 70, halfWidth: lanes4),
                .init(kind: .hairpin180, length: 300, angleDegrees: -145, halfWidth: lanes4),
                .init(kind: .doubleApex, length: 380, angleDegrees: 130, halfWidth: lanes3, surface: .wet),
                .init(kind: .chicane, length: 320, angleDegrees: -65, halfWidth: lanes3),
                .init(kind: .straight, length: 240, halfWidth: lanes3, hasBoostPad: true),
            ]
        }

        return TrackBlueprint(seed: seed, defaultHalfWidth: lanes4, segments: segments)
    }

    /// Deterministic chapter-templated tracks for Levels 11–50 with progressive length,
    /// chapter + in-track lane narrowing, corner complexity, and surface/boost/obstacle hooks.
    private static func chapterBlueprint(level: Int, seed: DailySeed) -> TrackBlueprint {
        var rng = SplitMix64(seed: UInt64(bitPattern: Int64(seed.rawValue)) ^ 0x43414D504149474E)
        let chapter = CampaignChapter.chapter(for: level)
        let tierIndex = (level - 1) % 10 // 0...9 within chapter

        let laneStages: [Int]
        let segmentCount: Int
        switch chapter {
        case .academy:
            laneStages = [5, 4]; segmentCount = 6
        case .canyon:
            laneStages = [5, 4, 3]
            segmentCount = 7 + (tierIndex >= 5 ? 1 : 0)
        case .monsoon:
            laneStages = [4, 3]
            segmentCount = 8 + (tierIndex >= 4 ? 1 : 0)
        case .gorge:
            laneStages = [4, 3, 2]
            segmentCount = 9 + (tierIndex >= 5 ? 1 : 0)
        case .summit:
            laneStages = [3, 2]
            segmentCount = 10 + (tierIndex >= 5 ? 1 : 0)
        }

        let startWidth = TrackLaneMetrics.halfWidth(forLanes: laneStages.first ?? 3)
        let endWidth = TrackLaneMetrics.halfWidth(forLanes: laneStages.last ?? 2)
        let defaultWidth = TrackLaneMetrics.halfWidth(forLanes: laneStages[laneStages.count / 2])

        var segments: [TrackSegmentSpec] = []
        segments.reserveCapacity(segmentCount + 2)
        segments.append(.init(kind: .straight, length: 140, halfWidth: startWidth))

        var turnSign: Double = rng.nextUnit() < 0.5 ? 1.0 : -1.0
        for idx in 0..<segmentCount {
            let stageIndex = min(laneStages.count - 1, Int((Double(idx) / Double(max(1, segmentCount))) * Double(laneStages.count)))
            let segLanes = laneStages[stageIndex]
            let segBaseWidth = TrackLaneMetrics.halfWidth(forLanes: segLanes)
            let chokeWidth = TrackLaneMetrics.halfWidth(forLanes: max(TrackLaneMetrics.minLanes, segLanes - 1))

            let roll = rng.nextUnit()
            let kind: TrackSegmentKind
            let length: Double
            let angle: Double
            var hw = segBaseWidth

            switch chapter {
            case .academy, .canyon:
                if roll < 0.25 {
                    kind = .sCurve; length = rng.nextRange(340, 420); angle = turnSign * rng.nextRange(65, 85)
                } else if roll < 0.50 {
                    kind = .hairpin180; length = rng.nextRange(270, 320); angle = turnSign * rng.nextRange(130, 155)
                } else if roll < 0.72 {
                    kind = .doubleApex; length = rng.nextRange(340, 410); angle = turnSign * rng.nextRange(100, 130)
                } else if roll < 0.88 {
                    kind = .chicane; length = rng.nextRange(280, 340); angle = turnSign * rng.nextRange(60, 78)
                } else {
                    kind = .straight; length = rng.nextRange(220, 300); angle = 0
                }

            case .monsoon:
                if roll < 0.30 {
                    kind = .hairpin180; length = rng.nextRange(250, 300); angle = turnSign * rng.nextRange(135, 165)
                } else if roll < 0.58 {
                    kind = .doubleApex; length = rng.nextRange(330, 400); angle = turnSign * rng.nextRange(110, 140)
                } else if roll < 0.80 {
                    kind = .chicane; length = rng.nextRange(260, 320); angle = turnSign * rng.nextRange(68, 86)
                } else if roll < 0.92 {
                    kind = .chokePoint; length = rng.nextRange(210, 260); angle = 0; hw = chokeWidth
                } else {
                    kind = .sCurve; length = rng.nextRange(320, 380); angle = turnSign * rng.nextRange(75, 92)
                }

            case .gorge:
                if roll < 0.38 {
                    kind = .hairpin180; length = rng.nextRange(235, 285); angle = turnSign * rng.nextRange(145, 175)
                } else if roll < 0.62 {
                    kind = .chicane; length = rng.nextRange(240, 295); angle = turnSign * rng.nextRange(74, 92)
                } else if roll < 0.80 {
                    kind = .chokePoint; length = rng.nextRange(200, 250); angle = 0; hw = chokeWidth
                } else {
                    kind = .doubleApex; length = rng.nextRange(310, 370); angle = turnSign * rng.nextRange(120, 150)
                }

            case .summit:
                if roll < 0.44 {
                    kind = .hairpin180; length = rng.nextRange(225, 275); angle = turnSign * rng.nextRange(150, 180)
                } else if roll < 0.70 {
                    kind = .chicane; length = rng.nextRange(230, 280); angle = turnSign * rng.nextRange(78, 96)
                } else if roll < 0.86 {
                    kind = .doubleApex; length = rng.nextRange(300, 360); angle = turnSign * rng.nextRange(125, 155)
                } else {
                    kind = .chokePoint; length = rng.nextRange(190, 240); angle = 0; hw = chokeWidth
                }
            }

            // Progressive chapter mechanics (Phase 2):
            // Ch 2 (Canyon): Boost pads on straights/exits
            // Ch 3 (Monsoon): Wet & gravel grip zones + boost pads
            // Ch 4 (Gorge): Road barriers/obstacles + gravel + boost pads
            // Ch 5 (Summit): Ice low-grip zones + obstacles + boost pads
            var segSurface: SurfaceType = .asphalt
            var segBoostPad = false
            var segObstacleSide = 0

            switch chapter {
            case .academy:
                break
            case .canyon:
                segBoostPad = (idx % 3 == 1) || kind == .straight
                if kind != .chokePoint && kind != .straight && (idx % 4 == 2) {
                    segObstacleSide = (idx % 2 == 0) ? 1 : -1
                }
            case .monsoon:
                segBoostPad = (idx % 3 == 2)
                if idx % 3 == 0 {
                    segSurface = .wet
                } else if tierIndex >= 5 && idx % 4 == 1 {
                    segSurface = .gravel
                }
            case .gorge:
                segBoostPad = (idx % 4 == 2)
                if idx % 3 == 1 {
                    segSurface = .gravel
                }
                if kind != .chokePoint && (idx % 3 == 0) {
                    segObstacleSide = (idx % 2 == 0) ? 1 : -1
                }
            case .summit:
                segBoostPad = (idx % 4 == 1)
                if idx % 2 == 0 {
                    segSurface = .ice
                } else if idx % 3 == 1 {
                    segSurface = .wet
                }
                if kind != .chokePoint && (idx % 3 == 2) {
                    segObstacleSide = (idx % 2 == 0) ? -1 : 1
                }
            }

            segments.append(TrackSegmentSpec(
                kind: kind,
                length: length,
                angleDegrees: angle,
                halfWidth: hw,
                surface: segSurface,
                hasBoostPad: segBoostPad,
                obstacleSide: segObstacleSide
            ))

            if kind != .straight && kind != .chokePoint {
                turnSign = -turnSign
            } else if idx % 2 == 0 {
                turnSign = -turnSign
            }
        }

        // Clean finish sprint straight at the final narrowed lane width.
        segments.append(.init(kind: .straight, length: 200, halfWidth: endWidth))

        return TrackBlueprint(seed: seed, defaultHalfWidth: defaultWidth, segments: segments)
    }
}
