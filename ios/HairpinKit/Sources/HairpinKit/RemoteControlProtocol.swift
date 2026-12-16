import Foundation

/// Lifecycle phase of a Watch-as-Remote-Control + iPhone-Main-Screen session.
public enum RemoteSessionPhase: UInt8, Codable, Equatable, Sendable {
    case idle = 0
    case lobby = 1
    case countdown = 2
    case running = 3
    case paused = 4
    case finished = 5
}

/// Compact 16-byte binary steering packet streamed from Apple Watch -> iPhone at 20–30Hz.
///
/// Layout (little-endian):
/// - bytes 0..1 : magic (`0x4850` = "HP")
/// - byte  2    : protocol version (`1`)
/// - byte  3    : flags (bit 0 = handbrake, bit 1 = nitroTrigger, bit 2 = isRollMode)
/// - bytes 4..7 : monotonic `sequence: UInt32`
/// - bytes 8..11: `steering: Float` in `[-1, 1]`
/// - bytes 12..15: `flickImpulse: Float` in `[-1, 1]`
public struct RemoteControlPacket: Equatable, Sendable {
    public static let byteCount: Int = 16
    public static let magic: UInt16 = 0x4850
    public static let protocolVersion: UInt8 = 1

    public let sequence: UInt32
    public let steering: Double
    public let flickImpulse: Double
    public let handbrake: Bool
    public let nitroTrigger: Bool
    public let mode: ControlMode

    public init(
        sequence: UInt32,
        steering: Double,
        flickImpulse: Double = 0,
        handbrake: Bool = false,
        nitroTrigger: Bool = false,
        mode: ControlMode = .crown
    ) {
        self.sequence = sequence
        self.steering = Math2D.clamp(steering, min: -1.0, max: 1.0)
        self.flickImpulse = Math2D.clamp(flickImpulse, min: -1.0, max: 1.0)
        self.handbrake = handbrake
        self.nitroTrigger = nitroTrigger
        self.mode = mode
    }

    public func toSteeringFrame() -> SteeringFrame {
        SteeringFrame(
            steering: steering,
            flickImpulse: flickImpulse,
            handbrake: handbrake,
            nitroBoost: nitroTrigger
        )
    }

    public func encodeBinary() -> Data {
        var bytes = [UInt8]()
        bytes.reserveCapacity(Self.byteCount)

        func appendLE(_ value: UInt16) {
            bytes.append(UInt8(value & 0xFF))
            bytes.append(UInt8((value >> 8) & 0xFF))
        }
        func appendLE(_ value: UInt32) {
            bytes.append(UInt8(value & 0xFF))
            bytes.append(UInt8((value >> 8) & 0xFF))
            bytes.append(UInt8((value >> 16) & 0xFF))
            bytes.append(UInt8((value >> 24) & 0xFF))
        }

        var flags: UInt8 = 0
        if handbrake { flags |= 1 << 0 }
        if nitroTrigger { flags |= 1 << 1 }
        if mode == .roll { flags |= 1 << 2 }

        appendLE(Self.magic)
        bytes.append(Self.protocolVersion)
        bytes.append(flags)
        appendLE(sequence)
        appendLE(Float(steering).bitPattern)
        appendLE(Float(flickImpulse).bitPattern)
        return Data(bytes)
    }

