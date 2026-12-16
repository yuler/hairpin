import Foundation
import Testing
@testable import HairpinKit

@Suite("Phone Control Core & Per-InputSource PB Tests")
struct PhoneControlCoreTests {

    // MARK: - Touch Steering Filter

    @Test("TouchSteeringFilter accumulates steering while held and auto-centers on release")
    func touchFilterHoldAndReleaseDamping() {
        var filter = TouchSteeringFilter()
        let dt = 1.0 / 60.0

        var lastFrame = SteeringFrame(steering: 0)
        for _ in 0..<12 {
            lastFrame = filter.update(leftPressed: false, rightPressed: true, dt: dt)
        }
        #expect(lastFrame.steering > 0.35)
        #expect(lastFrame.flickImpulse == 0)
        #expect(!lastFrame.handbrake)

        // Continue holding to reach full lock (+1.0).
        for _ in 0..<30 {
            lastFrame = filter.update(leftPressed: false, rightPressed: true, dt: dt)
        }
        #expect(lastFrame.steering == 1.0)

        // Release and verify exponential auto-centering back to 0.
        let peakSteering = lastFrame.steering
        let firstRelease = filter.update(leftPressed: false, rightPressed: false, dt: dt)
        #expect(firstRelease.steering < peakSteering)
        #expect(firstRelease.flickImpulse == 0) // Held > 150ms, so no flick.

        var settled = firstRelease
        for _ in 0..<90 {
            settled = filter.update(leftPressed: false, rightPressed: false, dt: dt)
        }
        #expect(settled.steering == 0)
    }

    @Test("TouchSteeringFilter scales accumulation rate by phone touch sensitivity")
    func touchFilterSensitivityScaling() {
        var calm = TouchSteeringFilter(sensitivityScale: 0.6)
        var sharp = TouchSteeringFilter(sensitivityScale: 1.6)
        let dt = 1.0 / 60.0

        var calmFrame = SteeringFrame(steering: 0)
        var sharpFrame = SteeringFrame(steering: 0)
        for _ in 0..<10 {
            calmFrame = calm.update(leftPressed: true, rightPressed: false, dt: dt)
            sharpFrame = sharp.update(leftPressed: true, rightPressed: false, dt: dt)
        }
        #expect(sharpFrame.steering < calmFrame.steering) // Both negative (left), sharp is deeper.
    }

    @Test("TouchSteeringFilter detects short-tap (< 150ms) flicks left and right")
    func touchFilterShortTapFlick() {
        var filter = TouchSteeringFilter()
        let dt = 1.0 / 60.0

        // Short left tap (~67ms = 4 frames).
        for _ in 0..<4 {
            let f = filter.update(leftPressed: true, rightPressed: false, dt: dt)
            #expect(f.flickImpulse == 0)
        }
        let leftFlickFrame = filter.update(leftPressed: false, rightPressed: false, dt: dt)
        #expect(leftFlickFrame.flickImpulse == -1.0)

        // Next idle frame has no flick.
        let afterLeft = filter.update(leftPressed: false, rightPressed: false, dt: dt)
        #expect(afterLeft.flickImpulse == 0)

        // Short right tap (~83ms = 5 frames).
        for _ in 0..<5 {
            _ = filter.update(leftPressed: false, rightPressed: true, dt: dt)
        }
        let rightFlickFrame = filter.update(leftPressed: false, rightPressed: false, dt: dt)
        #expect(rightFlickFrame.flickImpulse == 1.0)
    }

