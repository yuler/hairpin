import Foundation

/// Quantized single-tick steering input shared by local and remote simulation for bit-identical determinism.
///
/// Binary layout (4 bytes, little-endian):
/// - bytes 0..1 : `steering: Int16` (`[-32767, 32767]` <-> `[-1.0, 1.0]`)
/// - byte  2    : `flickImpulse: Int8` (`[-127, 127]` <-> `[-1.0, 1.0]`)
/// - byte  3    : `flags: UInt8` (bit 0 = `handbrake`, bit 1 = `nitroTrigger`)
public struct QuantizedSteeringInput: Equatable, Hashable, Sendable {
    public static let byteCount: Int = 4
    public static let handbrakeFlag: UInt8 = 1 << 0
    public static let nitroTriggerFlag: UInt8 = 1 << 1
    public static let neutral = QuantizedSteeringInput(steering: 0, flickImpulse: 0, flags: 0)

    public let steering: Int16
    public let flickImpulse: Int8
    public let flags: UInt8

    public var handbrake: Bool { (flags & Self.handbrakeFlag) != 0 }
    public var nitroTrigger: Bool { (flags & Self.nitroTriggerFlag) != 0 }

    public init(steering: Int16, flickImpulse: Int8, flags: UInt8) {
        self.steering = steering == Int16.min ? -32767 : steering
        self.flickImpulse = flickImpulse == Int8.min ? -127 : flickImpulse
        self.flags = flags & (Self.handbrakeFlag | Self.nitroTriggerFlag)
    }

    public init(from frame: SteeringFrame) {
        let clampedSteer = frame.steering.isFinite
            ? Math2D.clamp(frame.steering, min: -1.0, max: 1.0)
            : 0.0
        let clampedFlick = frame.flickImpulse.isFinite
            ? Math2D.clamp(frame.flickImpulse, min: -1.0, max: 1.0)
            : 0.0

        var packedFlags: UInt8 = 0
        if frame.handbrake { packedFlags |= Self.handbrakeFlag }
        if frame.nitroBoost { packedFlags |= Self.nitroTriggerFlag }

        self.init(
            steering: Int16((clampedSteer * 32767.0).rounded()),
            flickImpulse: Int8((clampedFlick * 127.0).rounded()),
            flags: packedFlags
        )
    }

    public func toSteeringFrame() -> SteeringFrame {
        SteeringFrame(
            steering: Double(steering) / 32767.0,
            flickImpulse: Double(flickImpulse) / 127.0,
            handbrake: handbrake,
            nitroBoost: nitroTrigger
        )
    }
}

/// Lobby handshake payload exchanged before starting a 1v1 PK match.
public struct PKHandshakePacket: Equatable, Hashable, Sendable {
    public static let maxStageSlotIDBytes: Int = 256
    public static let maxDisplayNameBytes: Int = 64

    /// UTF-8 bytes of the display name capped at maxDisplayNameBytes, cut only on Unicode
    /// scalar boundaries so the trailing field always decodes as valid UTF-8 on the peer.
    static func truncatedDisplayNameBytes(_ name: String) -> [UInt8] {
        var bytes: [UInt8] = []
        for scalar in name.unicodeScalars {
            let encoded = Array(String(scalar).utf8)
            if bytes.count + encoded.count > maxDisplayNameBytes { break }
            bytes.append(contentsOf: encoded)
        }
        return bytes
    }

    public let physicsVersion: UInt16
    public let slot: PKPlayerSlot
    public let winMode: PKWinMode
    public let stageSeed: UInt64
    public let stageSlotID: String
    public let ready: Bool
    public let controlMode: PhoneControlMode
    public let displayName: String

    public init(
        physicsVersion: UInt16 = FixedTimestep.physicsVersion,
        slot: PKPlayerSlot,
        winMode: PKWinMode,
        stageSeed: UInt64,
        stageSlotID: String,
        ready: Bool,
        controlMode: PhoneControlMode = .touch,
        displayName: String = ""
    ) {
        self.physicsVersion = physicsVersion
        self.slot = slot
        self.winMode = winMode
        self.stageSeed = stageSeed
        self.stageSlotID = stageSlotID
        self.ready = ready
        self.controlMode = controlMode
        self.displayName = displayName
    }
}

