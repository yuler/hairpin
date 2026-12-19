import Foundation

/// Ten progressive 10-level chapters forming the 100-level Campaign (~45s → 5 min).
public enum CampaignChapter: Int, CaseIterable, Codable, Equatable, Hashable, Sendable, Identifiable {
    case academy = 1   // Lv 1–10: Onboarding & rhythm mastery (45–60s)
    case canyon = 2    // Lv 11–20: Flowing speed & boost pads (65–85s)
    case monsoon = 3   // Lv 21–30: Technical double-apex & wet/gravel grip (85–110s)
    case gorge = 4     // Lv 31–40: Narrow choke points, obstacles & hairpins (110–135s)
    case summit = 5    // Lv 41–50: Ice switchbacks & technical exits (135–165s)
    case volcano = 6   // Lv 51–60: High-tempo chicanes, gravel & boost chains (165–195s)
    case glacier = 7   // Lv 61–70: Extended ice & wet pendulum switchbacks (195–225s)
    case eclipse = 8   // Lv 71–80: Narrow 3→2 canyon with obstacles & choke points (225–255s)
    case tempest = 9   // Lv 81–90: Mixed storm surfaces & rapid hairpin clusters (255–280s)
    case zenith = 10   // Lv 91–100: Ultimate 5-minute endurance mountain pass (280–310s)

    public var id: Int { rawValue }

    public var levelRange: ClosedRange<Int> {
        let start = (rawValue - 1) * 10 + 1
        return start...(start + 9)
    }

    public var titleKey: String {
        "chapter_\(rawValue)_title"
    }

    public var badgeTag: String {
        "CH\(rawValue)"
    }

    public static func chapter(for levelNumber: Int) -> CampaignChapter {
        let clamped = max(1, min(CampaignCatalog.totalLevels, levelNumber))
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
        case .canyon: 100.0
        case .monsoon: 104.0
        case .gorge: 108.0
        case .summit: 111.0
        case .volcano: 113.0
        case .glacier: 114.0
        case .eclipse: 115.0
        case .tempest: 116.0
        case .zenith: 118.0
        }
        let silverSpeed = goldSpeed * 0.86
        let bronzeSpeed = goldSpeed * 0.72

        let t3 = ((finishDistance / goldSpeed) * 10.0).rounded() / 10.0
        let t2 = ((finishDistance / silverSpeed) * 10.0).rounded() / 10.0
        let t1 = ((finishDistance / bronzeSpeed) * 10.0).rounded() / 10.0
        return StarThresholds(threeStar: max(5.0, t3), twoStar: max(t3 + 2.0, t2), oneStar: max(t2 + 3.0, t1))
    }
}

/// Metadata for a single Campaign level (1...100).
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

/// Deterministic 100-level Campaign catalog with extended onboarding (Lv 1–10, ~45–60s)
/// and 9 progressive mountain chapters (Lv 11–100, scaling smoothly from ~1 min to ~5 min).
public enum CampaignCatalog {
    public static let totalLevels: Int = 100

    /// All 100 campaign levels in ascending order (`1...100`).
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

