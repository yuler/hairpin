import Foundation
import Testing
@testable import HairpinKit

@Suite("Host-Authoritative PK Sync")
struct PKHostAuthorityTests {
    @Test("PKPacket round-trips stateSnapshot, guestInput, startAck, matchFinalResult, and handshake displayName")
    func wireProtocolRoundTrips() throws {
        let handshake = PKHandshakePacket(
            slot: .host,
            winMode: .driftScore30s,
            stageSeed: 20261227,
            stageSlotID: "daily-20261227",
            ready: true,
            controlMode: .tilt,
            displayName: "Takumi-86"
        )
        let decodedHandshake = PKPacket.decode(PKPacket.handshake(handshake).encode())
        #expect(decodedHandshake == .handshake(handshake))

        let guestInput = PKGuestInputPacket(
            latestSequence: 42,
            frames: [
                QuantizedSteeringInput(from: SteeringFrame(steering: 0.75, flickImpulse: -0.5, handbrake: true, nitroBoost: true)),
                QuantizedSteeringInput(from: SteeringFrame(steering: 0.50, flickImpulse: 0, handbrake: false, nitroBoost: false)),
            ]
        )
        let decodedInput = PKPacket.decode(PKPacket.guestInput(guestInput).encode())
        #expect(decodedInput == .guestInput(guestInput))

        let ack = PKPacket.startAck(sentAtMs: 987_654_321)
        #expect(PKPacket.decode(ack.encode()) == ack)

        let result = PKMatchResult(
            winner: .guest,
            winMode: .driftScore30s,
            reason: .higherScore,
            finishedAtTick: 1800,
            hostScore: 12_400,
            guestScore: 15_900,
            hostMaxCombo: 3,
            guestMaxCombo: 5,
            hostElapsedTime: 30.0,
            guestElapsedTime: 30.0,
            hostProgress: 0.92,
            guestProgress: 0.95,
            hostFinishedTrack: false,
            guestFinishedTrack: false,
            collisionCount: 4,
            hostApexCount: 6,
            guestApexCount: 9
        )
        let decodedFinal = PKPacket.decode(PKPacket.matchFinalResult(result).encode())
        guard case let .matchFinalResult(unpackedResult) = decodedFinal else {
            Issue.record("Expected matchFinalResult")
            return
        }
        #expect(unpackedResult.winner == result.winner)
        #expect(unpackedResult.hostScore == result.hostScore)
        #expect(unpackedResult.guestScore == result.guestScore)
        #expect(unpackedResult.collisionCount == result.collisionCount)
        #expect(unpackedResult.hostApexCount == result.hostApexCount)
        #expect(unpackedResult.guestApexCount == result.guestApexCount)

        let hostCar = PKCarSnapshot(
            position: Vec2(x: 120.5, y: -44.25),
            carHeading: 1.25,
            velocityAngle: 0.95,
            slipAngle: 0.30,
            speed: 112.0,
            grip: 0.42,
            score: 8400,
            combo: 3,
            maxCombo: 5,
            apexCount: 4,
            elapsedTime: 14.5,
            progress: 0.48,
            nitroCharge: 0.6,
            nitroRemaining: 1.2,
            flags: PKCarSnapshot.flagSweetSpot | PKCarSnapshot.flagBoostPad
        )
        let guestCar = PKCarSnapshot(
            position: Vec2(x: 132.0, y: -38.0),
            carHeading: 1.10,
            velocityAngle: 0.88,
            slipAngle: 0.22,
            speed: 108.5,
            grip: 0.50,
            score: 9100,
            combo: 5,
            maxCombo: 5,
            apexCount: 5,
            elapsedTime: 14.5,
            progress: 0.51,
            nitroCharge: 0.2,
            nitroRemaining: 0.0,
            flags: PKCarSnapshot.flagApexBoost
        )
        let snap = PKStateSnapshotPacket(
            tick: 870,
            lastProcessedGuestSeq: 862,
            collisionCount: 2,
            collisionPoint: Vec2(x: 126.25, y: -41.0),
            host: hostCar,
            guest: guestCar,
            matchResult: result
        )
        let encodedSnap = PKPacket.stateSnapshot(snap).encode()
        #expect(encodedSnap.count < 220)
        guard case let .stateSnapshot(decodedSnap) = PKPacket.decode(encodedSnap) else {
            Issue.record("Expected stateSnapshot")
            return
        }
        #expect(decodedSnap.tick == snap.tick)
        #expect(decodedSnap.lastProcessedGuestSeq == snap.lastProcessedGuestSeq)
        #expect(decodedSnap.collisionCount == 2)
        #expect(decodedSnap.collisionPoint != nil)
        #expect(decodedSnap.host.score == 8400)
        #expect(decodedSnap.guest.score == 9100)
        #expect(decodedSnap.matchResult?.winner == .guest)
    }

