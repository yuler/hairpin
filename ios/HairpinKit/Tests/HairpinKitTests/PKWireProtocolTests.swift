import Foundation
import Testing
@testable import HairpinKit

@Suite("PK Compact Binary Wire Protocol & Room Code Tests")
struct PKWireProtocolTests {

    @Test("QuantizedSteeringInput round-trips SteeringFrame deterministically and clamps extremes")
    func quantizedSteeringInputRoundTrip() {
        let samples: [SteeringFrame] = [
            SteeringFrame(steering: 0.0, flickImpulse: 0.0, handbrake: false, nitroBoost: false),
            SteeringFrame(steering: 1.0, flickImpulse: 1.0, handbrake: true, nitroBoost: true),
            SteeringFrame(steering: -1.0, flickImpulse: -1.0, handbrake: true, nitroBoost: false),
            SteeringFrame(steering: 0.375, flickImpulse: -0.5, handbrake: false, nitroBoost: true),
            SteeringFrame(steering: -0.821, flickImpulse: 0.25, handbrake: false, nitroBoost: false),
        ]

        for frame in samples {
            let quantized = QuantizedSteeringInput(from: frame)
            let restored = quantized.toSteeringFrame()
            #expect(abs(restored.steering - frame.steering) <= 1.0 / 32767.0 + 1e-9)
            #expect(abs(restored.flickImpulse - frame.flickImpulse) <= 1.0 / 127.0 + 1e-9)
            #expect(restored.handbrake == frame.handbrake)
            #expect(restored.nitroBoost == frame.nitroBoost)
            #expect(QuantizedSteeringInput(from: restored) == quantized)
        }

        let clampedHigh = QuantizedSteeringInput(from: SteeringFrame(steering: 2.5, flickImpulse: -3.0))
        #expect(clampedHigh.steering == 32767)
        #expect(clampedHigh.flickImpulse == -127)

        let nonFinite = QuantizedSteeringInput(from: SteeringFrame(steering: .nan, flickImpulse: .infinity))
        #expect(nonFinite == .neutral)

        let minBounds = QuantizedSteeringInput(steering: Int16.min, flickImpulse: Int8.min, flags: 0xFF)
        #expect(minBounds.steering == -32767)
        #expect(minBounds.flickImpulse == -127)
        #expect(minBounds.flags == 0x03)
    }

    @Test("PKPacket encodes and decodes all packet cases compactly")
    func packetRoundTripAllCases() {
        let packets: [PKPacket] = [
            .handshake(
                PKHandshakePacket(
                    physicsVersion: FixedTimestep.physicsVersion,
                    slot: .host,
                    winMode: .driftScore30s,
                    stageSeed: 0x0123_4567_89AB_CDEF,
                    stageSlotID: "daily-2026-12-16",
                    ready: true
                )
            ),
            .handshake(
                PKHandshakePacket(
                    physicsVersion: 2,
                    slot: .guest,
                    winMode: .timeTrial,
                    stageSeed: 42,
                    stageSlotID: "stage-秋名山-01",
                    ready: false,
                    controlMode: .tilt
                )
            ),
            .inputBundle(
                PKInputBundlePacket(
                    latestTick: 120,
                    frames: [
                        QuantizedSteeringInput(steering: 12345, flickImpulse: 64, flags: 0x01),
                        QuantizedSteeringInput(steering: -20000, flickImpulse: -127, flags: 0x02),
                        QuantizedSteeringInput(steering: 0, flickImpulse: 0, flags: 0x03),
                        QuantizedSteeringInput(steering: 32767, flickImpulse: 127, flags: 0x00),
                        QuantizedSteeringInput(steering: -32767, flickImpulse: -1, flags: 0x01),
                    ]
                )
            ),
            .checksum(tick: 180, value: 0xFEDC_BA98_7654_3210),
            .ping(sequence: 9, sentAtMs: 1_765_000_123_456),
            .pong(sequence: 9, echoedSentAtMs: 1_765_000_123_456),
            .rematchRequest(ready: true),
            .rematchRequest(ready: false),
            .forfeit,
            .startRace,
        ]

        for packet in packets {
            let encoded = packet.encode()
            let decoded = PKPacket.decode(encoded)
            #expect(decoded == packet)
        }

        let fiveFrameBundle = PKPacket.inputBundle(
            PKInputBundlePacket(latestTick: 10, frames: Array(repeating: .neutral, count: 5))
        ).encode()
        #expect(fiveFrameBundle.count == 28)
        #expect(PKPacket.checksum(tick: 30, value: 1).encode().count == 15)
        #expect(PKPacket.ping(sequence: 1, sentAtMs: 2).encode().count == 15)
        #expect(PKPacket.forfeit.encode().count == 3)
        #expect(PKPacket.startRace.encode().count == 3)
    }