/// Redundant input bundle carrying `latestTick` plus up to 4 prior ticks for packet-loss resilience.
/// `frames[i]` corresponds to `latestTick - UInt32(i)`.
public struct PKInputBundlePacket: Equatable, Hashable, Sendable {
    public static let maxFrames: Int = 5

    public let latestTick: UInt32
    public let frames: [QuantizedSteeringInput]

    public init(latestTick: UInt32, frames: [QuantizedSteeringInput]) {
        self.latestTick = latestTick
        if frames.count > Self.maxFrames {
            self.frames = Array(frames.prefix(Self.maxFrames))
        } else {
            self.frames = frames
        }
    }
}

/// RTT quality tier matching the PK HUD latency thresholds (`< 100ms`, `100-200ms`, `> 300ms` timeout).
public enum PKConnectionQuality: Equatable, Hashable, Sendable {
    public static let greenThresholdMs: Double = 100.0
    public static let yellowThresholdMs: Double = 200.0
    public static let timeoutThresholdMs: Double = 300.0

    case good
    case warning
    case poor

    public init(rttMs: Double) {
        if rttMs < Self.greenThresholdMs {
            self = .good
        } else if rttMs <= Self.yellowThresholdMs {
            self = .warning
        } else {
            self = .poor
        }
    }
}

/// Compact little-endian binary wire protocol for 1v1 Game Center (`GKMatch`) PK networking.
///
/// Header (3 bytes):
/// - bytes 0..1 : magic (`0x504B` = `"PK"`, little-endian)
/// - byte  2    : packet type tag (`1...7`)
public enum PKPacket: Equatable, Sendable {
    public static let magic: UInt16 = 0x504B
    private static let headerByteCount: Int = 3

    private enum PacketType: UInt8 {
        case handshake = 1
        case inputBundle = 2
        case checksum = 3
        case ping = 4
        case pong = 5
        case rematchRequest = 6
        case forfeit = 7
        case startRace = 8
        case stateSnapshot = 9
        case guestInput = 10
        case startAck = 11
        case matchFinalResult = 12
    }

    case handshake(PKHandshakePacket)
    case inputBundle(PKInputBundlePacket)
    case checksum(tick: UInt32, value: UInt64)
    case ping(sequence: UInt32, sentAtMs: UInt64)
    case pong(sequence: UInt32, echoedSentAtMs: UInt64)
    case rematchRequest(ready: Bool)
    case forfeit
    case startRace
    case stateSnapshot(PKStateSnapshotPacket)
    case guestInput(PKGuestInputPacket)
    case startAck(sentAtMs: UInt64)
    case matchFinalResult(PKMatchResult)

