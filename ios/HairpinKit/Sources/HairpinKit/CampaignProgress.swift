import Foundation

/// Per-level persistent record for the 50-level Campaign.
/// Unlock & star rating are shared between Apple Watch and iPhone Remote Control,
/// while Watch-standalone and Remote-Control best finish times are tracked separately.
public struct CampaignLevelRecord: Codable, Equatable, Sendable {
    public let levelNumber: Int
    public var bestStars: Int
    public var watchBestTime: Double?
    public var remoteBestTime: Double?
    public var bestTrace: [TraceSample]
    public var bestGhost: GhostRecording?
    public var updatedAt: TimeInterval

    public init(
        levelNumber: Int,
        bestStars: Int = 0,
        watchBestTime: Double? = nil,
        remoteBestTime: Double? = nil,
        bestTrace: [TraceSample] = [],
        bestGhost: GhostRecording? = nil,
        updatedAt: TimeInterval = 0
    ) {
        self.levelNumber = levelNumber
        self.bestStars = max(0, min(3, bestStars))
        self.watchBestTime = watchBestTime
        self.remoteBestTime = remoteBestTime
        self.bestTrace = bestTrace
        self.bestGhost = bestGhost
        self.updatedAt = updatedAt
    }

    /// Fastest finish time across both Watch standalone and iPhone Remote Control.
    public var overallBestTime: Double? {
        switch (watchBestTime, remoteBestTime) {
        case let (w?, r?): return min(w, r)
        case let (w?, nil): return w
        case let (nil, r?): return r
        case (nil, nil): return nil
        }
    }

    public func merging(incoming: CampaignLevelRecord) -> CampaignLevelRecord {
        let mergedStars = max(bestStars, incoming.bestStars)
        let mergedWatch: Double? = Self.minOptional(watchBestTime, incoming.watchBestTime)
        let mergedRemote: Double? = Self.minOptional(remoteBestTime, incoming.remoteBestTime)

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

    /// Records a completed Time Trial run and returns `(isNewBestTime, starsEarned, unlockedNext)`.
    @discardableResult
    public mutating func recordCompletion(
        levelNumber: Int,
        elapsedTime: Double,
        trace: [TraceSample],
        ghost: GhostRecording? = nil,
        isRemote: Bool,
        now: TimeInterval = Date().timeIntervalSince1970
    ) -> (isNewBestTime: Bool, starsEarned: Int, unlockedNext: Bool) {
        let lvl = CampaignCatalog.level(levelNumber)
        let starsEarned = lvl.starThresholds.stars(for: elapsedTime)
        var existing = records[levelNumber] ?? CampaignLevelRecord(levelNumber: levelNumber)

        let prevDeviceTime = isRemote ? existing.remoteBestTime : existing.watchBestTime
        let isNewBestTime = prevDeviceTime == nil || elapsedTime < (prevDeviceTime ?? .infinity)

        if isNewBestTime {
            if isRemote {
                existing.remoteBestTime = elapsedTime
            } else {
                existing.watchBestTime = elapsedTime
            }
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
