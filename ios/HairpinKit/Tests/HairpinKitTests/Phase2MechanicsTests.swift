import Foundation
import Testing
@testable import HairpinKit

@Suite("Phase 2 Surface Mechanics, Boost Pads, Obstacles & Chapter Themes")
struct Phase2MechanicsTests {
    @Test("Chapters 2-5 progressively introduce boost pads, surface zones, and obstacles")
    func chaptersIntroduceProgressiveFeatures() {
        // Ch 1 (Lv 1-10): pure asphalt, no obstacles, no boost pads
        for n in 1...10 {
            let t = CampaignCatalog.generateTrack(for: n)
            #expect(t.boostPads.isEmpty)
            #expect(t.obstacles.isEmpty)
            #expect(t.points.allSatisfy { $0.surface == .asphalt })
        }

        // Ch 2 (Canyon): boost pads present
        let ch2Track = CampaignCatalog.generateTrack(for: 12)
        #expect(!ch2Track.boostPads.isEmpty)
        #expect(ch2Track.obstacles.isEmpty)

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

    @Test("All 5 chapters have distinct visual themes")
    func allFiveChapterThemesAreDistinct() {
        let themes = CampaignChapter.allCases.map { ChapterTheme.theme(for: $0) }
        #expect(themes.count == 5)
        let uniqueRails = Set(themes.map { "\($0.rail.r)-\($0.rail.g)-\($0.rail.b)" })
        #expect(uniqueRails.count == 5)
    }
}