    public func encode() -> Data {
        var writer = BinaryWriter()
        writer.writeUInt16(Self.magic)

        switch self {
        case let .handshake(packet):
            writer.writeUInt8(PacketType.handshake.rawValue)
            writer.writeUInt16(packet.physicsVersion)
            writer.writeUInt8(packet.slot.rawValue)
            writer.writeUInt8(packet.winMode == .driftScore30s ? 0 : 1)
            writer.writeUInt8(packet.ready ? 1 : 0)
            writer.writeUInt64(packet.stageSeed)
            let utf8 = Array(packet.stageSlotID.utf8.prefix(PKHandshakePacket.maxStageSlotIDBytes))
            writer.writeUInt16(UInt16(utf8.count))
            writer.writeBytes(utf8)
            writer.writeUInt8(packet.controlMode == .touch ? 0 : 1)
            if !packet.displayName.isEmpty {
                let nameBytes = PKHandshakePacket.truncatedDisplayNameBytes(packet.displayName)
                writer.writeUInt8(UInt8(nameBytes.count))
                writer.writeBytes(nameBytes)
            }

        case let .inputBundle(bundle):
            writer.writeUInt8(PacketType.inputBundle.rawValue)
            writer.writeUInt32(bundle.latestTick)
            let clampedFrames = bundle.frames.prefix(PKInputBundlePacket.maxFrames)
            writer.writeUInt8(UInt8(clampedFrames.count))
            for frame in clampedFrames {
                writer.writeUInt16(UInt16(bitPattern: frame.steering))
                writer.writeUInt8(UInt8(bitPattern: frame.flickImpulse))
                writer.writeUInt8(frame.flags)
            }

        case let .checksum(tick, value):
            writer.writeUInt8(PacketType.checksum.rawValue)
            writer.writeUInt32(tick)
            writer.writeUInt64(value)

        case let .ping(sequence, sentAtMs):
            writer.writeUInt8(PacketType.ping.rawValue)
            writer.writeUInt32(sequence)
            writer.writeUInt64(sentAtMs)

        case let .pong(sequence, echoedSentAtMs):
            writer.writeUInt8(PacketType.pong.rawValue)
            writer.writeUInt32(sequence)
            writer.writeUInt64(echoedSentAtMs)

        case let .rematchRequest(ready):
            writer.writeUInt8(PacketType.rematchRequest.rawValue)
            writer.writeUInt8(ready ? 1 : 0)

        case .forfeit:
            writer.writeUInt8(PacketType.forfeit.rawValue)

        case .startRace:
            writer.writeUInt8(PacketType.startRace.rawValue)

        case let .stateSnapshot(snapshot):
            writer.writeUInt8(PacketType.stateSnapshot.rawValue)
            PKAuthoritativeCodec.encodeSnapshot(snapshot, into: &writer)

        case let .guestInput(guestInput):
            writer.writeUInt8(PacketType.guestInput.rawValue)
            PKAuthoritativeCodec.encodeGuestInput(guestInput, into: &writer)

        case let .startAck(sentAtMs):
            writer.writeUInt8(PacketType.startAck.rawValue)
            writer.writeUInt64(sentAtMs)

        case let .matchFinalResult(result):
            writer.writeUInt8(PacketType.matchFinalResult.rawValue)
            PKAuthoritativeCodec.encodeMatchResult(result, into: &writer)
        }

        return Data(writer.bytes)
    }

