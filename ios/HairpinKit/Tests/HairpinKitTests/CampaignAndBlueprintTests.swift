import Foundation
import Testing
@testable import HairpinKit

@Suite("Campaign 50 Levels & Segment Blueprint Tests")
struct CampaignAndBlueprintTests {
    @Test("All 50 campaign levels generate valid, finite, deterministic tracks")
    func all50LevelsGenerateCleanly() {
        #expect(CampaignCatalog.allLevels.count == 50)
        for level in CampaignCatalog.allLevels {
            let trackA = CampaignCatalog.generateTrack(for: level.number)
            let trackB = CampaignCatalog.generateTrack(for: level.number)
            #expect(trackA == trackB)
            #expect(trackA.points.count >= 60)
            #expect(trackA.finishDistance > 500)
            #expect(trackA.finishDistance < trackA.totalLength)
            #expect(level.starThresholds.threeStar < level.starThresholds.twoStar)
            #expect(level.starThresholds.twoStar < level.starThresholds.oneStar)
            for pt in trackA.points {
                #expect(pt.position.x.isFinite && pt.position.y.isFinite)
                #expect(pt.halfWidth >= 20.0 && pt.halfWidth <= 50.0)
            }
        }
    }

    @Test("Levels 1-10 carry onboarding hints; Boost Pad from Lv 5, Water from Lv 6, Obstacles from Lv 9")
    func onboardingLevelsHaveHintsAndPacing() {
        for n in 1...10 {
            let level = CampaignCatalog.level(n)
            #expect(level.chapter == .academy)
            #expect(level.hintKey == "campaign_hint_\(n)")
            let track = CampaignCatalog.generateTrack(for: n)
            if n < 9 {
                #expect(track.obstacles.isEmpty)
            } else if n == 9 {
                #expect(!track.obstacles.isEmpty)
            }
            if n < 6 {
                #expect(track.points.allSatisfy { $0.surface == .asphalt })
            } else if n != 7 && n != 9 {
                #expect(track.points.contains { $0.surface == .wet })
            }
            if n < 5 || n == 6 {
                #expect(track.boostPads.isEmpty)
            } else {
                #expect(!track.boostPads.isEmpty)
            }
        }
        #expect(CampaignCatalog.generateTrack(for: 8).points.contains { $0.surface == .wet })
        #expect(CampaignCatalog.generateTrack(for: 10).points.contains { $0.surface == .wet })
        #expect(CampaignCatalog.level(11).hintKey == nil)
    }

    @Test("Time Trial RunEngine finishes when crossing finish line and awards stars")
    func timeTrialFinishesAtFinishLine() {
        let level = CampaignCatalog.level(1)
        let track = CampaignCatalog.generateTrack(for: 1)
        var engine = RunEngine(
            track: track,
            mode: .crown,
            runMode: .timeTrial,
            starThresholds: level.starThresholds
        )

        var steps = 0
        while !engine.isFinished && steps < 4000 {
            let q = engine.lastQuery
            let targetHeading = q.tangent.angle
            let err = Math2D.normalizeAngle(targetHeading - engine.car.carHeading)
            let steer = Math2D.clamp(err * 1.4 - q.lateralOffset * 0.015, min: -1, max: 1)
            engine.step(input: SteeringFrame(steering: steer), dt: 1.0 / 60.0)
            steps += 1
        }

        #expect(engine.isFinished)
        #expect(engine.elapsedTime > 2.0)
        let summary = engine.makeSummary()
        #expect(summary.runMode == .timeTrial)
        #expect(summary.starsEarned >= 1 && summary.starsEarned <= 3)
    }

    @Test("CampaignProgress records completions, unlocks next level, and merges Watch + Remote times")
    func campaignProgressRecordAndMerge() {
        var watchProgress = CampaignProgress()
        let out1 = watchProgress.recordCompletion(
            levelNumber: 1,
            elapsedTime: 12.5,
            trace: [],
            isRemote: false,
            now: 100
        )
        #expect(out1.isNewBestTime)
        #expect(out1.unlockedNext)
        #expect(watchProgress.highestUnlockedLevel == 2)
        #expect(watchProgress.records[1]?.watchBestTime == 12.5)
        #expect(watchProgress.records[1]?.remoteBestTime == nil)

        var phoneProgress = CampaignProgress()
        phoneProgress.recordCompletion(
            levelNumber: 1,
            elapsedTime: 11.2,
            trace: [],
            isRemote: true,
            now: 120
        )

        let merged = watchProgress.merging(incoming: phoneProgress)
        #expect(merged.highestUnlockedLevel == 2)
        #expect(merged.records[1]?.watchBestTime == 12.5)
        #expect(merged.records[1]?.remoteBestTime == 11.2)
        #expect(merged.records[1]?.overallBestTime == 11.2)
    }

    @Test("TrackSlot resolves campaign IDs cleanly")
    func trackSlotResolvesCampaignIDs() {
        let slot = TrackSlot.from(slotID: "campaign-25")
        #expect(slot == .campaign(25))
        #expect(slot?.shortTag == "L25")
        #expect(slot?.runMode == .timeTrial)
    }
}
