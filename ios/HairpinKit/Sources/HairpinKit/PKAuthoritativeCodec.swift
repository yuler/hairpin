import Foundation

/// Binary codecs for Host-Authoritative PK packets (`PKStateSnapshotPacket`, `PKGuestInputPacket`, `PKMatchResult`).
enum PKAuthoritativeCodec {
    private static let maxNitroRemainingSeconds: Double = 3.0

    // MARK: - PKStateSnapshotPacket

    static func encodeSnapshot(_ snapshot: PKStateSnapshotPacket, into writer: inout BinaryWriter) {
        writer.writeUInt32(snapshot.tick)
        writer.writeUInt32(snapshot.lastProcessedGuestSeq)
        writer.writeUInt16(snapshot.collisionCount)

        var presenceFlags: UInt8 = 0
        if snapshot.collisionPoint != nil { presenceFlags |= 1 << 0 }
        if snapshot.matchResult != nil { presenceFlags |= 1 << 1 }
        writer.writeUInt8(presenceFlags)

        if let point = snapshot.collisionPoint {
            writer.writeFloat32(Float(point.x))
            writer.writeFloat32(Float(point.y))
        }

        encodeCar(snapshot.host, into: &writer)
        encodeCar(snapshot.guest, into: &writer)

        if let result = snapshot.matchResult {
            encodeMatchResult(result, into: &writer)
        }
    }

    static func decodeSnapshot(from reader: inout BinaryReader) -> PKStateSnapshotPacket? {
        guard let tick = reader.readUInt32(),
              let lastSeq = reader.readUInt32(),
              let collisionCount = reader.readUInt16(),
              let presenceFlags = reader.readUInt8(),
              (presenceFlags & ~0x03) == 0
        else {
            return nil
        }

        var collisionPoint: Vec2? = nil
        if (presenceFlags & (1 << 0)) != 0 {
            guard let cx = reader.readFloat32(), let cy = reader.readFloat32() else { return nil }
            collisionPoint = Vec2(x: Double(cx), y: Double(cy))
        }

        guard let host = decodeCar(from: &reader),
              let guest = decodeCar(from: &reader)
        else {
            return nil
        }

        var matchResult: PKMatchResult? = nil
        if (presenceFlags & (1 << 1)) != 0 {
            guard let decoded = decodeMatchResult(from: &reader) else { return nil }
            matchResult = decoded
        }

        return PKStateSnapshotPacket(
            tick: tick,
            lastProcessedGuestSeq: lastSeq,
            collisionCount: collisionCount,
            collisionPoint: collisionPoint,
            host: host,
            guest: guest,
            matchResult: matchResult
        )
    }

    // MARK: - PKGuestInputPacket

    static func encodeGuestInput(_ packet: PKGuestInputPacket, into writer: inout BinaryWriter) {
        writer.writeUInt32(packet.latestSequence)
        let clamped = packet.frames.prefix(PKGuestInputPacket.maxFrames)
        writer.writeUInt8(UInt8(clamped.count))
        for frame in clamped {
            writer.writeUInt16(UInt16(bitPattern: frame.steering))
            writer.writeUInt8(UInt8(bitPattern: frame.flickImpulse))
            writer.writeUInt8(frame.flags)
        }
    }

    static func decodeGuestInput(from reader: inout BinaryReader) -> PKGuestInputPacket? {
        guard let latestSeq = reader.readUInt32(),
              let count = reader.readUInt8(),
              Int(count) <= PKGuestInputPacket.maxFrames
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
        return PKGuestInputPacket(latestSequence: latestSeq, frames: frames)
    }

    // MARK: - PKMatchResult

    static func encodeMatchResult(_ result: PKMatchResult, into writer: inout BinaryWriter) {
        let winnerByte: UInt8 = switch result.winner {
        case .host: 1
        case .guest: 2
        case nil: 0
        }
        writer.writeUInt8(winnerByte)
        writer.writeUInt8(result.winMode == .driftScore30s ? 0 : 1)
        writer.writeUInt8(winReasonCode(result.reason))
        writer.writeUInt32(result.finishedAtTick)
        writer.writeUInt32(UInt32(bitPattern: Int32(clamping: result.hostScore)))
        writer.writeUInt32(UInt32(bitPattern: Int32(clamping: result.guestScore)))
        writer.writeUInt16(UInt16(clamping: result.hostMaxCombo))
        writer.writeUInt16(UInt16(clamping: result.guestMaxCombo))
        writer.writeFloat32(Float(result.hostElapsedTime))
        writer.writeFloat32(Float(result.guestElapsedTime))
        writer.writeFloat32(Float(result.hostProgress))
        writer.writeFloat32(Float(result.guestProgress))
        var finishBits: UInt8 = 0
        if result.hostFinishedTrack { finishBits |= 1 << 0 }
        if result.guestFinishedTrack { finishBits |= 1 << 1 }
        writer.writeUInt8(finishBits)
        writer.writeUInt16(UInt16(clamping: result.collisionCount))
        writer.writeUInt16(UInt16(clamping: result.hostApexCount))
        writer.writeUInt16(UInt16(clamping: result.guestApexCount))
    }

