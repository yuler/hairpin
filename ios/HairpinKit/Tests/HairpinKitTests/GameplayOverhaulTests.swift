import Foundation
import Testing
@testable import HairpinKit

@Suite("Gameplay Overhaul: 100 Levels, 10 Drift Routes, Rollout, Obstacles & Handbrake")
struct GameplayOverhaulTests {
    @Test("Drift Score Attack exposes 10 routes (1 Daily + 9 Curated) and scales track length for 1-5 min")
    func tenDriftRoutesAndDurationScaling() {
        let slots = TrackSlot.scoreAttackSlots(for: Date(timeIntervalSince1970: 1_797_312_000))
        #expect(slots.count == 10)
        #expect(slots[0].isDaily)
        #expect(CuratedStage.allCases.count == 9)

        let oneMin = slots[0].generateTrack(durationSeconds: 60.0)
        let threeMin = slots[0].generateTrack(durationSeconds: 180.0)
        let fiveMin = slots[0].generateTrack(durationSeconds: 300.0)

        #expect(oneMin.startDistance >= 200.0)
        #expect(threeMin.totalLength > oneMin.totalLength * 2.2)
        #expect(fiveMin.totalLength > threeMin.totalLength * 1.4)
        #expect(fiveMin.totalLength > 34_000.0)

        #expect(slots[0].scoreAttackStorageKey(durationMinutes: 1) != slots[0].scoreAttackStorageKey(durationMinutes: 3))
        #expect(slots[0].scoreAttackStorageKey(durationMinutes: 99) == slots[0].scoreAttackStorageKey(durationMinutes: 5))
    }

    @Test("Campaign scales from ~1 min in early levels to ~5 min by Level 100 across 10 chapters")
    func campaignHundredLevelDurationCurve() {
        #expect(CampaignCatalog.totalLevels == 100)
        #expect(CampaignChapter.allCases.count == 10)

        let lv1 = CampaignCatalog.generateTrack(for: 1)
        let lv50 = CampaignCatalog.generateTrack(for: 50)
        let lv100 = CampaignCatalog.generateTrack(for: 100)

        #expect(lv1.startDistance >= 200.0)
        #expect(lv1.finishDistance >= 4_500.0)
        #expect(lv50.finishDistance > lv1.finishDistance * 2.5)
        #expect(lv100.finishDistance >= 33_000.0)
        #expect(CampaignCatalog.level(100).chapter == .zenith)
    }

    @Test("Daily and Campaign runs spawn at startDistance with visible rear road behind the car")
    func rearRoadVisibleAtSpawn() {
        let daily = DailyTouge.generate(seed: DailySeed(rawValue: 20261219), durationSeconds: 60.0)
        let dailyEngine = RunEngine(track: daily, mode: .crown, scoreAttackDuration: 60.0)
        #expect(dailyEngine.lastQuery.distanceAlongTrack >= 200.0)
        #expect(dailyEngine.car.trackSegmentIndex >= 15)
        #expect(dailyEngine.lastQuery.progress < 0.01)

        let camp = CampaignCatalog.generateTrack(for: 1)
        let campEngine = RunEngine(track: camp, mode: .crown, runMode: .timeTrial)
        #expect(campEngine.lastQuery.distanceAlongTrack >= 200.0)
        #expect(campEngine.car.trackSegmentIndex >= 15)
        #expect(campEngine.lastQuery.progress < 0.01)
    }

    @Test("Finish-line rollout locks score/time immediately while car coasts forward smoothly")
    func finishLineInertiaRollout() {
        let step = 10.0
        var points: [TrackPoint] = []
        for idx in 0...140 {
            let d = Double(idx) * step
            points.append(TrackPoint(
                position: Vec2(x: 0, y: -d),
                tangent: Vec2(x: 0, y: -1),
                normal: Vec2(x: 1, y: 0),
                distance: d,
                curvature: 0,
                halfWidth: 40.0
            ))
        }
        let track = DailyTouge(
            seed: DailySeed(rawValue: 12345),
            halfWidth: 40.0,
            points: points,
            startDistance: 200.0,
            finishDistance: 600.0,
            apexZones: [],
            cornerWarnings: []
        )
        var engine = RunEngine(track: track, mode: .crown, runMode: .timeTrial)
        let dt = 1.0 / 60.0

        while !engine.isCrossingFinish && !engine.isFinished {
            engine.step(input: SteeringFrame(steering: 0), dt: dt)
        }

        #expect(engine.isCrossingFinish)
        #expect(!engine.isFinished)
        let lockedTime = engine.elapsedTime
        let crossDistance = engine.lastQuery.distanceAlongTrack
        let crossSpeed = engine.car.speed

        for _ in 0..<90 {
            engine.step(input: SteeringFrame(steering: 0), dt: dt)
        }

        #expect(engine.isFinished)
        #expect(!engine.isCrossingFinish)
        #expect(engine.elapsedTime == lockedTime)
        #expect(engine.lastQuery.distanceAlongTrack > crossDistance + 40.0)
        #expect(engine.car.speed < crossSpeed)
        #expect(engine.makeSummary().elapsedTime == lockedTime)
    }