    public static func decode(_ data: Data) -> PKPacket? {
        guard data.count >= headerByteCount else { return nil }
        var reader = BinaryReader([UInt8](data))

        guard let magic = reader.readUInt16(), magic == Self.magic,
              let rawType = reader.readUInt8(),
              let type = PacketType(rawValue: rawType)
        else {
            return nil
        }

        let packet: PKPacket?
        switch type {
        case .handshake:
            guard let physicsVersion = reader.readUInt16(),
                  let rawSlot = reader.readUInt8(),
                  let slot = PKPlayerSlot(rawValue: rawSlot),
                  let rawWinMode = reader.readUInt8(),
                  rawWinMode <= 1,
                  let rawReady = reader.readUInt8(),
                  rawReady <= 1,
                  let stageSeed = reader.readUInt64(),
                  let idLength = reader.readUInt16(),
                  Int(idLength) <= PKHandshakePacket.maxStageSlotIDBytes,
                  let idBytes = reader.readBytes(Int(idLength)),
                  let stageSlotID = String(bytes: idBytes, encoding: .utf8)
            else {
                return nil
            }
            let controlMode: PhoneControlMode
            let displayName: String
            if reader.isAtEnd {
                controlMode = .touch
                displayName = ""
            } else {
                guard let rawControlMode = reader.readUInt8(), rawControlMode <= 1 else {
                    return nil
                }
                controlMode = rawControlMode == 0 ? .touch : .tilt
                if reader.isAtEnd {
                    displayName = ""
                } else {
                    guard let nameLen = reader.readUInt8(),
                          Int(nameLen) <= PKHandshakePacket.maxDisplayNameBytes,
                          let nameBytes = reader.readBytes(Int(nameLen)),
                          let decodedName = String(bytes: nameBytes, encoding: .utf8)
                    else {
                        return nil
                    }
                    displayName = decodedName
                }
            }
            let winMode: PKWinMode = rawWinMode == 0 ? .driftScore30s : .timeTrial
            packet = .handshake(
                PKHandshakePacket(
                    physicsVersion: physicsVersion,
                    slot: slot,
                    winMode: winMode,
                    stageSeed: stageSeed,
                    stageSlotID: stageSlotID,
                    ready: rawReady == 1,
                    controlMode: controlMode,
                    displayName: displayName
                )
            )

        case .inputBundle:
            guard let latestTick = reader.readUInt32(),
                  let count = reader.readUInt8(),
                  Int(count) <= PKInputBundlePacket.maxFrames
            else {
                return nil
            }
            var frames: [QuantizedSteeringInput] = []
            frames.reserveCapacity(Int(count))
            for _ in 0..<Int(count) {
                guard let rawSteer = reader.readUInt16(),
                      let rawFlick = reader.readUInt8(),
                      let flags = reader.readUInt8()
                else {
                    return nil
                }
                frames.append(
                    QuantizedSteeringInput(
                        steering: Int16(bitPattern: rawSteer),
                        flickImpulse: Int8(bitPattern: rawFlick),
                        flags: flags
                    )
                )
            }
            packet = .inputBundle(PKInputBundlePacket(latestTick: latestTick, frames: frames))

        case .checksum:
            guard let tick = reader.readUInt32(),
                  let value = reader.readUInt64()
            else {
                return nil
            }
            packet = .checksum(tick: tick, value: value)

        case .ping:
            guard let sequence = reader.readUInt32(),
                  let sentAtMs = reader.readUInt64()
            else {
                return nil
            }
            packet = .ping(sequence: sequence, sentAtMs: sentAtMs)

        case .pong:
            guard let sequence = reader.readUInt32(),
                  let echoedSentAtMs = reader.readUInt64()
            else {
                return nil
            }
            packet = .pong(sequence: sequence, echoedSentAtMs: echoedSentAtMs)

        case .rematchRequest:
            guard let rawReady = reader.readUInt8(), rawReady <= 1 else {
                return nil
            }
            packet = .rematchRequest(ready: rawReady == 1)

        case .forfeit:
            packet = .forfeit

        case .startRace:
            packet = .startRace

        case .stateSnapshot:
            guard let snapshot = PKAuthoritativeCodec.decodeSnapshot(from: &reader) else { return nil }
            packet = .stateSnapshot(snapshot)

        case .guestInput:
            guard let guestInput = PKAuthoritativeCodec.decodeGuestInput(from: &reader) else { return nil }
            packet = .guestInput(guestInput)

        case .startAck:
            guard let sentAtMs = reader.readUInt64() else { return nil }
            packet = .startAck(sentAtMs: sentAtMs)

        case .matchFinalResult:
            guard let result = PKAuthoritativeCodec.decodeMatchResult(from: &reader) else { return nil }
            packet = .matchFinalResult(result)
        }

        // Reject packets with unexpected trailing bytes.
        guard reader.isAtEnd else { return nil }
        return packet
    }
}

/// 4-digit PK room code generator, validator, `GKMatchRequest.playerGroup` mapper, and deep-link parser.
public enum PKRoomCode {
    public static let digitCount: Int = 4
    public static let urlScheme: String = "hairpin"
    public static let urlHost: String = "pk"
    /// Non-zero offset added to the 4-digit room code so `GKMatchRequest.playerGroup` is never 0 (wildcard).
    public static let playerGroupBase: Int = 10_000

    public static func generate() -> String {
        var rng = SystemRandomNumberGenerator()
        return generate(using: &rng)
    }

    public static func generate<G: RandomNumberGenerator>(using generator: inout G) -> String {
        let value = Int.random(in: 1000...9999, using: &generator)
        return String(value)
    }

    public static func isValid(_ code: String) -> Bool {
        let utf8 = code.utf8
        guard utf8.count == digitCount else { return false }
        return utf8.allSatisfy { $0 >= 48 && $0 <= 57 }
    }