    /// Extended onboarding levels 1–10 (~45–60s each, ~4,800–6,400u) teaching one core mechanic per level
    /// with repeated rhythmic sections so players genuinely master each skill before moving on.
    private static func onboardingBlueprint(level: Int, seed: DailySeed) -> TrackBlueprint {
        var rng = SplitMix64(seed: UInt64(bitPattern: Int64(seed.rawValue)) ^ 0x4F4E424F415244)
        let lanes5 = TrackLaneMetrics.halfWidth(forLanes: 5)
        let lanes4 = TrackLaneMetrics.halfWidth(forLanes: 4)
        let lanes3 = TrackLaneMetrics.halfWidth(forLanes: 3)

        let targetLength = 4_800.0 + Double(level - 1) * 180.0
        var segments: [TrackSegmentSpec] = [.init(kind: .straight, length: 220, halfWidth: lanes5)]
        var builtLength = 220.0
        var turnSign: Double = (level % 2 == 0) ? -1.0 : 1.0
        var idx = 0

        while builtLength < targetLength - 260.0 {
            let progress = builtLength / targetLength
            let hw: Double
            if level >= 8 {
                hw = progress < 0.35 ? lanes5 : (progress < 0.72 ? lanes4 : lanes3)
            } else {
                hw = progress < 0.45 ? lanes5 : lanes4
            }

            let spec: TrackSegmentSpec
            switch level {
            case 1:
                // Lv 1: Gentle steering bends & sweeping transitions
                let len = rng.nextRange(340, 420)
                let kind: TrackSegmentKind = (idx % 4 == 3) ? .straight : .gentleCurve
                let ang = kind == .straight ? 0 : turnSign * rng.nextRange(42, 62)
                spec = .init(kind: kind, length: len, angleDegrees: ang, halfWidth: hw)
            case 2:
                // Lv 2: Wider alternating curves
                let len = rng.nextRange(320, 400)
                let kind: TrackSegmentKind = (idx % 5 == 4) ? .straight : .gentleCurve
                let ang = kind == .straight ? 0 : turnSign * rng.nextRange(60, 82)
                spec = .init(kind: kind, length: len, angleDegrees: ang, halfWidth: hw)
            case 3:
                // Lv 3: Flowing S-curve rhythm
                let kind: TrackSegmentKind = (idx % 3 == 2) ? .gentleCurve : .sCurve
                let len = kind == .sCurve ? rng.nextRange(440, 540) : rng.nextRange(300, 360)
                let ang = turnSign * rng.nextRange(58, 76)
                spec = .init(kind: kind, length: len, angleDegrees: ang, halfWidth: hw)
            case 4:
                // Lv 4: Drift initiation into deeper sweeping corners
                let kind: TrackSegmentKind = (idx % 3 == 0) ? .sCurve : .gentleCurve
                let len = kind == .sCurve ? rng.nextRange(420, 500) : rng.nextRange(300, 360)
                let ang = turnSign * (kind == .sCurve ? rng.nextRange(65, 82) : rng.nextRange(82, 108))
                spec = .init(kind: kind, length: len, angleDegrees: ang, halfWidth: hw)
            case 5:
                // Lv 5: Double-apex drift arc + Boost Pad introduction
                let isStraight = (idx % 3 == 2)
                let kind: TrackSegmentKind = isStraight ? .straight : .doubleApex
                let len = isStraight ? rng.nextRange(240, 300) : rng.nextRange(380, 460)
                let ang = isStraight ? 0 : turnSign * rng.nextRange(98, 122)
                spec = .init(kind: kind, length: len, angleDegrees: ang, halfWidth: hw, hasBoostPad: isStraight)
            case 6:
                // Lv 6: Inner apex clipping + first Water (wet) surface zones
                let kind: TrackSegmentKind = (idx % 3 == 1) ? .doubleApex : .gentleCurve
                let len = rng.nextRange(300, 390)
                let ang = turnSign * rng.nextRange(88, 118)
                let surface: SurfaceType = (idx % 3 == 1) ? .wet : .asphalt
                spec = .init(kind: kind, length: len, angleDegrees: ang, halfWidth: hw, surface: surface)
            case 7:
                // Lv 7: Sharp 180° hairpins + exit boost pads
                let isStraight = (idx % 3 == 2)
                let kind: TrackSegmentKind = isStraight ? .straight : .hairpin180
                let len = isStraight ? rng.nextRange(220, 280) : rng.nextRange(290, 350)
                let ang = isStraight ? 0 : turnSign * rng.nextRange(132, 158)
                spec = .init(kind: kind, length: len, angleDegrees: ang, halfWidth: hw, hasBoostPad: isStraight)
            case 8:
                // Lv 8: Chained pendulum drift through S-curves & wet chicanes
                let kind: TrackSegmentKind = (idx % 2 == 0) ? .sCurve : .chicane
                let len = kind == .sCurve ? rng.nextRange(400, 480) : rng.nextRange(320, 390)
                let ang = turnSign * rng.nextRange(68, 86)
                let surface: SurfaceType = (kind == .chicane && idx % 4 == 1) ? .wet : .asphalt
                spec = .init(kind: kind, length: len, angleDegrees: ang, halfWidth: hw, surface: surface, hasBoostPad: idx % 5 == 4)
            case 9:
                // Lv 9: Obstacle avoidance + hairpin + nitro straight combos
                let kind: TrackSegmentKind = (idx % 3 == 0) ? .hairpin180 : ((idx % 3 == 1) ? .sCurve : .gentleCurve)
                let len = rng.nextRange(290, 400)
                let ang = turnSign * (kind == .hairpin180 ? rng.nextRange(135, 160) : rng.nextRange(70, 95))
                let obs = (idx % 4 == 2) ? (idx % 8 == 2 ? 1 : -1) : 0
                spec = .init(kind: kind, length: len, angleDegrees: ang, halfWidth: hw, hasBoostPad: idx % 4 == 3, obstacleSide: obs)
            default:
                // Lv 10: Chapter 1 Graduation Pass combining all basics
                let kinds: [TrackSegmentKind] = [.sCurve, .hairpin180, .doubleApex, .chicane]
                let kind = kinds[idx % kinds.count]
                let len = rng.nextRange(300, 410)
                let ang = turnSign * (kind == .hairpin180 ? rng.nextRange(135, 160) : rng.nextRange(72, 125))
                let surface: SurfaceType = (idx % 4 == 2) ? .wet : .asphalt
                let obs = (idx % 5 == 3) ? (turnSign > 0 ? 1 : -1) : 0
                spec = .init(kind: kind, length: len, angleDegrees: ang, halfWidth: hw, surface: surface, hasBoostPad: idx % 4 == 3, obstacleSide: obs)
            }

            segments.append(spec)
            builtLength += spec.length
            turnSign = -turnSign
            idx += 1
        }

        segments.append(.init(kind: .straight, length: 260, halfWidth: level >= 8 ? lanes3 : lanes4, hasBoostPad: level == 5 || level >= 7))
        return TrackBlueprint(seed: seed, defaultHalfWidth: lanes4, segments: segments)
    }