    static func decodeMatchResult(from reader: inout BinaryReader) -> PKMatchResult? {
        guard let winnerByte = reader.readUInt8(), winnerByte <= 2,
              let winModeByte = reader.readUInt8(), winModeByte <= 1,
              let reasonByte = reader.readUInt8(),
              let reason = winReason(from: reasonByte),
              let finishedAtTick = reader.readUInt32(),
              let rawHostScore = reader.readUInt32(),
              let rawGuestScore = reader.readUInt32(),
              let hostMaxCombo = reader.readUInt16(),
              let guestMaxCombo = reader.readUInt16(),
              let hostElapsed = reader.readFloat32(),
              let guestElapsed = reader.readFloat32(),
              let hostProgress = reader.readFloat32(),
              let guestProgress = reader.readFloat32(),
              let finishBits = reader.readUInt8(), (finishBits & ~0x03) == 0,
              let collisionCount = reader.readUInt16(),
              let hostApexCount = reader.readUInt16(),
              let guestApexCount = reader.readUInt16()
        else {
            return nil
        }

        let winner: PKPlayerSlot? = switch winnerByte {
        case 1: .host
        case 2: .guest
        default: nil
        }
        return PKMatchResult(
            winner: winner,
            winMode: winModeByte == 0 ? .driftScore30s : .timeTrial,
            reason: reason,
            finishedAtTick: finishedAtTick,
            hostScore: Int(Int32(bitPattern: rawHostScore)),
            guestScore: Int(Int32(bitPattern: rawGuestScore)),
            hostMaxCombo: Int(hostMaxCombo),
            guestMaxCombo: Int(guestMaxCombo),
            hostElapsedTime: Double(hostElapsed),
            guestElapsedTime: Double(guestElapsed),
            hostProgress: Double(hostProgress),
            guestProgress: Double(guestProgress),
            hostFinishedTrack: (finishBits & (1 << 0)) != 0,
            guestFinishedTrack: (finishBits & (1 << 1)) != 0,
            collisionCount: Int(collisionCount),
            hostApexCount: Int(hostApexCount),
            guestApexCount: Int(guestApexCount)
        )
    }

    // MARK: - Private Car Helpers

    private static func encodeCar(_ car: PKCarSnapshot, into writer: inout BinaryWriter) {
        writer.writeFloat32(Float(car.position.x))
        writer.writeFloat32(Float(car.position.y))
        writer.writeFloat32(Float(car.carHeading))
        writer.writeFloat32(Float(car.velocityAngle))
        writer.writeFloat32(Float(car.slipAngle))
        writer.writeFloat32(Float(car.speed))
        writer.writeFloat32(Float(car.grip))
        writer.writeUInt32(UInt32(bitPattern: Int32(clamping: car.score)))
        writer.writeUInt16(UInt16(clamping: car.combo))
        writer.writeUInt16(UInt16(clamping: car.maxCombo))
        writer.writeUInt16(UInt16(clamping: car.apexCount))
        writer.writeFloat32(Float(car.elapsedTime))
        writer.writeFloat32(Float(car.progress))
        let chargeByte = UInt8((Math2D.clamp(car.nitroCharge, min: 0, max: 1) * 255.0).rounded())
        let remNorm = Math2D.clamp(car.nitroRemaining / maxNitroRemainingSeconds, min: 0, max: 1)
        let remByte = UInt8((remNorm * 255.0).rounded())
        writer.writeUInt8(chargeByte)
        writer.writeUInt8(remByte)
        writer.writeUInt8(car.flags)
    }

    private static func decodeCar(from reader: inout BinaryReader) -> PKCarSnapshot? {
        guard let px = reader.readFloat32(),
              let py = reader.readFloat32(),
              let heading = reader.readFloat32(),
              let velAngle = reader.readFloat32(),
              let slip = reader.readFloat32(),
              let speed = reader.readFloat32(),
              let grip = reader.readFloat32(),
              let rawScore = reader.readUInt32(),
              let combo = reader.readUInt16(),
              let maxCombo = reader.readUInt16(),
              let apexCount = reader.readUInt16(),
              let elapsed = reader.readFloat32(),
              let progress = reader.readFloat32(),
              let chargeByte = reader.readUInt8(),
              let remByte = reader.readUInt8(),
              let flags = reader.readUInt8()
        else {
            return nil
        }
        return PKCarSnapshot(
            position: Vec2(x: Double(px), y: Double(py)),
            carHeading: Double(heading),
            velocityAngle: Double(velAngle),
            slipAngle: Double(slip),
            speed: Double(speed),
            grip: Double(grip),
            score: Int(Int32(bitPattern: rawScore)),
            combo: Int(combo),
            maxCombo: Int(maxCombo),
            apexCount: Int(apexCount),
            elapsedTime: Double(elapsed),
            progress: Double(progress),
            nitroCharge: Double(chargeByte) / 255.0,
            nitroRemaining: (Double(remByte) / 255.0) * maxNitroRemainingSeconds,
            flags: flags
        )
    }

    private static func winReasonCode(_ reason: PKWinReason) -> UInt8 {
        switch reason {
        case .higherScore: 0
        case .tieBreakMaxCombo: 1
        case .tieBreakDistance: 2
        case .fasterFinishTime: 3
        case .onlyFinisher: 4
        case .higherProgress: 5
        case .draw: 6
        }
    }

    private static func winReason(from code: UInt8) -> PKWinReason? {
        switch code {
        case 0: .higherScore
        case 1: .tieBreakMaxCombo
        case 2: .tieBreakDistance
        case 3: .fasterFinishTime
        case 4: .onlyFinisher
        case 5: .higherProgress
        case 6: .draw
        default: nil
        }
    }
}
