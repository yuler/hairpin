import Foundation

/// Outcome of validating local and remote PK lobby handshake packets before starting a match.
public enum PKHandshakeValidation: Equatable, Sendable {
    case valid
    case physicsVersionMismatch(local: UInt16, remote: UInt16)
    case stageSeedMismatch(local: UInt64, remote: UInt64)
    case stageSlotMismatch(local: String, remote: String)
    case winModeMismatch(local: PKWinMode, remote: PKWinMode)
    case duplicateSlot(PKPlayerSlot)

    public var isValid: Bool {
        self == .valid
    }
}

/// Tuning parameters for deterministic rollback simulation and redundant input networking.
public struct RollbackConfig: Equatable, Sendable {
    /// Maximum number of 60Hz ticks that can be rolled back (~333ms at 20 frames).
    public let maxRollbackFrames: Int
    /// Number of recent local input frames packed into each unreliable `PKInputBundlePacket` (1...5).
    public let redundancyWindow: Int
    /// Confirmed-tick interval between periodic state checksum exchanges.
    public let checksumIntervalTicks: UInt32

    public static let `default` = RollbackConfig()

    public init(
        maxRollbackFrames: Int = 20,
        redundancyWindow: Int = 5,
        checksumIntervalTicks: UInt32 = 30
    ) {
        self.maxRollbackFrames = max(1, maxRollbackFrames)
        self.redundancyWindow = min(max(1, redundancyWindow), PKInputBundlePacket.maxFrames)
        self.checksumIntervalTicks = max(1, checksumIntervalTicks)
    }
}

/// Output of stepping `RollbackSession` forward by one local 60Hz tick.
public struct RollbackAdvanceResult: Sendable {
    public let tick: UInt32
    public let outboundInputPacket: PKInputBundlePacket
    public let outboundChecksum: (tick: UInt32, value: UInt64)?
    public let stepEvents: MatchStepEvents
}

/// Output of ingesting a remote redundant input bundle into `RollbackSession`.
public struct RollbackReceiveResult: Sendable {
    public let acceptedFrames: Int
    public let rolledBackFrames: Int
    public let didExceedRollbackWindow: Bool
    public let outboundChecksum: (tick: UInt32, value: UInt64)?
    public let desyncDetected: Bool
}

/// Deterministic rollback netcode coordinator wrapping `MatchEngine`.
///
/// Both local and remote peers quantize inputs through `QuantizedSteeringInput` before stepping
/// `MatchEngine`, maintain bounded snapshot & input history for up to `maxRollbackFrames` ticks,
/// predict missing remote frames by repeating the last confirmed remote input, and replay
/// deterministically whenever late packets reveal a prediction mismatch.
public struct RollbackSession: Sendable {
    private static let maxStoredChecksums: Int = 16

    public let localSlot: PKPlayerSlot
    public let config: RollbackConfig

    public private(set) var engine: MatchEngine
    public private(set) var currentTick: UInt32 = 0
    public private(set) var confirmedTick: UInt32 = 0
    public private(set) var rollbackCount: Int = 0
    public private(set) var maxRollbackDepth: Int = 0
    public private(set) var desyncCount: Int = 0
    public private(set) var lastChecksum: (tick: UInt32, value: UInt64)? = nil

    // Bounded tick-indexed buffers pruned behind `currentRollbackFloor()`.
    private var snapshots: [UInt32: MatchSnapshot] = [:]
    private var localInputs: [UInt32: QuantizedSteeringInput] = [:]
    private var remoteConfirmedInputs: [UInt32: QuantizedSteeringInput] = [:]
    private var appliedRemoteInputs: [UInt32: QuantizedSteeringInput] = [:]
    private var fallbackRemoteInput: QuantizedSteeringInput = .neutral

    // Checksum tracking across confirmed ticks.
    private var localChecksums: [UInt32: UInt64] = [:]
    private var pendingRemoteChecksums: [UInt32: UInt64] = [:]
    private var lastEmittedChecksumTick: UInt32 = 0

    public init(
        engine: MatchEngine,
        localSlot: PKPlayerSlot,
        config: RollbackConfig = .default
    ) {
        self.engine = engine
        self.localSlot = localSlot
        self.config = config
        self.currentTick = engine.tick
        self.confirmedTick = engine.tick
    }

    /// Validates that local and remote peers agree on physics version, track seed/slot, win mode, and distinct slots.
    public static func validateHandshake(
        local: PKHandshakePacket,
        remote: PKHandshakePacket
    ) -> PKHandshakeValidation {
        if local.physicsVersion != remote.physicsVersion {
            return .physicsVersionMismatch(local: local.physicsVersion, remote: remote.physicsVersion)
        }
        if local.stageSeed != remote.stageSeed {
            return .stageSeedMismatch(local: local.stageSeed, remote: remote.stageSeed)
        }
        if local.stageSlotID != remote.stageSlotID {
            return .stageSlotMismatch(local: local.stageSlotID, remote: remote.stageSlotID)
        }
        if local.winMode != remote.winMode {
            return .winModeMismatch(local: local.winMode, remote: remote.winMode)
        }
        if local.slot == remote.slot {
            return .duplicateSlot(local.slot)
        }
        return .valid
    }

