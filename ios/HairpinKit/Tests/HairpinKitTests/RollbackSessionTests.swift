import Foundation
import Testing
@testable import HairpinKit

@Suite("PK Deterministic Rollback Session Tests")
struct RollbackSessionTests {

    @Test("RollbackSession.validateHandshake accepts matching peers and rejects mismatches")
    func handshakeValidation() {
        let host = PKHandshakePacket(
            physicsVersion: FixedTimestep.physicsVersion,
            slot: .host,
            winMode: .driftScore30s,
            stageSeed: 20261216,
            stageSlotID: "daily-2026-12-16",
            ready: true
        )
        let guest = PKHandshakePacket(
            physicsVersion: FixedTimestep.physicsVersion,
            slot: .guest,
            winMode: .driftScore30s,
            stageSeed: 20261216,
            stageSlotID: "daily-2026-12-16",
            ready: true
        )

        #expect(RollbackSession.validateHandshake(local: host, remote: guest) == .valid)
        #expect(RollbackSession.validateHandshake(local: host, remote: guest).isValid)

        let wrongPhysics = PKHandshakePacket(
            physicsVersion: FixedTimestep.physicsVersion + 1,
            slot: .guest,
            winMode: .driftScore30s,
            stageSeed: 20261216,
            stageSlotID: "daily-2026-12-16",
            ready: true
        )
        #expect(
            RollbackSession.validateHandshake(local: host, remote: wrongPhysics)
                == .physicsVersionMismatch(local: FixedTimestep.physicsVersion, remote: FixedTimestep.physicsVersion + 1)
        )

