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

        // Trigger Nitro Boost and verify activation state + throttled haptic cue.
        var sawNitroCue = false
        if let cue = engine.step(
            input: SteeringFrame(steering: 0, flickImpulse: 0, handbrake: false, nitroBoost: true),
            dt: dt
        ), cue == .nitroBoost {
            sawNitroCue = true
        }
        #expect(engine.isNitroActive)
        #expect(engine.nitroCount == 1)
        #expect(engine.nitroCharge == 0)

        for _ in 0..<15 {
            if let cue = engine.step(input: SteeringFrame(steering: 0), dt: dt), cue == .nitroBoost {
                sawNitroCue = true
            }
        }
        #expect(sawNitroCue)

        // Verify DriftPhysics accelerates faster and exceeds standard maxSpeed during active Nitro on straight track.
        var boostedState = CarState(
            position: track.points[0].position,
            carHeading: track.points[0].tangent.angle,
            velocityAngle: track.points[0].tangent.angle,
            speed: DriftPhysicsConfig.default.maxSpeed
        )
        var normalState = boostedState
        _ = DriftPhysics.step(
            state: &boostedState,
            input: SteeringFrame(steering: 0, nitroBoost: true),
            dt: dt,
            track: track
        )
        _ = DriftPhysics.step(
            state: &normalState,
            input: SteeringFrame(steering: 0, nitroBoost: false),
            dt: dt,
            track: track
        )
        #expect(boostedState.speed > DriftPhysicsConfig.default.maxSpeed)
        #expect(boostedState.speed > normalState.speed)
    }
}
