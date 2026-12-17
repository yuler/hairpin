import Foundation

/// Per-level persistent record for the 50-level Campaign.
/// Unlock & star rating are shared across devices, while best finish times are tracked
/// independently per `InputSource` (touch / tilt / watch remote / watch crown / watch roll).
public struct CampaignLevelRecord: Codable, Equatable, Sendable {
    public let levelNumber: Int
    public var bestStars: Int
    public var watchBestTime: Double?
    public var remoteBestTime: Double?
    /// Independent best finish times keyed by `InputSource.rawValue`.
    public var bestTimesBySource: [String: Double]
    public var bestTrace: [TraceSample]
    public var bestGhost: GhostRecording?
    public var updatedAt: TimeInterval

    private enum CodingKeys: String, CodingKey {
        case levelNumber
        case bestStars
        case watchBestTime
        case remoteBestTime
        case bestTimesBySource
        case bestTrace
        case bestGhost
        case updatedAt
    }

    public init(
        levelNumber: Int,
        bestStars: Int = 0,
        watchBestTime: Double? = nil,
        remoteBestTime: Double? = nil,
        bestTimesBySource: [String: Double] = [:],
        bestTrace: [TraceSample] = [],
        bestGhost: GhostRecording? = nil,
        updatedAt: TimeInterval = 0
    ) {
        self.levelNumber = levelNumber
        self.bestStars = max(0, min(3, bestStars))
        self.watchBestTime = watchBestTime
        self.remoteBestTime = remoteBestTime
        var normalized = bestTimesBySource
        if let watchBestTime, normalized[InputSource.watchCrown.rawValue] == nil && normalized[InputSource.watchRoll.rawValue] == nil {
            normalized[InputSource.watchCrown.rawValue] = watchBestTime
        }
        if let remoteBestTime, normalized[InputSource.watchRemote.rawValue] == nil {
            normalized[InputSource.watchRemote.rawValue] = remoteBestTime
        }
        self.bestTimesBySource = normalized
        self.bestTrace = bestTrace
        self.bestGhost = bestGhost
        self.updatedAt = updatedAt
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let levelNumber = try container.decode(Int.self, forKey: .levelNumber)
        let bestStars = try container.decodeIfPresent(Int.self, forKey: .bestStars) ?? 0
        let watchBestTime = try container.decodeIfPresent(Double.self, forKey: .watchBestTime)
        let remoteBestTime = try container.decodeIfPresent(Double.self, forKey: .remoteBestTime)
        let decodedBySource = try container.decodeIfPresent([String: Double].self, forKey: .bestTimesBySource) ?? [:]
        let bestTrace = try container.decodeIfPresent([TraceSample].self, forKey: .bestTrace) ?? []
        let bestGhost = try container.decodeIfPresent(GhostRecording.self, forKey: .bestGhost)
        let updatedAt = try container.decodeIfPresent(TimeInterval.self, forKey: .updatedAt) ?? 0
        self.init(
            levelNumber: levelNumber,
            bestStars: bestStars,
            watchBestTime: watchBestTime,
            remoteBestTime: remoteBestTime,
            bestTimesBySource: decodedBySource,
            bestTrace: bestTrace,
            bestGhost: bestGhost,
            updatedAt: updatedAt
        )
    }

    /// Best finish time for an exact `InputSource`, if recorded.
    public func bestTime(for source: InputSource) -> Double? {
        bestTimesBySource[source.rawValue]
    }

    /// Updates the best finish time for an exact `InputSource` and keeps legacy watch/remote mirrors in sync.
    public mutating func setBestTime(_ time: Double?, for source: InputSource) {
        bestTimesBySource[source.rawValue] = time
        switch source {
        case .watchCrown, .watchRoll:
            watchBestTime = Self.minOptional(
                bestTimesBySource[InputSource.watchCrown.rawValue],
                bestTimesBySource[InputSource.watchRoll.rawValue]
            )
        case .watchRemote:
            remoteBestTime = time
        case .phoneTouch, .phoneTilt:
            break
        }
    }

    /// Fastest finish time across all `InputSource`s.
    public var overallBestTime: Double? {
        var candidates = Array(bestTimesBySource.values)
        if let watchBestTime { candidates.append(watchBestTime) }
        if let remoteBestTime { candidates.append(remoteBestTime) }
        return candidates.min()
    }

    public func merging(incoming: CampaignLevelRecord) -> CampaignLevelRecord {
        let mergedStars = max(bestStars, incoming.bestStars)
        let mergedWatch: Double? = Self.minOptional(watchBestTime, incoming.watchBestTime)
        let mergedRemote: Double? = Self.minOptional(remoteBestTime, incoming.remoteBestTime)

        var mergedBySource = bestTimesBySource
        for (sourceKey, candidateTime) in incoming.bestTimesBySource {
            if let existingTime = mergedBySource[sourceKey] {
                mergedBySource[sourceKey] = min(existingTime, candidateTime)
            } else {
                mergedBySource[sourceKey] = candidateTime
            }
        }

        let incomingOverall = incoming.overallBestTime
        let localOverall = overallBestTime
        let useIncomingTrace: Bool
        switch (localOverall, incomingOverall) {
        case (nil, .some): useIncomingTrace = !incoming.bestTrace.isEmpty
        case let (l?, r?): useIncomingTrace = r < l && !incoming.bestTrace.isEmpty
        default: useIncomingTrace = bestTrace.isEmpty && !incoming.bestTrace.isEmpty
        }

        return CampaignLevelRecord(
            levelNumber: levelNumber,
            bestStars: mergedStars,
            watchBestTime: mergedWatch,
            remoteBestTime: mergedRemote,
            bestTimesBySource: mergedBySource,
            bestTrace: useIncomingTrace ? incoming.bestTrace : bestTrace,
            bestGhost: useIncomingTrace ? (incoming.bestGhost ?? bestGhost) : (bestGhost ?? incoming.bestGhost),
            updatedAt: max(updatedAt, incoming.updatedAt)
        )
    }

