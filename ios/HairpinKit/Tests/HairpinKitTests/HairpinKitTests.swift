import Foundation
import Testing
@testable import HairpinKit

@Suite("HairpinKit Core Simulation Tests")
struct HairpinKitTests {
    @Test("Daily seed formatting and deterministic track generation")
    func dailySeedStability() {
        let seedA = DailySeed(year: 2026, month: 12, day: 15)
        let seedB = DailySeed(year: 2026, month: 1, day: 5)
        #expect(seedA.rawValue == 20261215)
        #expect(seedA.shortTag == "#1215")
        #expect(seedB.shortTag == "#0105")

        let track1 = DailyTouge.generate(seed: seedA)
        let track2 = DailyTouge.generate(seed: seedA)
        let trackOther = DailyTouge.generate(seed: seedB)

        #expect(track1 == track2)
        #expect(track1.points != trackOther.points)
        #expect(track1.totalLength > 2500.0)
        #expect(!track1.apexZones.isEmpty)
        #expect(track1.cornerWarnings.count == track1.apexZones.count)

        let mini = track1.normalizedMiniPoints(count: 48)
        #expect(mini.count == 48)
        for pt in mini {
            #expect(pt.x >= -1e-6 && pt.x <= 1.0 + 1e-6)
            #expect(pt.y >= -1e-6 && pt.y <= 1.0 + 1e-6)
        }
    }

    @Test("Simulation is strictly deterministic for identical inputs")
    func deterministicSimulation() {
        let track = DailyTouge.generate(seed: DailySeed(rawValue: 20261215))
        var engineA = RunEngine(track: track, mode: .crown)
        var engineB = RunEngine(track: track, mode: .crown)

        let dt = 1.0 / 60.0
        for frame in 0..<600 {
            let steer = (frame / 45) % 2 == 0 ? 0.7 : -0.7
            let flick = frame % 45 == 0 ? steer : 0.0
            let input = SteeringFrame(steering: steer, flickImpulse: flick, handbrake: frame % 90 == 0)
            let cueA = engineA.step(input: input, dt: dt)
            let cueB = engineB.step(input: input, dt: dt)
            #expect(cueA == cueB)
        }

        #expect(engineA.car == engineB.car)
        #expect(engineA.score == engineB.score)
        #expect(engineA.makeSummary() == engineB.makeSummary())
    }

    @Test("Slip-angle sweet-spot assist and >70 deg spin-out recovery")
    func slipAngleSweetSpotAndSpinOut() {
        let track = DailyTouge.generate(seed: DailySeed(rawValue: 20261215))
        let start = track.points[0]
        let heading = start.tangent.angle

        // Sweet-spot state at 35 degrees slip angle.
        var sweetCar = CarState(
            position: start.position,
            carHeading: heading + Math2D.degreesToRadians(35.0),
            velocityAngle: heading,
            slipAngle: Math2D.degreesToRadians(35.0),
            grip: 0.40,
            speed: 100.0
        )
        let sweetStep = DriftPhysics.step(
            state: &sweetCar,
            input: SteeringFrame(steering: 0.45),
            dt: 1.0 / 60.0,
            track: track
        )
        #expect(sweetStep.isDrifting)
        #expect(sweetStep.isInSweetSpot)
        #expect(!sweetStep.didSpinOut)

        // Spin-out state beyond 70 degrees recovers smoothly without crashing.
        var spinCar = CarState(
            position: start.position,
            carHeading: heading + Math2D.degreesToRadians(78.0),
            velocityAngle: heading,
            slipAngle: Math2D.degreesToRadians(78.0),
            grip: 0.28,
            speed: 110.0
        )
        let spinStep = DriftPhysics.step(
            state: &spinCar,
            input: SteeringFrame(steering: 1.0, flickImpulse: 1.0, handbrake: true),
            dt: 1.0 / 60.0,
            track: track
        )
        #expect(spinStep.didSpinOut)
        #expect(spinCar.absSlipDegrees < 70.0)
        #expect(spinCar.speed >= DriftPhysicsConfig.default.minSpeed)
    }