    /// Returns the locally recorded state checksum for `tick`, if still retained.
    public func checksum(for tick: UInt32) -> UInt64? {
        localChecksums[tick]
    }

    /// Quantizes local input, saves a pre-step snapshot, advances `MatchEngine` by one fixed tick,
    /// and returns the redundant outbound input bundle and any newly confirmed checksum.
    @discardableResult
    public mutating func advanceLocalTick(input: SteeringFrame) -> RollbackAdvanceResult {
        if engine.isFinished {
            let bundle = currentTick > 0
                ? makeInputBundle(latestTick: currentTick - 1)
                : PKInputBundlePacket(latestTick: 0, frames: [])
            let events = MatchStepEvents(
                tick: engine.tick,
                hostHaptic: nil,
                guestHaptic: nil,
                collision: nil,
                matchResult: engine.matchResult
            )
            return RollbackAdvanceResult(
                tick: currentTick,
                outboundInputPacket: bundle,
                outboundChecksum: nil,
                stepEvents: events
            )
        }

        let inputTick = currentTick
        let quantizedLocal = QuantizedSteeringInput(from: input)
        localInputs[inputTick] = quantizedLocal

        let remoteInput = remoteConfirmedInputs[inputTick] ?? predictedRemoteInput(for: inputTick)
        appliedRemoteInputs[inputTick] = remoteInput
        snapshots[inputTick] = engine.makeSnapshot()

        let events = stepEngine(localInput: quantizedLocal, remoteInput: remoteInput)
        currentTick = engine.tick
        recordChecksumIfDue(for: currentTick)

        _ = advanceConfirmedTickAndVerifyChecksums()
        let outboundChecksum = popDueConfirmedChecksum()
        pruneHistory()

        return RollbackAdvanceResult(
            tick: currentTick,
            outboundInputPacket: makeInputBundle(latestTick: inputTick),
            outboundChecksum: outboundChecksum,
            stepEvents: events
        )
    }

    /// Ingests a remote redundant input bundle, rolls back and replays deterministically if any
    /// newly confirmed frame diverges from the local prediction, and advances `confirmedTick`.
    @discardableResult
    public mutating func receiveRemoteBundle(_ bundle: PKInputBundlePacket) -> RollbackReceiveResult {
        let floor = currentRollbackFloor()
        var acceptedFrames = 0
        var earliestDivergence: UInt32? = nil
        var didExceedWindow = false

        for (offset, frame) in bundle.frames.enumerated() {
            let uOffset = UInt32(offset)
            guard bundle.latestTick >= uOffset else { break }
            let frameTick = bundle.latestTick - uOffset

            if frameTick < floor {
                if frameTick >= confirmedTick && frameTick < currentTick && remoteConfirmedInputs[frameTick] == nil {
                    didExceedWindow = true
                }
                continue
            }

            if remoteConfirmedInputs[frameTick] != nil {
                continue
            }

            remoteConfirmedInputs[frameTick] = frame
            acceptedFrames += 1

            if frameTick < currentTick, appliedRemoteInputs[frameTick] != frame {
                if let existing = earliestDivergence {
                    earliestDivergence = min(existing, frameTick)
                } else {
                    earliestDivergence = frameTick
                }
            }
        }

        var rolledBackFrames = 0
        if let divergenceTick = earliestDivergence {
            let depth = Int(currentTick - divergenceTick)
            if depth <= config.maxRollbackFrames, let snapshot = snapshots[divergenceTick] {
                engine.restore(from: snapshot)
                let targetTick = currentTick
                for tick in divergenceTick..<targetTick {
                    if engine.isFinished { break }
                    snapshots[tick] = engine.makeSnapshot()
                    let localInput = localInputs[tick] ?? .neutral
                    let remoteInput = remoteConfirmedInputs[tick] ?? predictedRemoteInput(for: tick)
                    appliedRemoteInputs[tick] = remoteInput
                    _ = stepEngine(localInput: localInput, remoteInput: remoteInput)
                    recordChecksumIfDue(for: engine.tick)
                }
                currentTick = engine.tick
                rolledBackFrames = depth
                rollbackCount += 1
                maxRollbackDepth = max(maxRollbackDepth, depth)
            } else {
                didExceedWindow = true
            }
        }

        let desyncDetected = advanceConfirmedTickAndVerifyChecksums()
        let outboundChecksum = popDueConfirmedChecksum()
        pruneHistory()

        return RollbackReceiveResult(
            acceptedFrames: acceptedFrames,
            rolledBackFrames: rolledBackFrames,
            didExceedRollbackWindow: didExceedWindow,
            outboundChecksum: outboundChecksum,
            desyncDetected: desyncDetected
        )
    }