    /// Deterministic chapter-templated tracks for Levels 11–100 scaling smoothly in length
    /// (~6,800u / ~1 min at Lv 11 → ~34,500u / ~5 min at Lv 100) and corner/surface/obstacle complexity.
    private static func chapterBlueprint(level: Int, seed: DailySeed) -> TrackBlueprint {
        var rng = SplitMix64(seed: UInt64(bitPattern: Int64(seed.rawValue)) ^ 0x43414D504149474E)
        let chapter = CampaignChapter.chapter(for: level)
        let tierIndex = (level - 1) % 10 // 0...9 within chapter

        // Smooth length budget: Lv 11 ≈ 6,800u (~65s) → Lv 100 ≈ 34,800u (~300s / 5 min).
        let levelProgress = Double(level - 11) / Double(totalLevels - 11) // 0.0 ... 1.0
        let targetLength = 6_800.0 + levelProgress * 28_000.0

        let laneStages: [Int] = switch chapter {
        case .academy: [5, 4]
        case .canyon: [5, 4, 3]
        case .monsoon: [4, 3]
        case .gorge: [4, 3, 2]
        case .summit: [3, 2]
        case .volcano: [4, 3, 2]
        case .glacier: [3, 2]
        case .eclipse: [3, 2]
        case .tempest: [3, 2]
        case .zenith: [3, 2]
        }

        let startWidth = TrackLaneMetrics.halfWidth(forLanes: laneStages.first ?? 3)
        let endWidth = TrackLaneMetrics.halfWidth(forLanes: laneStages.last ?? 2)
        let defaultWidth = TrackLaneMetrics.halfWidth(forLanes: laneStages[laneStages.count / 2])

        var segments: [TrackSegmentSpec] = []
        segments.append(.init(kind: .straight, length: 180, halfWidth: startWidth))
        var builtLength = 180.0

        var turnSign: Double = rng.nextUnit() < 0.5 ? 1.0 : -1.0
        var idx = 0

        while builtLength < targetLength - 240.0 {
            let progress = min(0.999, builtLength / targetLength)
            let stageIndex = min(laneStages.count - 1, Int(progress * Double(laneStages.count)))
            let segLanes = laneStages[stageIndex]
            let segBaseWidth = TrackLaneMetrics.halfWidth(forLanes: segLanes)
            let chokeWidth = TrackLaneMetrics.halfWidth(forLanes: max(TrackLaneMetrics.minLanes, segLanes - 1))

            let (kind, length, angle, hw) = nextSegmentGeometry(
                chapter: chapter,
                turnSign: turnSign,
                segBaseWidth: segBaseWidth,
                chokeWidth: chokeWidth,
                rng: &rng
            )

            let (segSurface, segBoostPad, segObstacleSide) = nextSegmentMechanics(
                chapter: chapter,
                tierIndex: tierIndex,
                idx: idx,
                kind: kind
            )

            segments.append(TrackSegmentSpec(
                kind: kind,
                length: length,
                angleDegrees: angle,
                halfWidth: hw,
                surface: segSurface,
                hasBoostPad: segBoostPad,
                obstacleSide: segObstacleSide
            ))

            builtLength += length
            if kind != .straight && kind != .chokePoint {
                turnSign = -turnSign
            } else if idx % 2 == 0 {
                turnSign = -turnSign
            }
            idx += 1
        }

        segments.append(.init(kind: .straight, length: 240, halfWidth: endWidth))
        return TrackBlueprint(seed: seed, defaultHalfWidth: defaultWidth, segments: segments)
    }