    @Test("Forgiving wall hit resets combo without ending the 30s run")
    func forgivingWallHitResetsCombo() {
        let track = DailyTouge.generate(seed: DailySeed(rawValue: 20261215))
        var engine = RunEngine(track: track, mode: .crown)

        // Steer hard right continuously to guarantee a wall collision.
        var hitObserved = false
        let dt = 1.0 / 60.0
        for _ in 0..<240 {
            let cue = engine.step(input: SteeringFrame(steering: 1.0, flickImpulse: 0), dt: dt)
            if cue == .wallHit || engine.wallAlertTimer > 0 {
                hitObserved = true
                #expect(engine.combo == 1)
                #expect(!engine.isFinished)
                #expect(abs(engine.lastQuery.lateralOffset) <= engine.lastQuery.halfWidth)
                break
            }
        }
        #expect(hitObserved)
        #expect(!engine.isFinished)
    }

    @Test("Crown steering filter auto-centers smoothly and detects flick-to-drift")
    func crownAutoCenterAndFlick() {
        var filter = CrownSteeringFilter()

        // Quick flick right.
        let flickFrame = filter.update(crownDelta: 1.2, dt: 1.0 / 60.0)
        #expect(flickFrame.steering > 0)
        #expect(flickFrame.flickImpulse == 1.0)

        // Clamp at +1.0 under sustained rotation.
        for _ in 0..<20 {
            _ = filter.update(crownDelta: 1.0, dt: 1.0 / 60.0)
        }
        #expect(filter.steering == 1.0)

        // Release Crown -> decays back toward 0.
        for _ in 0..<120 {
            _ = filter.update(crownDelta: 0.0, dt: 1.0 / 60.0)
        }
        #expect(abs(filter.steering) < 0.01)
    }

    @Test("Roll steering filter calibrates neutral pose and clamps at +/-25 degrees")
    func rollCalibrationAndClamping() {
        var filter = RollSteeringFilter(maxRollDegrees: 25.0, deadzoneDegrees: 2.0, calibrationHoldDuration: 1.0)
        let neutralRad = Math2D.degreesToRadians(18.0)

        // Hold steady around 18 deg until calibrated.
        let dt = 0.1
        for _ in 0..<12 {
            _ = filter.updateCalibration(rollRadians: neutralRad, dt: dt)
        }
        #expect(filter.isCalibrated)
        #expect(abs(filter.neutralRoll - neutralRad) < 0.01)

        // Within deadzone -> 0 steering.
        let centerFrame = filter.update(rollRadians: neutralRad + Math2D.degreesToRadians(1.0), dt: 1.0 / 60.0)
        #expect(centerFrame.steering == 0)

        // Beyond +25 deg -> clamped to +1.0.
        let rightLock = filter.update(rollRadians: neutralRad + Math2D.degreesToRadians(40.0), dt: 1.0 / 60.0)
        #expect(rightLock.steering == 1.0)

        // Beyond -25 deg -> clamped to -1.0 and triggers left flick due to high angular velocity.
        let leftLock = filter.update(rollRadians: neutralRad - Math2D.degreesToRadians(35.0), dt: 1.0 / 60.0)
        #expect(leftLock.steering == -1.0)
        #expect(leftLock.flickImpulse == -1.0)
    }

    @Test("Haptic planner throttles to 80-120ms and prioritizes wallHit > apexKiss > driftStart > slideTexture")
    func hapticThrottlingAndPriority() {
        var planner = HapticPlanner(minInterval: 0.10)

        // Multiple cues queued in the same window -> only highest priority emits.
        planner.enqueue(.slideTexture)
        planner.enqueue(.driftStart)
        planner.enqueue(.apexKiss)
        #expect(planner.flush(at: 0.0) == .apexKiss)

        // Within throttle window (< 0.10s) -> suppressed, but priority upgrades are retained.
        planner.enqueue(.slideTexture)
        planner.enqueue(.wallHit)
        #expect(planner.flush(at: 0.05) == nil)
        #expect(planner.flush(at: 0.09) == nil)

        // Once 0.10s has elapsed -> highest priority cue flushes.
        #expect(planner.flush(at: 0.10) == .wallHit)
        #expect(planner.flush(at: 0.25) == nil)
    }

