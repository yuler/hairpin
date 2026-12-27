import Foundation
import Testing
@testable import HairpinKit

@Suite("PK Fixed Timestep, Dual-Car MatchEngine & Collision Tests")
struct MatchEngineTests {

    @Test("FixedTimestepAccumulator emits exact 60Hz ticks and exposes interpolation alpha")
    func fixedTimestepAccumulator() {
        #expect(FixedTimestep.simulationRateHz == 60)
        #expect(RunEngine.fixedSimulationRateHz == 60)
        #expect(RunEngine.fixedStepDt == 1.0 / 60.0)
        #expect(DriftPhysics.physicsVersion == FixedTimestep.physicsVersion)
        #expect(RunEngine.physicsVersion >= 1)

        var acc = FixedTimestepAccumulator()
        // Half a tick -> 0 steps, alpha ~ 0.5
        let stepsHalf = acc.accumulate(deltaTime: FixedTimestep.stepDt * 0.5)
        #expect(stepsHalf == 0)
        #expect(abs(acc.alpha - 0.5) < 1e-6)

        // Another 2.25 ticks -> total 2.75 ticks -> 2 steps, alpha ~ 0.75
        var emittedDts: [Double] = []
        let stepsTwo = acc.advance(deltaTime: FixedTimestep.stepDt * 2.25) { dt in
            emittedDts.append(dt)
        }
        #expect(stepsTwo == 2)
        #expect(emittedDts == [FixedTimestep.stepDt, FixedTimestep.stepDt])
        #expect(abs(acc.alpha - 0.75) < 1e-6)

        // Large hitch is clamped to maxFrameDt / maxStepsPerUpdate
        let hitchSteps = acc.accumulate(deltaTime: 2.0)
        #expect(hitchSteps <= acc.maxStepsPerUpdate)
        #expect(acc.alpha >= 0 && acc.alpha <= 1)

        acc.reset()
        #expect(acc.alpha == 0)
    }

    @Test("60Hz fixed-timestep MatchEngine is bit-identical across independent instances over 360 ticks")
    func fixedTimestepDeterminism() {
        let track = DailyTouge.generate(seed: DailySeed(rawValue: 20261216))
        var matchA = MatchEngine(track: track, winMode: .driftScore30s)
        var matchB = MatchEngine(track: track, winMode: .driftScore30s)

        // Verify side-by-side grid has no overlap on frame 0.
        #expect(CarCollisionSolver.solve(host: matchA.host.car, guest: matchA.guest.car) == nil)
        #expect(matchA.stateChecksum() == matchB.stateChecksum())

        for frame in 0..<360 {
            let hostSteer = (frame / 35) % 2 == 0 ? 0.65 : -0.60
            let guestSteer = (frame / 40) % 2 == 0 ? -0.55 : 0.70
            let hostInput = SteeringFrame(
                steering: hostSteer,
                flickImpulse: frame % 35 == 0 ? hostSteer : 0,
                handbrake: frame % 70 == 0
            )
            let guestInput = SteeringFrame(
                steering: guestSteer,
                flickImpulse: frame % 40 == 0 ? guestSteer : 0,
                handbrake: frame % 85 == 0
            )

            let eventsA = matchA.stepFixed(hostInput: hostInput, guestInput: guestInput)
            let eventsB = matchB.stepFixed(hostInput: hostInput, guestInput: guestInput)

            #expect(eventsA == eventsB)
            #expect(matchA.tick == UInt32(frame + 1))
            #expect(matchA.stateChecksum() == matchB.stateChecksum())
        }

        #expect(matchA.host.car == matchB.host.car)
        #expect(matchA.guest.car == matchB.guest.car)
        #expect(matchA.host.score == matchB.host.score)
        #expect(matchA.guest.score == matchB.guest.score)
        #expect(matchA.stateChecksum() == matchB.stateChecksum())
    }