    @Test("TouchSteeringFilter dual-hold triggers handbrake and releasing one side resumes steering cleanly")
    func touchFilterDualHoldHandbrakeAndRecovery() {
        var filter = TouchSteeringFilter()
        let dt = 1.0 / 60.0

        // Start turning right briefly, then engage dual-hold handbrake.
        _ = filter.update(leftPressed: false, rightPressed: true, dt: dt)
        let hb1 = filter.update(leftPressed: true, rightPressed: true, dt: dt, nitroBoost: true)
        #expect(hb1.handbrake)
        #expect(hb1.nitroBoost)
        #expect(hb1.flickImpulse == 0)

        // Release right side while keeping left held -> handbrake off, no spurious flick, steers left.
        let resumeLeft1 = filter.update(leftPressed: true, rightPressed: false, dt: dt)
        #expect(!resumeLeft1.handbrake)
        #expect(resumeLeft1.flickImpulse == 0)

        var resumeLeft = resumeLeft1
        for _ in 0..<12 {
            resumeLeft = filter.update(leftPressed: true, rightPressed: false, dt: dt)
        }
        #expect(resumeLeft.steering < -0.3)

        // Releasing left after dual-hold also emits no spurious flick.
        let released = filter.update(leftPressed: false, rightPressed: false, dt: dt)
        #expect(released.flickImpulse == 0)

        filter.reset()
        #expect(filter.steering == 0)
    }

    // MARK: - Landscape Tilt Steering Filter

    @Test("LandscapeTiltSteeringFilter calibrates neutral pose and clamps at +/-25 degrees")
    func tiltFilterCalibrationAndClamping() {
        var filter = LandscapeTiltSteeringFilter()
        let dt = 1.0 / 60.0

        // Progressive calibration around +8 degrees.
        let baseRad = Math2D.degreesToRadians(8.0)
        for _ in 0..<45 {
            _ = filter.updateCalibration(tiltRadians: baseRad, dt: dt)
        }
        #expect(filter.isCalibrated)
        #expect(filter.calibrationProgress == 1.0)
        #expect(abs(filter.neutralTilt - baseRad) < 1e-6)

        // Within deadzone -> 0 steering.
        let deadzoneFrame = filter.update(
            tiltRadians: Math2D.degreesToRadians(9.5),
            dt: dt
        )
        #expect(deadzoneFrame.steering == 0)

        // +25 deg from neutral (33 deg total) -> full right lock (+1.0).
        let fullRight = filter.update(
            tiltRadians: Math2D.degreesToRadians(33.0),
            dt: dt
        )
        #expect(abs(fullRight.steering - 1.0) < 1e-6)

        // Past +25 deg -> clamped strictly to +1.0.
        let overRight = filter.update(
            tiltRadians: Math2D.degreesToRadians(40.0),
            dt: dt
        )
        #expect(overRight.steering == 1.0)

        // -35 deg from neutral (-27 deg total) -> clamped to full left lock (-1.0).
        let fullLeft = filter.update(
            tiltRadians: Math2D.degreesToRadians(-27.0),
            dt: dt
        )
        #expect(fullLeft.steering == -1.0)
    }

    @Test("LandscapeTiltSteeringFilter detects angular velocity flicks and passes through handbrake")
    func tiltFilterFlickAndHandbrake() {
        var filter = LandscapeTiltSteeringFilter(maxTiltDegrees: 25.0)
        filter.lockNeutral(tiltRadians: 0)
        let dt = 1.0 / 60.0

        // Gentle move (0 -> 1 deg in 1/60s = 60 deg/s < 120 deg/s) -> no flick.
        let gentle = filter.update(
            tiltRadians: Math2D.degreesToRadians(1.0),
            dt: dt,
            handbrake: true,
            nitroBoost: true
        )
        #expect(gentle.flickImpulse == 0)
        #expect(gentle.handbrake)
        #expect(gentle.nitroBoost)

        // Sharp right flick (1 -> 5 deg in 1/60s = 240 deg/s >= 120 deg/s) -> +1.0 flick.
        let rightFlick = filter.update(
            tiltRadians: Math2D.degreesToRadians(5.0),
            dt: dt,
            handbrake: false
        )
        #expect(rightFlick.flickImpulse == 1.0)
        #expect(!rightFlick.handbrake)

        // Sharp left flick (5 -> 0 deg in 1/60s = -300 deg/s) -> -1.0 flick.
        let leftFlick = filter.update(
            tiltRadians: Math2D.degreesToRadians(0.0),
            dt: dt
        )
        #expect(leftFlick.flickImpulse == -1.0)
    }