    @Test("Full 30-second run finishes cleanly after inertia rollout and produces RunSummary")
    func fullThirtySecondRun() {
        let track = DailyTouge.generate(seed: DailySeed(rawValue: 20261215), durationSeconds: 30.0)
        var engine = RunEngine(track: track, mode: .roll, scoreAttackDuration: 30.0)

        let dt = 1.0 / 60.0
        for _ in 0..<1805 {
            engine.step(input: SteeringFrame(steering: 0), dt: dt)
        }
        #expect(engine.isCrossingFinish)
        #expect(!engine.isFinished)

        for _ in 0..<100 {
            engine.step(input: SteeringFrame(steering: 0), dt: dt)
        }

        #expect(engine.isFinished)
        #expect(engine.remainingTime == 0)
        let summary = engine.makeSummary()
        #expect(summary.seed == track.seed)
        #expect(summary.mode == .roll)
        #expect(!summary.trace.isEmpty)
    }

    @Test("Curated stages generate distinct deterministic tracks with expected width progression")
    func curatedStagesProgressionAndDeterminism() {
        let seed = DailySeed(year: 2026, month: 12, day: 15)
        let defaultDaily = DailyTouge.generate(seed: seed)
        let explicitDaily = DailyTouge.generate(seed: seed, profile: .dailyStandard)
        #expect(defaultDaily == explicitDaily)

        let slots = TrackSlot.allSlots(for: Date(timeIntervalSince1970: 1_797_312_000))
        #expect(slots.count == 1 + CuratedStage.allCases.count)
        #expect(slots[0].isDaily)
        #expect(Set(slots.map(\.id)).count == slots.count)

        let generated = CuratedStage.allCases.map { stage -> (CuratedStage, DailyTouge) in
            let first = TrackSlot.curated(stage).generateTrack()
            let second = DailyTouge.generate(seed: stage.seed, profile: stage.profile)
            #expect(first == second)
            #expect(first.totalLength > 2500.0)
            #expect(!first.apexZones.isEmpty)
            #expect(first.cornerWarnings.count == first.apexZones.count)
            return (stage, first)
        }

        let widths = Dictionary(uniqueKeysWithValues: generated.map { ($0.0, $0.1.halfWidth) })
        #expect(widths[.warmupFlow]! > widths[.classicTouge]!)
        #expect(widths[.classicTouge]! > widths[.hairpinRush]!)
        #expect(widths[.hairpinRush]! > widths[.razorGorge]!)

        // Every curated stage should produce unique track geometry and run cleanly for 30s.
        for i in 0..<generated.count {
            for j in (i + 1)..<generated.count {
                #expect(generated[i].1.points != generated[j].1.points)
            }
            var engine = RunEngine(track: generated[i].1, mode: .crown, scoreAttackDuration: 30.0, finishRolloutDuration: 0)
            for _ in 0..<1805 {
                engine.step(input: SteeringFrame(steering: 0), dt: 1.0 / 60.0)
            }
            #expect(engine.isFinished)
            #expect(!engine.makeSummary().trace.isEmpty)
        }
    }

    @Test("SplitMix64.nextUnit produces finite values in [0, 1) across 32-bit and 64-bit platforms")
    func splitMix64UnitRange() {
        var rng = SplitMix64(seed: 20261215)
        for _ in 0..<1_000 {
            let u = rng.nextUnit()
            #expect(u.isFinite)
            #expect(u >= 0.0 && u < 1.0)
        }
    }
}