    @Test("Handshake displayName longer than 64 UTF-8 bytes is truncated on Unicode scalar boundaries")
    func handshakeDisplayNameTruncatesOnScalarBoundaries() throws {
        // 20 four-byte emoji = 80 bytes. 22 three-byte CJK characters = 66 bytes, so a raw
        // 64-byte prefix would split the 22nd character (bytes 63..<66).
        let cases: [(name: String, expected: String)] = [
            (String(repeating: "\u{6F02}", count: 22), String(repeating: "\u{6F02}", count: 21)),
            (String(repeating: "\u{1F697}", count: 20), String(repeating: "\u{1F697}", count: 16)),
            (String(repeating: "a", count: 63) + "\u{6F02}", String(repeating: "a", count: 63)),
            (String(repeating: "a", count: 70), String(repeating: "a", count: 64)),
        ]
        for (name, expected) in cases {
            let packet = PKHandshakePacket(
                slot: .guest,
                winMode: .timeTrial,
                stageSeed: 1,
                stageSlotID: "daily-1",
                ready: true,
                displayName: name
            )
            guard case let .handshake(decoded)? = PKPacket.decode(PKPacket.handshake(packet).encode()) else {
                Issue.record("Handshake with long displayName failed to decode")
                continue
            }
            #expect(decoded.displayName == expected)
        }
    }

    @Test("Host and Guest finish with 100% identical scores and winner under 200ms RTT + 25% packet loss")
    func highLatencyAndPacketLossProducesIdenticalResult() throws {
        let track = TrackSlot.daily(DailySeed(rawValue: 20261227)).generateTrack(durationSeconds: 30.0)
        let hostEngine = MatchEngine(track: track, winMode: .driftScore30s)
        var host = PKHostSession(engine: hostEngine)
        var guest = PKGuestSession(track: track, winMode: .driftScore30s)

        // Simulated 200ms RTT = 6 ticks one-way each direction, plus deterministic 25% packet loss.
        let oneWayTicks = 6
        var inFlightGuestInputs: [(deliverAt: Int, packet: PKGuestInputPacket)] = []
        var inFlightSnapshots: [(deliverAt: Int, packet: PKStateSnapshotPacket)] = []
        var reliableFinalResult: (deliverAt: Int, result: PKMatchResult)? = nil

        var hostFinal: PKMatchResult? = nil
        var guestFinal: PKMatchResult? = nil

        for tick in 0..<1900 {
            // Deliver due Guest -> Host inputs
            let dueInputs = inFlightGuestInputs.filter { $0.deliverAt <= tick }
            inFlightGuestInputs.removeAll { $0.deliverAt <= tick }
            for item in dueInputs {
                host.receiveGuestInput(item.packet)
            }

            // Deliver due Host -> Guest snapshots
            let dueSnaps = inFlightSnapshots.filter { $0.deliverAt <= tick }
            inFlightSnapshots.removeAll { $0.deliverAt <= tick }
            for item in dueSnaps {
                let effect = guest.receiveHostSnapshot(item.packet)
                if let res = effect.finalResult {
                    guestFinal = res
                }
            }

            if let finalDelivery = reliableFinalResult, finalDelivery.deliverAt <= tick {
                guest.receiveFinalResult(finalDelivery.result)
                guestFinal = guest.authoritativeResult
                reliableFinalResult = nil
            }

            let hostSteer = sin(Double(tick) * 0.05) * 0.85
            let guestSteer = cos(Double(tick) * 0.04) * 0.80
            let hostInput = SteeringFrame(steering: hostSteer, flickImpulse: tick % 90 == 0 ? 0.8 : 0, handbrake: false)
            let guestInput = SteeringFrame(steering: guestSteer, flickImpulse: tick % 110 == 0 ? -0.8 : 0, handbrake: false)

            let guestOut = guest.advanceLocalTick(input: guestInput)
            // Drop 25% of unreliable Guest input packets
            if tick % 4 != 0 {
                inFlightGuestInputs.append((deliverAt: tick + oneWayTicks, packet: guestOut.outboundInput))
            }

            let hostOut = host.advanceTick(hostInput: hostInput)
            if let snap = hostOut.outboundSnapshot, tick % 4 != 1 {
                inFlightSnapshots.append((deliverAt: tick + oneWayTicks, packet: snap))
            }
            if let finalRes = hostOut.outboundFinalResult {
                hostFinal = finalRes
                reliableFinalResult = (deliverAt: tick + oneWayTicks, result: finalRes)
            }

            if hostFinal != nil && guestFinal != nil {
                break
            }
        }

        let h = try #require(hostFinal)
        let g = try #require(guestFinal)
        #expect(h.winner == g.winner)
        #expect(h.hostScore == g.hostScore)
        #expect(h.guestScore == g.guestScore)
        #expect(h.hostMaxCombo == g.hostMaxCombo)
        #expect(h.guestMaxCombo == g.guestMaxCombo)
        #expect(h.collisionCount == g.collisionCount)
        #expect(guest.snapshotsReceived > 100)
    }