    private static func nextSegmentGeometry(
        chapter: CampaignChapter,
        turnSign: Double,
        segBaseWidth: Double,
        chokeWidth: Double,
        rng: inout SplitMix64
    ) -> (TrackSegmentKind, Double, Double, Double) {
        let roll = rng.nextUnit()
        switch chapter {
        case .academy, .canyon:
            if roll < 0.25 {
                return (.sCurve, rng.nextRange(340, 420), turnSign * rng.nextRange(65, 85), segBaseWidth)
            } else if roll < 0.50 {
                return (.hairpin180, rng.nextRange(270, 320), turnSign * rng.nextRange(130, 155), segBaseWidth)
            } else if roll < 0.72 {
                return (.doubleApex, rng.nextRange(340, 410), turnSign * rng.nextRange(100, 130), segBaseWidth)
            } else if roll < 0.88 {
                return (.chicane, rng.nextRange(280, 340), turnSign * rng.nextRange(60, 78), segBaseWidth)
            } else {
                return (.straight, rng.nextRange(220, 300), 0, segBaseWidth)
            }

        case .monsoon:
            if roll < 0.30 {
                return (.hairpin180, rng.nextRange(250, 300), turnSign * rng.nextRange(135, 165), segBaseWidth)
            } else if roll < 0.58 {
                return (.doubleApex, rng.nextRange(330, 400), turnSign * rng.nextRange(110, 140), segBaseWidth)
            } else if roll < 0.80 {
                return (.chicane, rng.nextRange(260, 320), turnSign * rng.nextRange(68, 86), segBaseWidth)
            } else if roll < 0.92 {
                return (.chokePoint, rng.nextRange(210, 260), 0, chokeWidth)
            } else {
                return (.sCurve, rng.nextRange(320, 380), turnSign * rng.nextRange(75, 92), segBaseWidth)
            }

        case .gorge, .volcano:
            if roll < 0.36 {
                return (.hairpin180, rng.nextRange(235, 285), turnSign * rng.nextRange(145, 175), segBaseWidth)
            } else if roll < 0.64 {
                return (.chicane, rng.nextRange(240, 295), turnSign * rng.nextRange(74, 94), segBaseWidth)
            } else if roll < 0.82 {
                return (.chokePoint, rng.nextRange(200, 250), 0, chokeWidth)
            } else {
                return (.doubleApex, rng.nextRange(310, 370), turnSign * rng.nextRange(120, 150), segBaseWidth)
            }

        case .summit, .glacier:
            if roll < 0.42 {
                return (.hairpin180, rng.nextRange(225, 275), turnSign * rng.nextRange(150, 180), segBaseWidth)
            } else if roll < 0.68 {
                return (.chicane, rng.nextRange(230, 280), turnSign * rng.nextRange(78, 96), segBaseWidth)
            } else if roll < 0.86 {
                return (.doubleApex, rng.nextRange(300, 360), turnSign * rng.nextRange(125, 155), segBaseWidth)
            } else {
                return (.chokePoint, rng.nextRange(190, 240), 0, chokeWidth)
            }

        case .eclipse, .tempest, .zenith:
            if roll < 0.46 {
                return (.hairpin180, rng.nextRange(215, 268), turnSign * rng.nextRange(155, 180), segBaseWidth)
            } else if roll < 0.72 {
                return (.chicane, rng.nextRange(220, 272), turnSign * rng.nextRange(82, 102), segBaseWidth)
            } else if roll < 0.88 {
                return (.doubleApex, rng.nextRange(290, 350), turnSign * rng.nextRange(130, 160), segBaseWidth)
            } else {
                return (.chokePoint, rng.nextRange(185, 235), 0, chokeWidth)
            }
        }
    }

