import Foundation

/// Stores independent 30s Score Attack personal bests split by `(slotID, InputSource)`.
public struct PersonalBestStore: Codable, Equatable, Sendable {
    /// Storage keyed by `slotID` -> `InputSource.rawValue` -> `SyncedBestRecord`.
    public private(set) var recordsBySlot: [String: [String: SyncedBestRecord]]

    private enum CodingKeys: String, CodingKey {
        case recordsBySlot
    }

    public init(recordsBySlot: [String: [String: SyncedBestRecord]] = [:]) {
        self.recordsBySlot = recordsBySlot
    }

    /// Migrates a legacy `[slotID: SyncedBestRecord]` map into per-`InputSource` storage.
    public init(
        legacyRecords: [String: SyncedBestRecord],
        defaultSource: InputSource? = nil
    ) {
        var mapped: [String: [String: SyncedBestRecord]] = [:]
        for (slotID, rec) in legacyRecords {
            let source = defaultSource ?? rec.inputSource
            let normalized = SyncedBestRecord(
                slotID: rec.slotID,
                bestScore: rec.bestScore,
                bestTrace: rec.bestTrace,
                updatedAt: rec.updatedAt,
                inputSource: source
            )
            mapped[slotID, default: [:]][source.rawValue] = normalized
        }
        self.recordsBySlot = mapped
    }

    public init(from decoder: Decoder) throws {
        // Primary format: `{ "recordsBySlot": { "<slotID>": { "<inputSource>": SyncedBestRecord } } }`.
        if let container = try? decoder.container(keyedBy: CodingKeys.self),
           let nested = try container.decodeIfPresent([String: [String: SyncedBestRecord]].self, forKey: .recordsBySlot) {
            self.init(recordsBySlot: nested)
            return
        }

        // Legacy fallback: flat `[slotID: SyncedBestRecord]` dictionary.
        let single = try decoder.singleValueContainer()
        if let legacy = try? single.decode([String: SyncedBestRecord].self) {
            self.init(legacyRecords: legacy)
            return
        }

        self.init(recordsBySlot: [:])
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(recordsBySlot, forKey: .recordsBySlot)
    }

    /// Returns the personal best for the exact `(slotID, source)` pair, if any.
    public func record(for slotID: String, source: InputSource) -> SyncedBestRecord? {
        recordsBySlot[slotID]?[source.rawValue]
    }

    /// Returns all recorded personal bests for `slotID`, keyed by `InputSource`.
    public func allRecords(for slotID: String) -> [InputSource: SyncedBestRecord] {
        guard let bySource = recordsBySlot[slotID] else { return [:] }
        var result: [InputSource: SyncedBestRecord] = [:]
        for (raw, rec) in bySource {
            if let source = InputSource(rawValue: raw) {
                result[source] = rec
            }
        }
        return result
    }

    /// Returns the highest-scoring record across all `InputSource`s for `slotID`.
    public func highestRecord(for slotID: String) -> SyncedBestRecord? {
        recordsBySlot[slotID]?.values.max { lhs, rhs in
            if lhs.bestScore != rhs.bestScore {
                return lhs.bestScore < rhs.bestScore
            }
            return lhs.updatedAt < rhs.updatedAt
        }
    }

    /// Records a run score for `(slotID, source)`. Returns `true` if it beats the previous PB for that exact source.
    @discardableResult
    public mutating func recordScore(
        slotID: String,
        source: InputSource,
        score: Int,
        trace: [TraceSample],
        updatedAt: TimeInterval = Date().timeIntervalSince1970
    ) -> Bool {
        let existing = recordsBySlot[slotID]?[source.rawValue]
        let isNewBest = existing == nil || score > (existing?.bestScore ?? 0)
        if isNewBest {
            let record = SyncedBestRecord(
                slotID: slotID,
                bestScore: score,
                bestTrace: trace,
                updatedAt: updatedAt,
                inputSource: source
            )
            recordsBySlot[slotID, default: [:]][source.rawValue] = record
        }
        return isNewBest
    }

    /// Merges two stores independently per `(slotID, inputSource)` by highest score.
    public func merging(incoming: PersonalBestStore) -> PersonalBestStore {
        var merged = recordsBySlot
        for (slotID, incomingSources) in incoming.recordsBySlot {
            var slotMap = merged[slotID] ?? [:]
            for (sourceKey, candidate) in incomingSources {
                if let existing = slotMap[sourceKey] {
                    if candidate.bestScore > existing.bestScore
                        || (candidate.bestScore == existing.bestScore && candidate.updatedAt > existing.updatedAt) {
                        slotMap[sourceKey] = candidate
                    }
                } else {
                    slotMap[sourceKey] = candidate
                }
            }
            merged[slotID] = slotMap
        }
        return PersonalBestStore(recordsBySlot: merged)
    }

    /// Exports a flat `[slotID: SyncedBestRecord]` containing the highest record for each slot (legacy sync compatibility).
    public func legacyFlatRecords(filtering sources: Set<InputSource>? = nil) -> [String: SyncedBestRecord] {
        var result: [String: SyncedBestRecord] = [:]
        for (slotID, bySource) in recordsBySlot {
            let candidates = bySource.values.filter { rec in
                guard let sources else { return true }
                return sources.contains(rec.inputSource)
            }
            if let best = candidates.max(by: { lhs, rhs in
                lhs.bestScore != rhs.bestScore ? lhs.bestScore < rhs.bestScore : lhs.updatedAt < rhs.updatedAt
            }) {
                result[slotID] = best
            }
        }
        return result
    }
}