    // MARK: - Phone Control Preferences

    @Test("Phone control preferences round-trip cleanly and decode legacy JSON with defaults")
    func phoneControlPreferencesCodableAndLegacy() throws {
        // Legacy JSON with none of the new phone control fields.
        let legacyJSON = """
        {
          "theme": "dark",
          "language": "en",
          "controlMode": "crown",
          "crownSensitivityScale": 1.2,
          "rollMaxDegrees": 26.0,
          "updatedAt": 55
        }
        """.data(using: .utf8)!

        let decodedLegacy = try JSONDecoder().decode(HairpinPreferences.self, from: legacyJSON)
        #expect(decodedLegacy.phoneControlMode == .touch)
        #expect(decodedLegacy.phoneTouchSensitivityScale == 1.0)
        #expect(decodedLegacy.phoneTiltMaxDegrees == 25.0)
        #expect(decodedLegacy.showTouchZoneHints == true)
        #expect(decodedLegacy.phoneHapticsEnabled == true)
        #expect(decodedLegacy.updatedAt == 55)

        // Full round-trip with customized phone settings.
        let custom = HairpinPreferences(
            phoneControlMode: .tilt,
            phoneTouchSensitivityScale: 1.4,
            phoneTiltMaxDegrees: 21.0,
            showTouchZoneHints: false,
            phoneHapticsEnabled: false,
            updatedAt: 99
        )
        let encoded = try JSONEncoder().encode(custom)
        let decoded = try JSONDecoder().decode(HairpinPreferences.self, from: encoded)
        #expect(decoded == custom)

        // Sensitivity stepping & progress helpers.
        #expect(HairpinPreferences.steppedPhoneTouchSensitivity(from: 1.0, by: 1) == 1.2)
        #expect(HairpinPreferences.steppedPhoneTouchSensitivity(from: 1.6, by: 1) == 1.6)
        #expect(HairpinPreferences.steppedPhoneTiltMaxDegrees(from: 25.0, by: 1) == 21.0)
        #expect(HairpinPreferences.steppedPhoneTiltMaxDegrees(from: 25.0, by: -1) == 29.0)
        #expect(HairpinPreferences(phoneTouchSensitivityScale: 0.6).phoneTouchSensitivityProgress == 0.0)
        #expect(HairpinPreferences(phoneTouchSensitivityScale: 1.6).phoneTouchSensitivityProgress == 1.0)
        #expect(HairpinPreferences(phoneTiltMaxDegrees: 33.0).phoneTiltSensitivityProgress == 0.0)
        #expect(HairpinPreferences(phoneTiltMaxDegrees: 25.0).phoneTiltSensitivityProgress == 0.5)
        #expect(HairpinPreferences(phoneTiltMaxDegrees: 17.0).phoneTiltSensitivityProgress == 1.0)
    }

    // MARK: - Per-InputSource PB Storage & Legacy Migration