    @Test("Obstacle collision deflects into open lane and never traps the car")
    func obstacleDeflectionNeverSticks() {
        let step = 10.0
        var points: [TrackPoint] = []
        for idx in 0...100 {
            let d = Double(idx) * step
            points.append(TrackPoint(
                position: Vec2(x: 0, y: -d),
                tangent: Vec2(x: 0, y: -1),
                normal: Vec2(x: 1, y: 0),
                distance: d,
                curvature: 0,
                halfWidth: 36.0
            ))
        }
        let obs = TrackObstacle(
            id: 0,
            distance: 360.0,
            lateralOffset: 16.0,
            radius: 6.5,
            position: Vec2(x: 16.0, y: -360.0)
        )
        let track = DailyTouge(
            seed: DailySeed(rawValue: 777),
            halfWidth: 36.0,
            points: points,
            startDistance: 200.0,
            finishDistance: 900.0,
            apexZones: [],
            cornerWarnings: [],
            obstacles: [obs]
        )
        var engine = RunEngine(
            track: track,
            mode: .crown,
            runMode: .timeTrial,
            initialLateralOffset: 16.0
        )

        for _ in 0..<240 {
            engine.step(input: SteeringFrame(steering: 0), dt: 1.0 / 60.0)
        }

        // Car must cleanly pass well beyond the obstacle at distance 360 without getting stuck.
        #expect(engine.lastQuery.distanceAlongTrack > 500.0)
    }

    @Test("Handbrake cuts auto-throttle to brake hard and auto-throttle resumes cleanly on release")
    func handbrakeCutsAutoThrottle() {
        let track = DailyTouge.generate(seed: DailySeed(rawValue: 20261219), durationSeconds: 60.0)
        var state = CarState(
            position: track.sample(atDistance: track.startDistance).position,
            carHeading: -Double.pi / 2.0,
            velocityAngle: -Double.pi / 2.0,
            speed: 120.0,
            trackSegmentIndex: 20
        )

        // Holding handbrake for 0.8s should decelerate decisively below standard minSpeed (54).
        for _ in 0..<48 {
            _ = DriftPhysics.step(
                state: &state,
                input: SteeringFrame(steering: 0, handbrake: true),
                dt: 1.0 / 60.0,
                track: track
            )
        }
        #expect(state.speed < 40.0)
        #expect(state.speed >= DriftPhysicsConfig.default.handbrakeMinSpeed - 0.1)

        let brakedSpeed = state.speed
        // Releasing handbrake re-engages auto-throttle immediately.
        for _ in 0..<48 {
            _ = DriftPhysics.step(
                state: &state,
                input: SteeringFrame(steering: 0, handbrake: false),
                dt: 1.0 / 60.0,
                track: track
            )
        }
        #expect(state.speed > brakedSpeed + 35.0)
    }

    @Test("Preferences default to 3 min Score Attack and sync payload uses v2 context key")
    func preferencesDurationAndV2SyncKey() {
        let prefs = HairpinPreferences()
        #expect(prefs.scoreAttackDurationMinutes == 3)
        #expect(prefs.scoreAttackDurationSeconds == 180.0)
        #expect(HairpinPreferences.clampedScoreAttackDurationMinutes(0) == 1)
        #expect(HairpinPreferences.clampedScoreAttackDurationMinutes(8) == 5)
        #expect(CompanionSyncPayload.contextKey == "hairpin.sync.payload.v2")
    }
}