    @Test("PKPacket.decode rejects malformed, truncated, oversized, and trailing-garbage payloads")
    func packetDecodeRejectsMalformedData() {
        #expect(PKPacket.decode(Data()) == nil)
        #expect(PKPacket.decode(Data([0x4B, 0x50])) == nil)
        #expect(PKPacket.decode(Data([0x00, 0x00, 7])) == nil)
        #expect(PKPacket.decode(Data([0x4B, 0x50, 99])) == nil)

        var forfeitPlus = PKPacket.forfeit.encode()
        forfeitPlus.append(0x00)
        #expect(PKPacket.decode(forfeitPlus) == nil)

        let checksumBytes = PKPacket.checksum(tick: 30, value: 12345).encode()
        #expect(PKPacket.decode(checksumBytes.dropLast()) == nil)

        #expect(PKPacket.decode(Data([0x4B, 0x50, 6, 2])) == nil)

        var badBundle = Data([0x4B, 0x50, 2, 10, 0, 0, 0, 6])
        badBundle.append(contentsOf: Array(repeating: UInt8(0), count: 6 * 4))
        #expect(PKPacket.decode(badBundle) == nil)

        var validHandshake = PKPacket.handshake(
            PKHandshakePacket(slot: .host, winMode: .driftScore30s, stageSeed: 1, stageSlotID: "abc", ready: true)
        ).encode()
        var badSlot = validHandshake
        badSlot[5] = 2
        #expect(PKPacket.decode(badSlot) == nil)

        validHandshake[validHandshake.count - 1] = 0xFF
        #expect(PKPacket.decode(validHandshake) == nil)
    }

    @Test("PKRoomCode generates valid 4-digit codes, maps playerGroup deterministically, and parses deep links")
    func roomCodeAndDeepLinks() {
        var rng = WireTestRNG(state: 0xC0FFEE)
        for _ in 0..<25 {
            let code = PKRoomCode.generate(using: &rng)
            #expect(PKRoomCode.isValid(code))
            #expect(code.count == 4)
        }

        #expect(PKRoomCode.isValid("0000"))
        #expect(PKRoomCode.isValid("9999"))
        #expect(!PKRoomCode.isValid("123"))
        #expect(!PKRoomCode.isValid("12345"))
        #expect(!PKRoomCode.isValid("12a4"))
        #expect(PKRoomCode.normalize(" 4821 \n") == "4821")

        let groupZero = PKRoomCode.playerGroup(for: "0000")
        let group1234 = PKRoomCode.playerGroup(for: "1234")
        #expect(groupZero == PKRoomCode.playerGroupBase)
        #expect(groupZero != 0)
        #expect(group1234 == PKRoomCode.playerGroupBase + 1234)
        #expect(PKRoomCode.playerGroup(for: "abcd") == nil)

        let url = PKRoomCode.deepLinkURL(for: "4821")
        #expect(url?.absoluteString == "hairpin://pk/4821")
        #expect(url.flatMap(PKRoomCode.parseDeepLink) == "4821")
        #expect(PKRoomCode.parseDeepLink(URL(string: "HAIRPIN://PK/0099")!) == "0099")
        #expect(PKRoomCode.parseDeepLink(URL(string: "https://pk/4821")!) == nil)
        #expect(PKRoomCode.parseDeepLink(URL(string: "hairpin://other/4821")!) == nil)
        #expect(PKRoomCode.parseDeepLink(URL(string: "hairpin://pk/999")!) == nil)

        #expect(PKConnectionQuality(rttMs: 42) == .good)
        #expect(PKConnectionQuality(rttMs: 140) == .warning)
        #expect(PKConnectionQuality(rttMs: 310) == .poor)
    }
}

private struct WireTestRNG: RandomNumberGenerator {
    var state: UInt64

    mutating func next() -> UInt64 {
        state = state &* 6364136223846793005 &+ 1442695040888963407
        return state
    }
}