    @Test("PersonalBestStore maintains independent PBs for every InputSource and merges cleanly")
    func personalBestStoreSplitByInputSource() throws {
        var storeA = PersonalBestStore()
        let trace = [TraceSample(x: 0.2, y: 0.5, isApex: true)]

        let isTouchBest = storeA.recordScore(slotID: "stage.s1", source: .phoneTouch, score: 1500, trace: trace, updatedAt: 10)
        let isTiltBest = storeA.recordScore(slotID: "stage.s1", source: .phoneTilt, score: 1200, trace: trace, updatedAt: 11)
        let isRemoteBest = storeA.recordScore(slotID: "stage.s1", source: .watchRemote, score: 1800, trace: trace, updatedAt: 12)
        let isCrownBest = storeA.recordScore(slotID: "stage.s1", source: .watchCrown, score: 2100, trace: trace, updatedAt: 13)
        let isRollBest = storeA.recordScore(slotID: "stage.s1", source: .watchRoll, score: 1950, trace: trace, updatedAt: 14)
        #expect(isTouchBest)
        #expect(isTiltBest)
        #expect(isRemoteBest)
        #expect(isCrownBest)
        #expect(isRollBest)

        // Lower score on phoneTouch does NOT overwrite phoneTouch PB, even though higher scores exist on other sources.
        let lowerTouch = storeA.recordScore(slotID: "stage.s1", source: .phoneTouch, score: 1400, trace: trace, updatedAt: 15)
        #expect(!lowerTouch)
        // Higher score on phoneTilt DOES update phoneTilt PB independently.
        let higherTilt = storeA.recordScore(slotID: "stage.s1", source: .phoneTilt, score: 1650, trace: trace, updatedAt: 16)
        #expect(higherTilt)

        #expect(storeA.record(for: "stage.s1", source: .phoneTouch)?.bestScore == 1500)
        #expect(storeA.record(for: "stage.s1", source: .phoneTilt)?.bestScore == 1650)
        #expect(storeA.record(for: "stage.s1", source: .watchRemote)?.bestScore == 1800)
        #expect(storeA.record(for: "stage.s1", source: .watchCrown)?.bestScore == 2100)
        #expect(storeA.record(for: "stage.s1", source: .watchRoll)?.bestScore == 1950)
        #expect(storeA.allRecords(for: "stage.s1").count == 5)
        #expect(storeA.highestRecord(for: "stage.s1")?.inputSource == .watchCrown)

        var storeB = PersonalBestStore()
        storeB.recordScore(slotID: "stage.s1", source: .phoneTouch, score: 2200, trace: trace, updatedAt: 20)
        storeB.recordScore(slotID: "stage.s1", source: .watchCrown, score: 1100, trace: trace, updatedAt: 20)

        let merged = storeA.merging(incoming: storeB)
        #expect(merged.record(for: "stage.s1", source: .phoneTouch)?.bestScore == 2200)
        #expect(merged.record(for: "stage.s1", source: .watchCrown)?.bestScore == 2100)
        #expect(merged.record(for: "stage.s1", source: .phoneTilt)?.bestScore == 1650)

        let encoded = try JSONEncoder().encode(merged)
        let decoded = try JSONDecoder().decode(PersonalBestStore.self, from: encoded)
        #expect(decoded == merged)
    }

    @Test("Legacy flat SyncedBestRecord and CompanionSyncPayload JSON migrate cleanly to per-source storage")
    func legacyPersonalBestMigration() throws {
        // Legacy flat `[slotID: SyncedBestRecord]` without `inputSource` field.
        let legacyFlatJSON = """
        {
          "daily-20261215": {
            "slotID": "daily-20261215",
            "bestScore": 3450,
            "bestTrace": [{"x": 0.1, "y": 0.2, "isApex": false}],
            "updatedAt": 100
          }
        }
        """.data(using: .utf8)!

        let migratedStore = try JSONDecoder().decode(PersonalBestStore.self, from: legacyFlatJSON)
        let rec = migratedStore.record(for: "daily-20261215", source: .watchCrown)
        #expect(rec?.bestScore == 3450)
        #expect(rec?.inputSource == .watchCrown)
        #expect(migratedStore.record(for: "daily-20261215", source: .phoneTouch) == nil)

        // Legacy CompanionSyncPayload without `personalBests` key.
        let legacyPayloadJSON = """
        {
          "preferences": { "theme": "dark", "language": "system", "controlMode": "crown", "updatedAt": 1 },
          "bestRecords": {
            "stage.s1": {
              "slotID": "stage.s1",
              "bestScore": 2500,
              "bestTrace": [],
              "updatedAt": 50
            }
          }
        }
        """.data(using: .utf8)!

        let decodedPayload = try JSONDecoder().decode(CompanionSyncPayload.self, from: legacyPayloadJSON)
        #expect(decodedPayload.personalBests.record(for: "stage.s1", source: .watchCrown)?.bestScore == 2500)
        #expect(decodedPayload.personalBests.record(for: "stage.s1", source: .phoneTilt) == nil)
    }