    @Test("MatchSnapshot capture and restore replays ticks T..T+60 bit-identically")
    func snapshotRestoreDeterminism() {
        let track = DailyTouge.generate(seed: DailySeed(rawValue: 20261217))
        var original = MatchEngine(track: track, winMode: .driftScore30s)

        func inputsFor(frame: Int) -> (SteeringFrame, SteeringFrame) {
            let hSteer = sin(Double(frame) * 0.08) * 0.85
            let gSteer = cos(Double(frame) * 0.07) * 0.85
            let h = SteeringFrame(
                steering: hSteer,
                flickImpulse: frame % 45 == 0 ? (hSteer >= 0 ? 1 : -1) : 0,
                handbrake: frame % 60 < 4
            )
            let g = SteeringFrame(
                steering: gSteer,
                flickImpulse: frame % 50 == 0 ? (gSteer >= 0 ? 1 : -1) : 0,
                handbrake: frame % 75 < 3
            )
            return (h, g)
        }

        // Advance to tick T = 120 and capture snapshot.
        let snapshotTick = 120
        for frame in 0..<snapshotTick {
            let (h, g) = inputsFor(frame: frame)
            original.stepFixed(hostInput: h, guestInput: g)
        }
        let snapshot = original.makeSnapshot()
        let checksumAtT = original.stateChecksum()

        // Advance original from T..T+60 to get authoritative target state.
        for frame in snapshotTick..<(snapshotTick + 60) {
            let (h, g) = inputsFor(frame: frame)
            original.stepFixed(hostInput: h, guestInput: g)
        }
        let targetChecksum = original.stateChecksum()
        let targetHostCar = original.host.car
        let targetGuestCar = original.guest.car
        let targetHostScore = original.host.score
        let targetGuestScore = original.guest.score

        // Mutate a diverged branch (simulating mispredicted remote inputs), then rollback & replay.
        var rollbackEngine = original
        for _ in 0..<25 {
            rollbackEngine.stepFixed(
                hostInput: SteeringFrame(steering: 1.0, handbrake: true),
                guestInput: SteeringFrame(steering: -1.0, handbrake: true)
            )
        }
        #expect(rollbackEngine.stateChecksum() != targetChecksum)

        rollbackEngine.restore(from: snapshot)
        #expect(rollbackEngine.tick == UInt32(snapshotTick))
        #expect(rollbackEngine.stateChecksum() == checksumAtT)

        for frame in snapshotTick..<(snapshotTick + 60) {
            let (h, g) = inputsFor(frame: frame)
            rollbackEngine.stepFixed(hostInput: h, guestInput: g)
        }

        #expect(rollbackEngine.tick == original.tick)
        #expect(rollbackEngine.host.car == targetHostCar)
        #expect(rollbackEngine.guest.car == targetGuestCar)
        #expect(rollbackEngine.host.score == targetHostScore)
        #expect(rollbackEngine.guest.score == targetGuestScore)
        #expect(rollbackEngine.stateChecksum() == targetChecksum)
    }

    @Test("CarCollisionSolver resolves overlapping cars symmetrically")
    func symmetricCollisionSolver() {
        let heading = -Double.pi / 2.0 // pointing up (-Y)
        let host = CarState(
            position: Vec2(x: -5.0, y: 0.0),
            carHeading: heading,
            velocityAngle: heading + Math2D.degreesToRadians(18.0), // angled right toward guest
            slipAngle: Math2D.degreesToRadians(-18.0),
            grip: 0.6,
            speed: 100.0
        )
        let guest = CarState(
            position: Vec2(x: 5.0, y: 0.0),
            carHeading: heading,
            velocityAngle: heading - Math2D.degreesToRadians(18.0), // angled left toward host
            slipAngle: Math2D.degreesToRadians(18.0),
            grip: 0.6,
            speed: 100.0
        )

        let resolution = CarCollisionSolver.solve(host: host, guest: guest)
        #expect(resolution != nil)
        guard let res = resolution else { return }

        // Contact point is centered at (0, 0), normal points from host -> guest (+X).
        #expect(abs(res.event.contactPoint.x) < 1e-6)
        #expect(abs(res.event.contactPoint.y) < 1e-6)
        #expect(abs(res.event.normal.x - 1.0) < 1e-6)
        #expect(abs(res.event.normal.y) < 1e-6)
        #expect(res.event.impactSpeed > 0)

        // Symmetric separation: host pushed left (-X), guest pushed right (+X) equally.
        #expect(res.hostPosition.x < host.position.x)
        #expect(res.guestPosition.x > guest.position.x)
        #expect(abs((host.position.x - res.hostPosition.x) - (res.guestPosition.x - guest.position.x)) < 1e-6)

        // Post-separation distance exceeds 2 * halfWidth.
        let postDist = res.hostPosition.distance(to: res.guestPosition)
        #expect(postDist >= CarCollisionConfig.default.halfWidth * 2.0)

        // Symmetric speeds & opposite lateral velocity deflection.
        #expect(abs(res.hostSpeed - res.guestSpeed) < 1e-6)
        let hostVelX = cos(res.hostVelocityAngle) * res.hostSpeed
        let guestVelX = cos(res.guestVelocityAngle) * res.guestSpeed
        #expect(hostVelX < 0)
        #expect(guestVelX > 0)
        #expect(abs(hostVelX + guestVelX) < 1e-6)
    }