    public static func decodeBinary(_ data: Data) -> RemoteControlPacket? {
        guard data.count == Self.byteCount else { return nil }
        let bytes = [UInt8](data)

        func readUInt16(at offset: Int) -> UInt16 {
            UInt16(bytes[offset]) | (UInt16(bytes[offset + 1]) << 8)
        }
        func readUInt32(at offset: Int) -> UInt32 {
            UInt32(bytes[offset])
                | (UInt32(bytes[offset + 1]) << 8)
                | (UInt32(bytes[offset + 2]) << 16)
                | (UInt32(bytes[offset + 3]) << 24)
        }

        guard readUInt16(at: 0) == Self.magic, bytes[2] == Self.protocolVersion else {
            return nil
        }

        let flags = bytes[3]
        let seq = readUInt32(at: 4)
        let steerBits = readUInt32(at: 8)
        let flickBits = readUInt32(at: 12)

        let steer = Double(Float(bitPattern: steerBits))
        let flick = Double(Float(bitPattern: flickBits))
        guard steer.isFinite, flick.isFinite else { return nil }

        return RemoteControlPacket(
            sequence: seq,
            steering: steer,
            flickImpulse: flick,
            handbrake: (flags & (1 << 0)) != 0,
            nitroTrigger: (flags & (1 << 1)) != 0,
            mode: (flags & (1 << 2)) != 0 ? .roll : .crown
        )
    }
}

/// Telemetry snapshot streamed from iPhone -> Apple Watch (~10Hz) for the Watch RC dashboard.
public struct RemoteTelemetrySnapshot: Codable, Equatable, Sendable {
    public let remainingTime: Double
    public let score: Int
    public let combo: Int
    public let nitroCharge: Double
    public let isNitroActive: Bool
    public let isInSweetSpot: Bool
    public let isHandbrakeActive: Bool
    public let steering: Double

    public init(
        remainingTime: Double,
        score: Int,
        combo: Int,
        nitroCharge: Double,
        isNitroActive: Bool,
        isInSweetSpot: Bool,
        isHandbrakeActive: Bool,
        steering: Double
    ) {
        self.remainingTime = remainingTime
        self.score = score
        self.combo = combo
        self.nitroCharge = nitroCharge
        self.isNitroActive = isNitroActive
        self.isInSweetSpot = isInSweetSpot
        self.isHandbrakeActive = isHandbrakeActive
        self.steering = steering
    }
}

/// Reliable control & feedback commands exchanged between iPhone and Apple Watch.
public enum RemoteControlCommand: Codable, Equatable, Sendable {
    public static let messageKey = "hairpin.remote.cmd.v1"

    /// iPhone -> Watch: invites or switches Watch into the RC controller lobby.
    case openLobby(slotID: String, trackTag: String)
    /// iPhone -> Watch: directly enters Watch standalone 3-2-1 Ready screen when Watch is in foreground.
    case launchStandalone(slotID: String)
    /// Watch -> iPhone: confirms Watch RC controller is active and ready.
    case watchReady(mode: ControlMode)
    /// Either -> Peer: begins synchronized 3-2-1 countdown.
    case startCountdown(slotID: String)
    /// iPhone -> Watch: countdown reached GO; run is live.
    case beginRun
    /// Either -> Peer: pause / resume / restart / exit.
    case pause
    case resume
    case restart
    case exit
    /// iPhone -> Watch: live dashboard telemetry (~10Hz).
    case telemetry(RemoteTelemetrySnapshot)
    /// iPhone -> Watch: immediate road/drift/nitro haptic cue.
    case haptic(HapticCue)
    /// iPhone -> Watch: 30s run completed.
    case finish(score: Int, maxCombo: Int, nitroCount: Int, isNewBest: Bool)

    public func encodeToMessage() -> [String: Any]? {
        guard let data = try? JSONEncoder().encode(self) else { return nil }
        return [Self.messageKey: data]
    }

    public static func decode(fromMessage message: [String: Any]) -> RemoteControlCommand? {
        guard let data = message[messageKey] as? Data else { return nil }
        return try? JSONDecoder().decode(RemoteControlCommand.self, from: data)
    }
}

/// Pluggable transport abstraction for Watch <-> iPhone real-time remote control.
/// V1 uses `WatchConnectivity`; future versions can swap in LAN UDP / Bonjour.
@MainActor
public protocol RemoteControlTransport: AnyObject {
    var isRemoteReachable: Bool { get }
    func sendControlPacket(_ packet: RemoteControlPacket)
    func sendRemoteCommand(_ command: RemoteControlCommand)
}