    private static func minOptional(_ a: Double?, _ b: Double?) -> Double? {
        switch (a, b) {
        case let (x?, y?): return min(x, y)
        case let (x?, nil): return x
        case let (nil, y?): return y
        case (nil, nil): return nil
        }
    }
}

/// Complete 50-level Campaign progress synced bidirectionally between Watch and iPhone.
public struct CampaignProgress: Codable, Equatable, Sendable {
    public var highestUnlockedLevel: Int
    public var records: [Int: CampaignLevelRecord]

    public init(
        highestUnlockedLevel: Int = 1,
        records: [Int: CampaignLevelRecord] = [:]
    ) {
        self.highestUnlockedLevel = max(1, min(CampaignCatalog.totalLevels, highestUnlockedLevel))
        self.records = records
    }

    public var totalStars: Int {
        records.values.reduce(0) { $0 + $1.bestStars }
    }

    public var maxPossibleStars: Int {
        CampaignCatalog.totalLevels * 3
    }

    public var clearedLevelCount: Int {
        records.values.filter { $0.bestStars > 0 }.count
    }

    public func isUnlocked(_ levelNumber: Int) -> Bool {
        levelNumber >= 1 && levelNumber <= highestUnlockedLevel
    }

    /// The primary "Continue" level shown on Home: highest unlocked level (1...50).
    public var continueLevelNumber: Int {
        max(1, min(CampaignCatalog.totalLevels, highestUnlockedLevel))
    }

    /// Records a completed Time Trial run for an explicit `InputSource` and returns `(isNewBestTime, starsEarned, unlockedNext)`.
    @discardableResult
    public mutating func recordCompletion(
        levelNumber: Int,
        elapsedTime: Double,
        trace: [TraceSample],
        ghost: GhostRecording? = nil,
        inputSource: InputSource,
        now: TimeInterval = Date().timeIntervalSince1970
    ) -> (isNewBestTime: Bool, starsEarned: Int, unlockedNext: Bool) {
        let lvl = CampaignCatalog.level(levelNumber)
        let starsEarned = lvl.starThresholds.stars(for: elapsedTime)
        var existing = records[levelNumber] ?? CampaignLevelRecord(levelNumber: levelNumber)

        let prevSourceTime = existing.bestTime(for: inputSource)
        let isNewBestTime = prevSourceTime == nil || elapsedTime < (prevSourceTime ?? .infinity)

        if isNewBestTime {
            existing.setBestTime(elapsedTime, for: inputSource)
            let overallPrev = existing.overallBestTime
            if overallPrev == nil || elapsedTime <= (overallPrev ?? .infinity) {
                existing.bestTrace = trace
                if let ghost, !ghost.isEmpty {
                    existing.bestGhost = ghost
                }
            }
        }

        existing.bestStars = max(existing.bestStars, starsEarned)
        existing.updatedAt = now
        records[levelNumber] = existing

        var unlockedNext = false
        if levelNumber >= highestUnlockedLevel && levelNumber < CampaignCatalog.totalLevels {
            highestUnlockedLevel = min(CampaignCatalog.totalLevels, levelNumber + 1)
            unlockedNext = true
        }

        return (isNewBestTime, starsEarned, unlockedNext)
    }

    /// Legacy overload recording a Watch standalone (`.watchCrown`) or Watch Remote (`.watchRemote`) completion.
    @discardableResult
    public mutating func recordCompletion(
        levelNumber: Int,
        elapsedTime: Double,
        trace: [TraceSample],
        ghost: GhostRecording? = nil,
        isRemote: Bool,
        now: TimeInterval = Date().timeIntervalSince1970
    ) -> (isNewBestTime: Bool, starsEarned: Int, unlockedNext: Bool) {
        recordCompletion(
            levelNumber: levelNumber,
            elapsedTime: elapsedTime,
            trace: trace,
            ghost: ghost,
            inputSource: isRemote ? .watchRemote : .watchCrown,
            now: now
        )
    }

    /// Monotonic merge: highest unlocked level + best stars + fastest device times.
    public func merging(incoming: CampaignProgress) -> CampaignProgress {
        var mergedRecords = records
        for (lvl, candidate) in incoming.records {
            if let existing = mergedRecords[lvl] {
                mergedRecords[lvl] = existing.merging(incoming: candidate)
            } else {
                mergedRecords[lvl] = candidate
            }
        }
        let maxUnlockedFromRecords = mergedRecords.values
            .filter { $0.bestStars > 0 }
            .map { min(CampaignCatalog.totalLevels, $0.levelNumber + 1) }
            .max() ?? 1
        let mergedHighest = max(highestUnlockedLevel, max(incoming.highestUnlockedLevel, maxUnlockedFromRecords))
        return CampaignProgress(highestUnlockedLevel: mergedHighest, records: mergedRecords)
    }
}