    /// Compares a remote peer's periodic state checksum for `tick` against our confirmed local checksum.
    /// Returns `false` and increments `desyncCount` when a confirmed mismatch is detected.
    @discardableResult
    public mutating func receiveRemoteChecksum(tick: UInt32, value: UInt64) -> Bool {
        if confirmedTick >= tick {
            guard let localValue = localChecksums[tick] else {
                return true
            }
            if localValue != value {
                desyncCount += 1
                return false
            }
            return true
        }

        // Remote is ahead of our confirmed tick; defer verification until `confirmedTick >= tick`.
        pendingRemoteChecksums[tick] = value
        return true
    }

    // MARK: - Private Helpers

    private mutating func stepEngine(
        localInput: QuantizedSteeringInput,
        remoteInput: QuantizedSteeringInput
    ) -> MatchStepEvents {
        let localFrame = localInput.toSteeringFrame()
        let remoteFrame = remoteInput.toSteeringFrame()
        switch localSlot {
        case .host:
            return engine.stepFixed(hostInput: localFrame, guestInput: remoteFrame)
        case .guest:
            return engine.stepFixed(hostInput: remoteFrame, guestInput: localFrame)
        }
    }

    private func predictedRemoteInput(for tick: UInt32) -> QuantizedSteeringInput {
        guard tick > 0 else { return fallbackRemoteInput }
        let floor = currentRollbackFloor()
        var cursor = tick - 1
        while true {
            if let confirmed = remoteConfirmedInputs[cursor] {
                return confirmed
            }
            if cursor <= floor || cursor == 0 {
                break
            }
            cursor -= 1
        }
        return fallbackRemoteInput
    }

    private func makeInputBundle(latestTick: UInt32) -> PKInputBundlePacket {
        var frames: [QuantizedSteeringInput] = []
        frames.reserveCapacity(config.redundancyWindow)
        for offset in 0..<config.redundancyWindow {
            let uOffset = UInt32(offset)
            guard latestTick >= uOffset else { break }
            let tick = latestTick - uOffset
            guard let input = localInputs[tick] else { break }
            frames.append(input)
        }
        return PKInputBundlePacket(latestTick: latestTick, frames: frames)
    }

    private mutating func recordChecksumIfDue(for tick: UInt32) {
        guard tick > 0, tick % config.checksumIntervalTicks == 0 else { return }
        localChecksums[tick] = engine.stateChecksum()
    }

    private mutating func advanceConfirmedTickAndVerifyChecksums() -> Bool {
        while confirmedTick < currentTick,
              localInputs[confirmedTick] != nil,
              remoteConfirmedInputs[confirmedTick] != nil {
            confirmedTick += 1
        }

        var detectedDesync = false
        let readyTicks = pendingRemoteChecksums.keys.filter { $0 <= confirmedTick }.sorted()
        for tick in readyTicks {
            guard let remoteValue = pendingRemoteChecksums.removeValue(forKey: tick),
                  let localValue = localChecksums[tick]
            else {
                continue
            }
            if localValue != remoteValue {
                desyncCount += 1
                detectedDesync = true
            }
        }
        return detectedDesync
    }

    private mutating func popDueConfirmedChecksum() -> (tick: UInt32, value: UInt64)? {
        let interval = config.checksumIntervalTicks
        let latestDue = (confirmedTick / interval) * interval
        guard latestDue > lastEmittedChecksumTick,
              let value = localChecksums[latestDue]
        else {
            return nil
        }
        lastEmittedChecksumTick = latestDue
        let sample = (tick: latestDue, value: value)
        lastChecksum = sample
        return sample
    }

    private func currentRollbackFloor() -> UInt32 {
        let retention = UInt32(config.maxRollbackFrames + 2)
        return currentTick > retention ? currentTick - retention : 0
    }

    private mutating func pruneHistory() {
        let floor = currentRollbackFloor()
        guard floor > 0 else { return }

        // Preserve the most recent confirmed remote input being pruned so predictions remain accurate.
        let prunedRemoteTicks = remoteConfirmedInputs.keys.filter { $0 < floor }.sorted()
        if let latestPruned = prunedRemoteTicks.last,
           let lastConfirmed = remoteConfirmedInputs[latestPruned] {
            fallbackRemoteInput = lastConfirmed
        }

        for tick in snapshots.keys where tick < floor {
            snapshots.removeValue(forKey: tick)
        }
        for tick in localInputs.keys where tick < floor {
            localInputs.removeValue(forKey: tick)
        }
        for tick in remoteConfirmedInputs.keys where tick < floor {
            remoteConfirmedInputs.removeValue(forKey: tick)
        }
        for tick in appliedRemoteInputs.keys where tick < floor {
            appliedRemoteInputs.removeValue(forKey: tick)
        }

        if localChecksums.count > Self.maxStoredChecksums {
            let sortedTicks = localChecksums.keys.sorted()
            let removeCount = sortedTicks.count - Self.maxStoredChecksums
            for tick in sortedTicks.prefix(removeCount) {
                localChecksums.removeValue(forKey: tick)
            }
        }
    }
}
