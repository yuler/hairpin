import Foundation
import Testing
@testable import HairpinKit

struct RemoteControlTests {
    @Test func binaryPacketRoundTripPreservesFieldsAndByteCount() {
        let packet = RemoteControlPacket(
            sequence: 42,
            steering: -0.65,
            flickImpulse: 1.0,
            handbrake: true,
            nitroTrigger: true,
            mode: .roll
        )
        let data = packet.encodeBinary()
        #expect(data.count == RemoteControlPacket.byteCount)

        let decoded = RemoteControlPacket.decodeBinary(data)
        #expect(decoded != nil)
        #expect(decoded?.sequence == 42)
        #expect(abs((decoded?.steering ?? 0) - (-0.65)) < 1e-4)
        #expect(abs((decoded?.flickImpulse ?? 0) - 1.0) < 1e-4)
        #expect(decoded?.handbrake == true)
        #expect(decoded?.nitroTrigger == true)
        #expect(decoded?.mode == .roll)
    }

    @Test func invalidBinaryDataReturnsNil() {
        #expect(RemoteControlPacket.decodeBinary(Data([0x00, 0x01])) == nil)
        var badMagic = RemoteControlPacket(sequence: 1, steering: 0).encodeBinary()
        badMagic[0] = 0xFF
        #expect(RemoteControlPacket.decodeBinary(badMagic) == nil)
    }

    @Test func commandMessageRoundTrip() {
        let snapshot = RemoteTelemetrySnapshot(
            remainingTime: 18.4,
            score: 9420,
            combo: 3,
            nitroCharge: 0.78,
            isNitroActive: false,
            isInSweetSpot: true,
            isHandbrakeActive: false,
            steering: 0.45
        )
        let cmd = RemoteControlCommand.telemetry(snapshot)
        let msg = cmd.encodeToMessage()
        #expect(msg != nil)
        let decoded = msg.flatMap(RemoteControlCommand.decode(fromMessage:))
        #expect(decoded == cmd)
    }

    @Test func driftChargesNitroAndActivationBoostsSpeed() {
        let track = DailyTouge.generate(seed: DailySeed(year: 2026, month: 12, day: 16))
        var engine = RunEngine(track: track, mode: .crown)

        // Initiate and hold a drift long enough to charge Nitro to 100%.
        let dt = 1.0 / 60.0
        for stepIdx in 0..<420 {
            let steer = stepIdx < 30 ? 0.95 : 0.65
            let flick = stepIdx == 0 ? 1.0 : 0.0
            engine.step(
                input: SteeringFrame(steering: steer, flickImpulse: flick, handbrake: stepIdx < 20),
                dt: dt
            )
            if engine.isNitroReady {
                break
            }
        }

        #expect(engine.isNitroReady)
        #expect(engine.nitroCount == 0)

        // Fork an unboosted baseline from the exact same pre-nitro state.
        var baselineEngine = engine

        // Trigger Nitro Boost on straight steering.
        var sawNitroCue = false
        if let cue = engine.step(
            input: SteeringFrame(steering: 0, flickImpulse: 0, handbrake: false, nitroBoost: true),
            dt: dt
        ), cue == .nitroBoost {
            sawNitroCue = true
        }
        baselineEngine.step(
            input: SteeringFrame(steering: 0, flickImpulse: 0, handbrake: false, nitroBoost: false),
            dt: dt
        )
        #expect(engine.isNitroActive)
        #expect(engine.nitroCount == 1)
        #expect(engine.nitroCharge == 0)

        // Advance briefly while Nitro is active and verify Nitro accelerates faster than baseline.
        for _ in 0..<15 {
            if let cue = engine.step(input: SteeringFrame(steering: 0), dt: dt), cue == .nitroBoost {
                sawNitroCue = true
            }
            baselineEngine.step(input: SteeringFrame(steering: 0), dt: dt)
        }
        #expect(sawNitroCue)
        #expect(engine.car.speed > baselineEngine.car.speed)

        // Verify DriftPhysics allows exceeding standard maxSpeed during active Nitro.
        var straightState = CarState(
            position: track.points[0].position,
            carHeading: track.points[0].tangent.angle,
            velocityAngle: track.points[0].tangent.angle,
            speed: DriftPhysicsConfig.default.maxSpeed
        )
        _ = DriftPhysics.step(
            state: &straightState,
            input: SteeringFrame(steering: 0, nitroBoost: true),
            dt: dt,
            track: track
        )
        #expect(straightState.speed > DriftPhysicsConfig.default.maxSpeed)
    }
}
