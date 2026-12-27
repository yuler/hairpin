import Foundation
import Testing
@testable import HairpinKit

@Suite("Phase 2 Surface Mechanics, Boost Pads, Obstacles & Chapter Themes")
struct Phase2MechanicsTests {
    @Test("Chapters progressively introduce boost pads, surface zones, and obstacles")
    func chaptersIntroduceProgressiveFeatures() {
        // Ch 1 (Lv 1-4): pure asphalt onboarding, no obstacles, no boost pads
        for n in 1...4 {
            let t = CampaignCatalog.generateTrack(for: n)
            #expect(t.boostPads.isEmpty)
            #expect(t.obstacles.isEmpty)
            #expect(t.points.allSatisfy { $0.surface == .asphalt })
        }
        // Ch 1 mid/late (Lv 5-10): early introduction of boost pads (Lv 5), water (Lv 6), and obstacles (Lv 9)
        #expect(!CampaignCatalog.generateTrack(for: 5).boostPads.isEmpty)
        #expect(CampaignCatalog.generateTrack(for: 6).points.contains { $0.surface == .wet })
        #expect(!CampaignCatalog.generateTrack(for: 9).obstacles.isEmpty)

        // Ch 2 (Canyon): boost pads and regular obstacles present
        let ch2Track = CampaignCatalog.generateTrack(for: 12)
        #expect(!ch2Track.boostPads.isEmpty)
        #expect(!ch2Track.obstacles.isEmpty)

        // Ch 3 (Monsoon): wet surface present
        let ch3Track = CampaignCatalog.generateTrack(for: 22)
        #expect(ch3Track.points.contains { $0.surface == .wet })

        // Ch 4 (Gorge): obstacles and gravel present
        let ch4Track = CampaignCatalog.generateTrack(for: 32)
        #expect(!ch4Track.obstacles.isEmpty)
        #expect(ch4Track.points.contains { $0.surface == .gravel })

        // Ch 5 (Summit): ice surface and obstacles present
        let ch5Track = CampaignCatalog.generateTrack(for: 45)
        #expect(ch5Track.points.contains { $0.surface == .ice })
        #expect(!ch5Track.obstacles.isEmpty)
    }

    @Test("Ice surface yields lower grip and wider slip angle than dry asphalt under identical steering")
    func iceHasLowerGripThanAsphalt() {
        let asphaltBP = TrackBlueprint(
            seed: DailySeed(rawValue: 999001),
            segments: [.init(kind: .straight, length: 400, surface: .asphalt)]
        )
        let iceBP = TrackBlueprint(
            seed: DailySeed(rawValue: 999002),
            segments: [.init(kind: .straight, length: 400, surface: .ice)]
        )
        let asphaltTrack = DailyTouge.generate(blueprint: asphaltBP)
        let iceTrack = DailyTouge.generate(blueprint: iceBP)

        var engineA = RunEngine(track: asphaltTrack, mode: .crown, runMode: .timeTrial)
        var engineI = RunEngine(track: iceTrack, mode: .crown, runMode: .timeTrial)

        // Advance onto the segment first (past 120u lead-in).
        for _ in 0..<80 {
            engineA.step(input: SteeringFrame(steering: 0), dt: 1.0 / 60.0)
            engineI.step(input: SteeringFrame(steering: 0), dt: 1.0 / 60.0)
        }
        // Apply identical steering turn.
        for _ in 0..<25 {
            engineA.step(input: SteeringFrame(steering: 0.75), dt: 1.0 / 60.0)
            engineI.step(input: SteeringFrame(steering: 0.75), dt: 1.0 / 60.0)
        }

        #expect(engineI.car.grip < engineA.car.grip)
    }

    @Test("Driving over a BoostPad triggers speed surge and awards bonus score")
    func boostPadTriggersSpeedSurge() {
        let bp = TrackBlueprint(
            seed: DailySeed(rawValue: 999003),
            segments: [.init(kind: .straight, length: 300, halfWidth: 36, surface: .asphalt, hasBoostPad: true)]
        )
        let track = DailyTouge.generate(blueprint: bp)
        #expect(!track.boostPads.isEmpty)

        var engine = RunEngine(track: track, mode: .crown, runMode: .timeTrial)
        var sawBoost = false
        for _ in 0..<260 {
            engine.step(input: SteeringFrame(steering: 0), dt: 1.0 / 60.0)
            if engine.isBoostPadActive {
                sawBoost = true
                break
            }
        }
        #expect(sawBoost)
        #expect(engine.score >= 200)
    }

    @Test("All 10 chapters have distinct visual themes including off-road backdrop")
    func allTenChapterThemesAreDistinct() {
        let themes = CampaignChapter.allCases.map { ChapterTheme.theme(for: $0) }
        #expect(themes.count == 10)
        let uniqueRails = Set(themes.map { "\($0.rail.r)-\($0.rail.g)-\($0.rail.b)" })
        let uniqueBackdrops = Set(themes.map { "\($0.background.r)-\($0.background.g)-\($0.background.b)" })
        #expect(uniqueRails.count == 10)
        #expect(uniqueBackdrops.count == 10)
    }

    @Test("Daily Touge rotates deterministic track mechanics by date seed and reports mechanic tags")
    func dailyTougeRotatesMechanicsByDate() {
        let seeds = (15...19).map { DailySeed(year: 2026, month: 12, day: $0) }
        var seenTags: Set<TrackMechanicTag> = []
        for seed in seeds {
            let track = DailyTouge.generate(seed: seed)
            #expect(!track.boostPads.isEmpty)
            #expect(track.points[0].surface == .asphalt)
            for tag in track.mechanicTags {
                seenTags.insert(tag)
            }
        }
        #expect(seenTags.contains(.boostPad))
        #expect(seenTags.contains(.wet))
        #expect(seenTags.contains(.gravel))
        #expect(seenTags.contains(.ice))
        #expect(seenTags.contains(.obstacle))

        // Campaign level mechanic tags match level pacing.
        #expect(CampaignCatalog.level(1).mechanicTags.isEmpty)
        #expect(CampaignCatalog.level(5).mechanicTags.contains(.boostPad))
        #expect(CampaignCatalog.level(6).mechanicTags.contains(.wet))
        #expect(CampaignCatalog.level(9).mechanicTags.contains(.obstacle))
        #expect(CampaignCatalog.level(45).mechanicTags.contains(.ice))

        // Curated stages S1 stays pure asphalt; S2-S4 include featured elements.
        #expect(TrackSlot.curated(.warmupFlow).generateTrack().mechanicTags.isEmpty)
        #expect(TrackSlot.curated(.classicTouge).generateTrack().mechanicTags.contains(.wet))
        #expect(TrackSlot.curated(.hairpinRush).generateTrack().mechanicTags.contains(.gravel))
        #expect(TrackSlot.curated(.razorGorge).generateTrack().mechanicTags.contains(.ice))

        // Surface HUD labels use unified full words.
        #expect(SurfaceType.wet.hudShortCode == "WATER")
        #expect(SurfaceType.wet.watchShortCode == "WATER")
        #expect(SurfaceType.gravel.watchShortCode == "GRAVEL")
    }
}