    @Test("Car-to-car collision in MatchEngine emits event, separates cars, and preserves active Combo")
    func collisionPreservesCombo() {
        let straightTrack = makeStraightTrack(length: 4000, finishDistance: 3600, halfWidth: 90.0)
        var match = MatchEngine(track: straightTrack, winMode: .driftScore30s, startLateralOffset: 24.0)

        // Phase 1: Build active Combo (> 1) for both cars symmetrically via a clean left-right pendulum drift.
        for frame in 0..<72 {
            let hostSteer: Double = frame < 32 ? -0.72 : 0.72
            let guestSteer: Double = -hostSteer
            let isTransition = frame == 0 || frame == 32
            let hostInput = SteeringFrame(
                steering: hostSteer,
                flickImpulse: isTransition ? hostSteer : 0.0,
                handbrake: false
            )
            let guestInput = SteeringFrame(
                steering: guestSteer,
                flickImpulse: isTransition ? guestSteer : 0.0,
                handbrake: false
            )
            match.stepFixed(hostInput: hostInput, guestInput: guestInput)
        }

        let hostComboBefore = match.host.combo
        let guestComboBefore = match.guest.combo
        #expect(hostComboBefore > 1)
        #expect(guestComboBefore > 1)

        // Phase 2: Steer host toward guest (+X) and guest toward host (-X) so they collide mid-track.
        var observedCollision: CarCollisionEvent? = nil
        var hostHapticOnHit: HapticCue? = nil
        var guestHapticOnHit: HapticCue? = nil

        for _ in 0..<180 {
            let hostSteer: Double = match.host.car.position.x < match.guest.car.position.x ? 0.55 : -0.55
            let guestSteer: Double = -hostSteer
            let events = match.stepFixed(
                hostInput: SteeringFrame(steering: hostSteer),
                guestInput: SteeringFrame(steering: guestSteer)
            )
            if let collision = events.collision {
                observedCollision = collision
                hostHapticOnHit = events.hostHaptic
                guestHapticOnHit = events.guestHaptic
                break
            }
        }

        #expect(observedCollision != nil)
        #expect(match.collisionCount >= 1)
        #expect(hostHapticOnHit != nil)
        #expect(guestHapticOnHit != nil)
        // Combo MUST be preserved for both players on car-to-car collision.
        #expect(match.host.combo >= hostComboBefore)
        #expect(match.guest.combo >= guestComboBefore)
        // Cars are separated after resolution.
        let postSeparation = match.host.car.position.distance(to: match.guest.car.position)
        #expect(postSeparation >= CarCollisionConfig.default.halfWidth * 2.0 - 1.0)
    }