    private static func nextSegmentMechanics(
        chapter: CampaignChapter,
        tierIndex: Int,
        idx: Int,
        kind: TrackSegmentKind
    ) -> (SurfaceType, Bool, Int) {
        var segSurface: SurfaceType = .asphalt
        var segBoostPad = false
        var segObstacleSide = 0

        switch chapter {
        case .academy:
            break
        case .canyon:
            segBoostPad = (idx % 4 == 1) || kind == .straight
            if kind != .chokePoint && kind != .straight && (idx % 6 == 3) {
                segObstacleSide = (idx % 2 == 0) ? 1 : -1
            }
        case .monsoon:
            segBoostPad = (idx % 4 == 2)
            if idx % 3 == 0 {
                segSurface = .wet
            } else if tierIndex >= 4 && idx % 5 == 1 {
                segSurface = .gravel
            }
        case .gorge:
            segBoostPad = (idx % 5 == 2)
            if idx % 3 == 1 {
                segSurface = .gravel
            }
            if kind != .chokePoint && (idx % 4 == 0) {
                segObstacleSide = (idx % 2 == 0) ? 1 : -1
            }
        case .summit:
            segBoostPad = (idx % 5 == 1)
            if idx % 3 == 0 {
                segSurface = .ice
            } else if idx % 4 == 1 {
                segSurface = .wet
            }
            if kind != .chokePoint && (idx % 5 == 2) {
                segObstacleSide = (idx % 2 == 0) ? -1 : 1
            }
        case .volcano:
            segBoostPad = (idx % 3 == 1)
            if idx % 3 == 0 {
                segSurface = .gravel
            }
            if kind != .chokePoint && (idx % 4 == 2) {
                segObstacleSide = (idx % 2 == 0) ? 1 : -1
            }
        case .glacier:
            segBoostPad = (idx % 5 == 2)
            if idx % 2 == 0 {
                segSurface = .ice
            } else if idx % 3 == 1 {
                segSurface = .wet
            }
        case .eclipse:
            segBoostPad = (idx % 4 == 3)
            if idx % 4 == 1 {
                segSurface = .gravel
            }
            if kind != .chokePoint && (idx % 3 == 0) {
                segObstacleSide = (idx % 2 == 0) ? -1 : 1
            }
        case .tempest:
            segBoostPad = (idx % 5 == 2)
            if idx % 4 == 0 {
                segSurface = .wet
            } else if idx % 4 == 1 {
                segSurface = .gravel
            } else if idx % 4 == 2 {
                segSurface = .ice
            }
            if kind != .chokePoint && (idx % 4 == 3) {
                segObstacleSide = (idx % 2 == 0) ? 1 : -1
            }
        case .zenith:
            segBoostPad = (idx % 4 == 1)
            if idx % 3 == 0 {
                segSurface = .ice
            } else if idx % 3 == 1 {
                segSurface = .wet
            } else if idx % 5 == 2 {
                segSurface = .gravel
            }
            if kind != .chokePoint && (idx % 3 == 2) {
                segObstacleSide = (idx % 2 == 0) ? -1 : 1
            }
        }

        return (segSurface, segBoostPad, segObstacleSide)
    }
}
