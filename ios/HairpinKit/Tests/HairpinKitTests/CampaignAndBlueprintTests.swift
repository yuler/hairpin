import Foundation
import Testing
@testable import HairpinKit

@Suite("Campaign 100 Levels & Segment Blueprint Tests")
struct CampaignAndBlueprintTests {
    @Test("All 100 campaign levels generate valid, finite, deterministic tracks")
    func all100LevelsGenerateCleanly() {
        #expect(CampaignCatalog.allLevels.count == 100)
        for level in CampaignCatalog.allLevels {
            let trackA = CampaignCatalog.generateTrack(for: level.number)
            let trackB = CampaignCatalog.generateTrack(for: level.number)
            #expect(trackA == trackB)
            #expect(trackA.points.count >= 60)
            #expect(trackA.startDistance >= 200)
            #expect(trackA.finishDistance > 4000)
            #expect(trackA.finishDistance < trackA.totalLength)
            #expect(level.starThresholds.threeStar < level.starThresholds.twoStar)
            #expect(level.starThresholds.twoStar < level.starThresholds.oneStar)
            for pt in trackA.points {
                #expect(pt.position.x.isFinite && pt.position.y.isFinite)
                #expect(pt.halfWidth >= 24.0 && pt.halfWidth <= 64.0)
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
        while !engine.isFinished && steps < 6000 {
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

    @Test("Lane metrics model widens default road ~19% and narrows dynamically across modes")
    func dynamicLaneWidthsAndNarrowing() {
        #expect(TrackLaneMetrics.halfWidth(forLanes: 2) == 26.0)
        #expect(TrackLaneMetrics.halfWidth(forLanes: 3) == 38.0)
        #expect(TrackLaneMetrics.halfWidth(forLanes: 4) == 50.0)
        #expect(TrackLaneMetrics.halfWidth(forLanes: 5) == 62.0)
        #expect(DailyTouge.defaultHalfWidth == 38.0)

        #expect(TrackLaneMetrics.dividerOffsets(forLanes: 2) == [0.0])
        #expect(TrackLaneMetrics.dividerOffsets(forLanes: 3) == [-12.0, 12.0])
        #expect(TrackLaneMetrics.dividerOffsets(forLanes: 4) == [-24.0, 0.0, 24.0])
        #expect(TrackLaneMetrics.dividerOffsets(forLanes: 5) == [-36.0, -12.0, 12.0, 36.0])

        #expect(TrackLaneMetrics.cameraZoomFactor(forHalfWidth: 50.0) == 1.0)
        #expect(abs(TrackLaneMetrics.cameraZoomFactor(forHalfWidth: 62.0) - 0.95) < 1e-6)

        // Daily Touge starts at 4 lanes and narrows down to 2 lanes by the end.
        let daily = DailyTouge.generate(seed: DailySeed(rawValue: 20261217))
        #expect(daily.points.first!.halfWidth > daily.points.last!.halfWidth)
        #expect(daily.points.first!.halfWidth >= 48.0)
        #expect(daily.points.last!.halfWidth <= 28.0)

        // Campaign progression narrows both within each level and across chapters.
        let lv1 = CampaignCatalog.generateTrack(for: 1)
        let lv15 = CampaignCatalog.generateTrack(for: 15)
        let lv35 = CampaignCatalog.generateTrack(for: 35)
        let lv45 = CampaignCatalog.generateTrack(for: 45)
        #expect(lv1.points.first!.halfWidth > lv1.points.last!.halfWidth)
        #expect(lv15.points.first!.halfWidth > lv15.points.last!.halfWidth)
        #expect(lv35.points.first!.halfWidth > lv35.points.last!.halfWidth)
        #expect(lv45.points.first!.halfWidth > lv45.points.last!.halfWidth)
        #expect(lv1.points.first!.halfWidth > lv45.points.first!.halfWidth)
        #expect(lv1.points.last!.halfWidth > lv45.points.last!.halfWidth)
    }
}