    @Test("CampaignProgress splits best times per InputSource and migrates legacy watch/remote records")
    func campaignPerInputSourceAndLegacyMigration() throws {
        var progress = CampaignProgress()
        let touchOut = progress.recordCompletion(levelNumber: 1, elapsedTime: 14.2, trace: [], inputSource: .phoneTouch, now: 10)
        let tiltOut = progress.recordCompletion(levelNumber: 1, elapsedTime: 13.5, trace: [], inputSource: .phoneTilt, now: 11)
        let crownOut = progress.recordCompletion(levelNumber: 1, elapsedTime: 15.0, trace: [], inputSource: .watchCrown, now: 12)
        let rollOut = progress.recordCompletion(levelNumber: 1, elapsedTime: 14.8, trace: [], inputSource: .watchRoll, now: 13)
        let remoteOut = progress.recordCompletion(levelNumber: 1, elapsedTime: 13.9, trace: [], inputSource: .watchRemote, now: 14)

        #expect(touchOut.isNewBestTime)
        #expect(tiltOut.isNewBestTime)
        #expect(crownOut.isNewBestTime)
        #expect(rollOut.isNewBestTime)
        #expect(remoteOut.isNewBestTime)

        // Slower phoneTouch run is NOT a new PB even though it is faster than watchCrown.
        let slowerTouch = progress.recordCompletion(levelNumber: 1, elapsedTime: 14.5, trace: [], inputSource: .phoneTouch, now: 15)
        #expect(!slowerTouch.isNewBestTime)

        let record = progress.records[1]
        #expect(record?.bestTime(for: .phoneTouch) == 14.2)
        #expect(record?.bestTime(for: .phoneTilt) == 13.5)
        #expect(record?.bestTime(for: .watchCrown) == 15.0)
        #expect(record?.bestTime(for: .watchRoll) == 14.8)
        #expect(record?.bestTime(for: .watchRemote) == 13.9)
        #expect(record?.overallBestTime == 13.5)

        // Legacy CampaignLevelRecord JSON without `bestTimesBySource`.
        let legacyRecordJSON = """
        {
          "levelNumber": 3,
          "bestStars": 2,
          "watchBestTime": 18.4,
          "remoteBestTime": 17.1,
          "bestTrace": [],
          "updatedAt": 88
        }
        """.data(using: .utf8)!

        let decodedLegacy = try JSONDecoder().decode(CampaignLevelRecord.self, from: legacyRecordJSON)
        #expect(decodedLegacy.bestTime(for: .watchCrown) == 18.4)
        #expect(decodedLegacy.bestTime(for: .watchRemote) == 17.1)
        #expect(decodedLegacy.bestTime(for: .phoneTouch) == nil)
        #expect(decodedLegacy.overallBestTime == 17.1)
    }

    @Test("RunEngine and RunSummary propagate inputSource and decode legacy RunSummary JSON")
    func runSummaryInputSourceAndLegacyDecode() throws {
        let track = DailyTouge.generate(seed: DailySeed(year: 2026, month: 12, day: 16))
        let engine = RunEngine(track: track, mode: .crown, inputSource: .phoneTouch)
        let summary = engine.makeSummary()
        #expect(summary.inputSource == .phoneTouch)

        let encoded = try JSONEncoder().encode(summary)
        let decoded = try JSONDecoder().decode(RunSummary.self, from: encoded)
        #expect(decoded.inputSource == .phoneTouch)

        // Legacy RunSummary JSON without `inputSource` infers from `mode`.
        let legacySummaryJSON = """
        {
          "seed": { "rawValue": 20261216 },
          "score": 1200,
          "maxCombo": 3,
          "maxSlipDegrees": 45,
          "apexCount": 2,
          "wallTapCount": 1,
          "mode": "roll",
          "trace": []
        }
        """.data(using: .utf8)!

        let decodedLegacy = try JSONDecoder().decode(RunSummary.self, from: legacySummaryJSON)
        #expect(decodedLegacy.inputSource == .watchRoll)
    }
}