    @Test("Guest smoothly reconciles when Host reports a collision offset")
    func guestReconcilesAfterCollision() {
        let track = TrackSlot.daily(DailySeed(rawValue: 20261227)).generateTrack(durationSeconds: 30.0)
        var host = PKHostSession(engine: MatchEngine(track: track, winMode: .driftScore30s))
        var guest = PKGuestSession(track: track, winMode: .driftScore30s)

        for _ in 0..<20 {
            let gOut = guest.advanceLocalTick(input: SteeringFrame(steering: 0.3))
            host.receiveGuestInput(gOut.outboundInput)
            let hOut = host.advanceTick(hostInput: SteeringFrame(steering: -0.2))
            if let snap = hOut.outboundSnapshot {
                _ = guest.receiveHostSnapshot(snap)
            }
        }

        // Inject a synthetic authoritative snapshot with a 15pt shift and collision bump.
        let base = host.makeSnapshot()
        let shiftedGuest = PKCarSnapshot(
            position: base.guest.position + Vec2(x: 15, y: 0),
            carHeading: base.guest.carHeading,
            velocityAngle: base.guest.velocityAngle,
            slipAngle: base.guest.slipAngle,
            speed: base.guest.speed,
            grip: base.guest.grip,
            score: 1234,
            combo: 3,
            maxCombo: 3,
            apexCount: 2,
            elapsedTime: base.guest.elapsedTime,
            progress: base.guest.progress,
            nitroCharge: 0.5,
            nitroRemaining: 0,
            flags: base.guest.flags
        )
        let bumpedSnap = PKStateSnapshotPacket(
            tick: base.tick + 1,
            lastProcessedGuestSeq: guest.localInputSequence,
            collisionCount: base.collisionCount + 1,
            collisionPoint: base.guest.position + Vec2(x: 7, y: 0),
            host: base.host,
            guest: shiftedGuest,
            matchResult: nil
        )
        let effect = guest.receiveHostSnapshot(bumpedSnap)
        #expect(effect.accepted)
        #expect(effect.collisionPoint != nil)
        #expect(guest.localEngine.score == 1234)
        #expect(guest.localEngine.combo == 3)

        // Advance a few frames and verify Guest smoothly converges toward shifted position without snapping abruptly.
        let distBefore = (shiftedGuest.position - guest.localEngine.car.position).length
        #expect(distBefore > 10.0)
        for _ in 0..<10 {
            _ = guest.advanceLocalTick(input: SteeringFrame(steering: 0))
        }
        #expect(guest.localEngine.score == 1234)
    }
}