        let wrongSeed = PKHandshakePacket(
            physicsVersion: FixedTimestep.physicsVersion,
            slot: .guest,
            winMode: .driftScore30s,
            stageSeed: 99999999,
            stageSlotID: "daily-2026-12-16",
            ready: true
        )
        #expect(
            RollbackSession.validateHandshake(local: host, remote: wrongSeed)
                == .stageSeedMismatch(local: 20261216, remote: 99999999)
        )

        let wrongMode = PKHandshakePacket(
            physicsVersion: FixedTimestep.physicsVersion,
            slot: .guest,
            winMode: .timeTrial,
            stageSeed: 20261216,
            stageSlotID: "daily-2026-12-16",
            ready: true
        )
        #expect(
            RollbackSession.validateHandshake(local: host, remote: wrongMode)
                == .winModeMismatch(local: .driftScore30s, remote: .timeTrial)
        )

        #expect(
            RollbackSession.validateHandshake(local: host, remote: host) == .duplicateSlot(.host)
        )
    }

    @Test("2-peer RollbackSession converges bit-identically over 240 ticks with 4-8 frame latency, ~20% loss, and reordering")
    func twoPeerSimulatedNetworkConvergence() {
        let track = DailyTouge.generate(seed: DailySeed(rawValue: 20261218))
        var hostSession = RollbackSession(
            engine: MatchEngine(track: track, winMode: .driftScore30s),
            localSlot: .host
        )
        var guestSession = RollbackSession(
            engine: MatchEngine(track: track, winMode: .driftScore30s),
            localSlot: .guest
        )
        var referenceEngine = MatchEngine(track: track, winMode: .driftScore30s)

        struct InFlightPacket {
            let deliverAtStep: Int
            let recipient: PKPlayerSlot
            let payload: Data
        }

        var rng = RollbackTestRNG(state: 0x5EED_2026)
        var inFlight: [InFlightPacket] = []
        let totalTicks = 240
        var droppedPackets = 0

        func enqueuePacket(_ packet: PKPacket, to recipient: PKPlayerSlot, at step: Int, allowDrop: Bool) {
            if allowDrop && (rng.next() % 5 == 0) {
                droppedPackets += 1
                return
            }
            let latency = 4 + Int(rng.next() % 5)
            inFlight.append(
                InFlightPacket(
                    deliverAtStep: step + latency,
                    recipient: recipient,
                    payload: packet.encode()
                )
            )
        }

        func deliverDuePackets(at step: Int) {
            let due = inFlight.filter { $0.deliverAtStep <= step }
            inFlight.removeAll { $0.deliverAtStep <= step }

            for item in due {
                guard let decoded = PKPacket.decode(item.payload) else {
                    Issue.record("Failed to decode in-flight PKPacket")
                    continue
                }
                switch decoded {
                case let .inputBundle(bundle):
                    if item.recipient == .host {
                        let result = hostSession.receiveRemoteBundle(bundle)
                        #expect(!result.didExceedRollbackWindow)
                        #expect(!result.desyncDetected)
                        if let checksum = result.outboundChecksum {
                            enqueuePacket(.checksum(tick: checksum.tick, value: checksum.value), to: .guest, at: step, allowDrop: false)
                        }
                    } else {
                        let result = guestSession.receiveRemoteBundle(bundle)
                        #expect(!result.didExceedRollbackWindow)
                        #expect(!result.desyncDetected)
                        if let checksum = result.outboundChecksum {
                            enqueuePacket(.checksum(tick: checksum.tick, value: checksum.value), to: .host, at: step, allowDrop: false)
                        }
                    }

                case let .checksum(tick, value):
                    if item.recipient == .host {
                        let ok = hostSession.receiveRemoteChecksum(tick: tick, value: value)
                        #expect(ok)
                    } else {
                        let ok = guestSession.receiveRemoteChecksum(tick: tick, value: value)
                        #expect(ok)
                    }

                default:
                    break
                }
            }
        }

        var lastHostBundle: PKInputBundlePacket?
        var lastGuestBundle: PKInputBundlePacket?

        for tick in 0..<totalTicks {
            deliverDuePackets(at: tick)

            let hostRaw = SteeringFrame(
                steering: sin(Double(tick) * 0.11) * 0.9,
                flickImpulse: tick % 25 == 0 ? (tick % 50 == 0 ? 1.0 : -1.0) : 0.0,
                handbrake: tick % 60 < 5,
                nitroBoost: tick > 90 && tick < 120
            )
            let guestRaw = SteeringFrame(
                steering: cos(Double(tick) * 0.09) * 0.85,
                flickImpulse: tick % 30 == 0 ? (tick % 60 == 0 ? -1.0 : 1.0) : 0.0,
                handbrake: tick % 75 < 4,
                nitroBoost: tick > 110 && tick < 140
            )

            referenceEngine.stepFixed(
                hostInput: QuantizedSteeringInput(from: hostRaw).toSteeringFrame(),
                guestInput: QuantizedSteeringInput(from: guestRaw).toSteeringFrame()
            )

            let hostOut = hostSession.advanceLocalTick(input: hostRaw)
            let guestOut = guestSession.advanceLocalTick(input: guestRaw)
            lastHostBundle = hostOut.outboundInputPacket
            lastGuestBundle = guestOut.outboundInputPacket

            let allowDrop = tick < totalTicks - 2
            enqueuePacket(.inputBundle(hostOut.outboundInputPacket), to: .guest, at: tick, allowDrop: allowDrop)
            enqueuePacket(.inputBundle(guestOut.outboundInputPacket), to: .host, at: tick, allowDrop: allowDrop)

            if let checksum = hostOut.outboundChecksum {
                enqueuePacket(.checksum(tick: checksum.tick, value: checksum.value), to: .guest, at: tick, allowDrop: false)
            }
            if let checksum = guestOut.outboundChecksum {
                enqueuePacket(.checksum(tick: checksum.tick, value: checksum.value), to: .host, at: tick, allowDrop: false)
            }
        }

        if let lastHostBundle {
            enqueuePacket(.inputBundle(lastHostBundle), to: .guest, at: totalTicks, allowDrop: false)
        }
        if let lastGuestBundle {
            enqueuePacket(.inputBundle(lastGuestBundle), to: .host, at: totalTicks, allowDrop: false)
        }
        for step in totalTicks...(totalTicks + 25) {
            deliverDuePackets(at: step)
        }

        #expect(droppedPackets > 0)
        #expect(hostSession.rollbackCount > 0)
        #expect(guestSession.rollbackCount > 0)
        #expect(hostSession.maxRollbackDepth >= 4)
        #expect(guestSession.maxRollbackDepth >= 4)

        #expect(hostSession.currentTick == UInt32(totalTicks))
        #expect(guestSession.currentTick == UInt32(totalTicks))
        #expect(hostSession.confirmedTick == UInt32(totalTicks))
        #expect(guestSession.confirmedTick == UInt32(totalTicks))
        #expect(hostSession.desyncCount == 0)
        #expect(guestSession.desyncCount == 0)
        #expect(hostSession.lastChecksum?.tick == UInt32(totalTicks))
        #expect(guestSession.lastChecksum?.tick == UInt32(totalTicks))
        #expect(hostSession.lastChecksum?.value == guestSession.lastChecksum?.value)

        #expect(hostSession.engine.stateChecksum() == guestSession.engine.stateChecksum())
        #expect(hostSession.engine.stateChecksum() == referenceEngine.stateChecksum())
        #expect(hostSession.engine.host.car == guestSession.engine.host.car)
        #expect(hostSession.engine.guest.car == guestSession.engine.guest.car)
        #expect(hostSession.engine.host.score == guestSession.engine.host.score)
        #expect(hostSession.engine.guest.score == guestSession.engine.guest.score)
    }

    @Test("Tampered remote checksum triggers immediate and deferred desync detection")
    func desyncDetection() {
        let track = DailyTouge.generate(seed: DailySeed(rawValue: 20261219))
        var host = RollbackSession(engine: MatchEngine(track: track), localSlot: .host)
        var guest = RollbackSession(engine: MatchEngine(track: track), localSlot: .guest)

        for tick in 0..<30 {
            let steer = Double(tick % 10) * 0.08 - 0.36
            let hostOut = host.advanceLocalTick(input: SteeringFrame(steering: steer))
            let guestOut = guest.advanceLocalTick(input: SteeringFrame(steering: -steer))
            host.receiveRemoteBundle(guestOut.outboundInputPacket)
            guest.receiveRemoteBundle(hostOut.outboundInputPacket)
        }

        #expect(host.confirmedTick == 30)
        guard let trueChecksum = host.checksum(for: 30) else {
            Issue.record("Expected local checksum at tick 30")
            return
        }

        let validResult = host.receiveRemoteChecksum(tick: 30, value: trueChecksum)
        #expect(validResult)
        #expect(host.desyncCount == 0)

        let tamperedResult = host.receiveRemoteChecksum(tick: 30, value: trueChecksum ^ 0xDEAD_BEEF)
        #expect(!tamperedResult)
        #expect(host.desyncCount == 1)

        let deferredResult = host.receiveRemoteChecksum(tick: 60, value: 0x1111_2222_3333_4444)
        #expect(deferredResult)
        #expect(host.desyncCount == 1)

        var sawDeferredDesync = false
        for _ in 30..<60 {
            let hostOut = host.advanceLocalTick(input: SteeringFrame(steering: 0.25))
            let guestOut = guest.advanceLocalTick(input: SteeringFrame(steering: -0.25))
            let receiveResult = host.receiveRemoteBundle(guestOut.outboundInputPacket)
            guest.receiveRemoteBundle(hostOut.outboundInputPacket)
            if receiveResult.desyncDetected {
                sawDeferredDesync = true
            }
        }

        #expect(sawDeferredDesync)
        #expect(host.desyncCount == 2)
    }

    @Test("Room creator intent always gets host seat; collision tie-breaks deterministically")
    func hostIntentAndSlotCollisionResolution() {
        #expect(PKPlayerSlot.initialSlot(isHostIntent: true) == .host)
        #expect(PKPlayerSlot.initialSlot(isHostIntent: false) == .guest)

        // When both peers collide on the same seat, lexicographically smaller player ID wins host.
        let seatA = PKPlayerSlot.resolveSlotCollision(
            localPlayerID: "G:100",
            remotePlayerID: "G:900",
            fallbackHostIntent: false
        )
        let seatB = PKPlayerSlot.resolveSlotCollision(
            localPlayerID: "G:900",
            remotePlayerID: "G:100",
            fallbackHostIntent: true
        )
        #expect(seatA == .host)
        #expect(seatB == .guest)
        #expect(seatA != seatB)

        // Identical IDs fall back to local host intent.
        #expect(
            PKPlayerSlot.resolveSlotCollision(
                localPlayerID: "G:same",
                remotePlayerID: "G:same",
                fallbackHostIntent: true
            ) == .host
        )
    }
}

private struct RollbackTestRNG: RandomNumberGenerator {
    var state: UInt64

    mutating func next() -> UInt64 {
        state = state &* 6364136223846793005 &+ 1442695040888963407
        return state
    }
}
