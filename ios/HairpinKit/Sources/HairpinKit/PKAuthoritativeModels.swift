import Foundation

/// Compact authoritative snapshot of one car's physics & scoring state emitted by the Host.
public struct PKCarSnapshot: Equatable, Sendable {
    public static let flagFinished: UInt8 = 1 << 0
    public static let flagSweetSpot: UInt8 = 1 << 1
    public static let flagBoostPad: UInt8 = 1 << 2
    public static let flagApexBoost: UInt8 = 1 << 3
    public static let flagFinishedTrack: UInt8 = 1 << 4

    public let position: Vec2
    public let carHeading: Double
    public let velocityAngle: Double
    public let slipAngle: Double
    public let speed: Double
    public let grip: Double
    public let score: Int
    public let combo: Int
    public let maxCombo: Int
    public let apexCount: Int
    public let elapsedTime: Double
    public let progress: Double
    public let nitroCharge: Double
    public let nitroRemaining: Double
    public let flags: UInt8

    public var isFinished: Bool { (flags & Self.flagFinished) != 0 }
    public var isInSweetSpot: Bool { (flags & Self.flagSweetSpot) != 0 }
    public var isBoostPadActive: Bool { (flags & Self.flagBoostPad) != 0 }
    public var isApexBoostActive: Bool { (flags & Self.flagApexBoost) != 0 }
    public var isNitroActive: Bool { nitroRemaining > 0.001 }
    public var didFinishTrack: Bool { (flags & Self.flagFinishedTrack) != 0 }

    public init(
        position: Vec2,
        carHeading: Double,
        velocityAngle: Double,
        slipAngle: Double,
        speed: Double,
        grip: Double,
        score: Int,
        combo: Int,
        maxCombo: Int,
        apexCount: Int,
        elapsedTime: Double,
        progress: Double,
        nitroCharge: Double,
        nitroRemaining: Double,
        flags: UInt8
    ) {
        self.position = position
        self.carHeading = carHeading
        self.velocityAngle = velocityAngle
        self.slipAngle = slipAngle
        self.speed = speed
        self.grip = grip
        self.score = score
        self.combo = combo
        self.maxCombo = maxCombo
        self.apexCount = apexCount
        self.elapsedTime = elapsedTime
        self.progress = progress
        self.nitroCharge = nitroCharge
        self.nitroRemaining = nitroRemaining
        self.flags = flags
    }

    public init(from engine: RunEngine) {
        var packedFlags: UInt8 = 0
        if engine.isFinished { packedFlags |= Self.flagFinished }
        if engine.isInSweetSpot { packedFlags |= Self.flagSweetSpot }
        if engine.isBoostPadActive { packedFlags |= Self.flagBoostPad }
        if engine.isApexBoostActive { packedFlags |= Self.flagApexBoost }
        if engine.lastQuery.isPastFinish { packedFlags |= Self.flagFinishedTrack }

        self.init(
            position: engine.car.position,
            carHeading: engine.car.carHeading,
            velocityAngle: engine.car.velocityAngle,
            slipAngle: engine.car.slipAngle,
            speed: engine.car.speed,
            grip: engine.car.grip,
            score: engine.score,
            combo: engine.combo,
            maxCombo: engine.maxCombo,
            apexCount: engine.apexCount,
            elapsedTime: engine.elapsedTime,
            progress: engine.lastQuery.progress,
            nitroCharge: engine.nitroCharge,
            nitroRemaining: engine.nitroRemaining,
            flags: packedFlags
        )
    }

    public func toCarState(trackSegmentIndex: Int) -> CarState {
        CarState(
            position: position,
            carHeading: carHeading,
            velocityAngle: velocityAngle,
            slipAngle: slipAngle,
            grip: grip,
            speed: speed,
            trackSegmentIndex: trackSegmentIndex
        )
    }
}

/// Authoritative dual-car state snapshot broadcast by the Host at 20–30Hz (and immediately on collision/finish).
public struct PKStateSnapshotPacket: Equatable, Sendable {
    public let tick: UInt32
    /// Latest Guest input sequence number already applied on the Host for reconciliation.
    public let lastProcessedGuestSeq: UInt32
    public let collisionCount: UInt16
    /// Non-nil when a car-to-car collision occurred since the previous snapshot.
    public let collisionPoint: Vec2?
    public let host: PKCarSnapshot
    public let guest: PKCarSnapshot
    /// Present once the Host's `MatchEngine` finishes; guarantees identical winner & scores on both peers.
    public let matchResult: PKMatchResult?

    public init(
        tick: UInt32,
        lastProcessedGuestSeq: UInt32,
        collisionCount: UInt16,
        collisionPoint: Vec2? = nil,
        host: PKCarSnapshot,
        guest: PKCarSnapshot,
        matchResult: PKMatchResult? = nil
    ) {
        self.tick = tick
        self.lastProcessedGuestSeq = lastProcessedGuestSeq
        self.collisionCount = collisionCount
        self.collisionPoint = collisionPoint
        self.host = host
        self.guest = guest
        self.matchResult = matchResult
    }
}

/// Sequenced input packet sent from Guest to Host, with up to 4 recent frames for UDP packet-loss resilience.
/// `frames[i]` corresponds to sequence `latestSequence - UInt32(i)`.
public struct PKGuestInputPacket: Equatable, Hashable, Sendable {
    public static let maxFrames: Int = 4

    public let latestSequence: UInt32
    public let frames: [QuantizedSteeringInput]

    public init(latestSequence: UInt32, frames: [QuantizedSteeringInput]) {
        self.latestSequence = latestSequence
        if frames.count > Self.maxFrames {
            self.frames = Array(frames.prefix(Self.maxFrames))
        } else {
            self.frames = frames
        }
    }
}