    public static func normalize(_ raw: String) -> String? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        return isValid(trimmed) ? trimmed : nil
    }

    /// Maps a valid 4-digit room code (`0000`–`9999`) deterministically to a positive non-zero `GKMatchRequest.playerGroup`.
    public static func playerGroup(for code: String) -> Int? {
        guard isValid(code), let numeric = Int(code) else { return nil }
        return playerGroupBase + numeric
    }

    /// Formats a `hairpin://pk/<code>` deep link URL for sharing.
    public static func deepLinkURL(for code: String) -> URL? {
        guard isValid(code) else { return nil }
        return URL(string: "\(urlScheme)://\(urlHost)/\(code)")
    }

    /// Extracts and validates the 4-digit room code from `hairpin://pk/<code>`.
    public static func parseDeepLink(_ url: URL) -> String? {
        guard let scheme = url.scheme?.lowercased(), scheme == urlScheme,
              let host = url.host?.lowercased(), host == urlHost
        else {
            return nil
        }
        let components = url.pathComponents.filter { $0 != "/" }
        guard components.count == 1 else { return nil }
        return normalize(components[0])
    }
}

// MARK: - Compact Little-Endian Binary Helpers

struct BinaryWriter {
    var bytes: [UInt8] = []

    mutating func writeUInt8(_ value: UInt8) {
        bytes.append(value)
    }

    mutating func writeUInt16(_ value: UInt16) {
        bytes.append(UInt8(value & 0xFF))
        bytes.append(UInt8((value >> 8) & 0xFF))
    }

    mutating func writeUInt32(_ value: UInt32) {
        bytes.append(UInt8(value & 0xFF))
        bytes.append(UInt8((value >> 8) & 0xFF))
        bytes.append(UInt8((value >> 16) & 0xFF))
        bytes.append(UInt8((value >> 24) & 0xFF))
    }

    mutating func writeFloat32(_ value: Float) {
        writeUInt32(value.bitPattern)
    }

    mutating func writeUInt64(_ value: UInt64) {
        for shift in stride(from: 0, to: 64, by: 8) {
            bytes.append(UInt8((value >> shift) & 0xFF))
        }
    }

    mutating func writeBytes(_ slice: [UInt8]) {
        bytes.append(contentsOf: slice)
    }
}

struct BinaryReader {
    let bytes: [UInt8]
    var offset: Int = 0

    init(_ bytes: [UInt8]) {
        self.bytes = bytes
    }

    var isAtEnd: Bool { offset == bytes.count }

    mutating func readUInt8() -> UInt8? {
        guard offset < bytes.count else { return nil }
        defer { offset += 1 }
        return bytes[offset]
    }

    mutating func readUInt16() -> UInt16? {
        guard offset + 2 <= bytes.count else { return nil }
        let value = UInt16(bytes[offset]) | (UInt16(bytes[offset + 1]) << 8)
        offset += 2
        return value
    }

    mutating func readUInt32() -> UInt32? {
        guard offset + 4 <= bytes.count else { return nil }
        let value = UInt32(bytes[offset])
            | (UInt32(bytes[offset + 1]) << 8)
            | (UInt32(bytes[offset + 2]) << 16)
            | (UInt32(bytes[offset + 3]) << 24)
        offset += 4
        return value
    }

    mutating func readFloat32() -> Float? {
        guard let bits = readUInt32() else { return nil }
        let value = Float(bitPattern: bits)
        return value.isFinite ? value : nil
    }

    mutating func readUInt64() -> UInt64? {
        guard offset + 8 <= bytes.count else { return nil }
        var value: UInt64 = 0
        for index in 0..<8 {
            value |= UInt64(bytes[offset + index]) << (index * 8)
        }
        offset += 8
        return value
    }

    mutating func readBytes(_ count: Int) -> [UInt8]? {
        guard count >= 0, offset + count <= bytes.count else { return nil }
        let slice = Array(bytes[offset..<(offset + count)])
        offset += count
        return slice
    }
}