    @Test("PKWinMode.driftScore30s finishes at 30s and crowns higher drift score")
    func driftScore30sWinMode() {
        let track = DailyTouge.generate(seed: DailySeed(rawValue: 20261218))
        var match = MatchEngine(track: track, winMode: .driftScore30s)

        // Host drifts actively; guest drives straight with zero steering.
        var finalEvents: MatchStepEvents? = nil
        for frame in 0..<1850 {
            let hostSteer = (frame / 30) % 2 == 0 ? 0.70 : -0.70
            let hostInput = SteeringFrame(
                steering: hostSteer,
                flickImpulse: frame % 30 == 0 ? hostSteer : 0
            )
            let guestInput = SteeringFrame(steering: 0)
            let events = match.stepFixed(hostInput: hostInput, guestInput: guestInput)
            if events.matchResult != nil {
                finalEvents = events
                break
            }
        }

        #expect(match.isFinished)
        #expect(finalEvents?.matchResult != nil)
        guard let result = match.matchResult else { return }

        #expect(result.winMode == .driftScore30s)
        #expect(result.finishedAtTick == 1800)
        #expect(result.hostScore > result.guestScore)
        #expect(result.winner == .host)
        #expect(result.reason == .higherScore)
    }

    @Test("PKWinMode.timeTrial crowns faster track finisher")
    func timeTrialWinModeFasterFinisher() {
        let shortTrack = makeStraightTrack(length: 900, finishDistance: 620, halfWidth: 36.0)
        var match = MatchEngine(track: shortTrack, winMode: .timeTrial)

        // Host drives clean & fast; guest holds handbrake to slow down.
        for _ in 0..<2200 {
            let events = match.stepFixed(
                hostInput: SteeringFrame(steering: 0, handbrake: false),
                guestInput: SteeringFrame(steering: 0, handbrake: true)
            )
            if events.matchResult != nil {
                break
            }
        }

        #expect(match.isFinished)
        guard let result = match.matchResult else { return }

        #expect(result.winMode == .timeTrial)
        #expect(result.hostFinishedTrack)
        #expect(result.guestFinishedTrack)
        #expect(result.hostElapsedTime < result.guestElapsedTime)
        #expect(result.winner == .host)
        #expect(result.reason == .fasterFinishTime)
    }

    @Test("PKWinMode.timeTrial awards win to higher progress when both cars time out")
    func timeTrialTimeoutHigherProgress() {
        // Track too long to finish within maxTimeTrialDuration at maxSpeed (~126 * 600 = 75,600).
        let longTrack = makeStraightTrack(length: 82_000, finishDistance: 80_000, halfWidth: 36.0)
        var match = MatchEngine(track: longTrack, winMode: .timeTrial)

        // Guest drives full speed; host drags handbrake.
        let totalTicks = Int(RunEngine.maxTimeTrialDuration * Double(RunEngine.fixedSimulationRateHz)) + 5
        for _ in 0..<totalTicks {
            let events = match.stepFixed(
                hostInput: SteeringFrame(steering: 0, handbrake: true),
                guestInput: SteeringFrame(steering: 0, handbrake: false)
            )
            if events.matchResult != nil {
                break
            }
        }

        #expect(match.isFinished)
        guard let result = match.matchResult else { return }

        #expect(!result.hostFinishedTrack)
        #expect(!result.guestFinishedTrack)
        #expect(result.guestProgress > result.hostProgress)
        #expect(result.winner == .guest)
        #expect(result.reason == .higherProgress)
    }

    // MARK: - Helpers

    private func makeStraightTrack(length: Double, finishDistance: Double, halfWidth: Double) -> DailyTouge {
        let step = 10.0
        let count = Int(length / step) + 1
        var points: [TrackPoint] = []
        points.reserveCapacity(count)
        for idx in 0..<count {
            let dist = Double(idx) * step
            points.append(TrackPoint(
                position: Vec2(x: 0, y: -dist),
                tangent: Vec2(x: 0, y: -1),
                normal: Vec2(x: 1, y: 0),
                distance: dist,
                curvature: 0,
                halfWidth: halfWidth,
                surface: .asphalt
            ))
        }
        return DailyTouge(
            seed: DailySeed(rawValue: 999_001),
            halfWidth: halfWidth,
            points: points,
            finishDistance: finishDistance,
            apexZones: [],
            cornerWarnings: []
        )
    }
}
