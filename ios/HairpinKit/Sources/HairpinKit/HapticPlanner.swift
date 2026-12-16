import Foundation

/// Semantic haptic cues emitted by the simulation and mapped to `WKHapticType` on watchOS.
/// Priority order: `nitroBoost > wallHit > apexKiss > driftStart > slideTexture`.
public enum HapticCue: Int, Sendable, Equatable, Comparable, Codable {
    case slideTexture = 1
    case driftStart = 2
    case apexKiss = 3
    case wallHit = 4
    case nitroBoost = 5

    public static func < (lhs: HapticCue, rhs: HapticCue) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

/// Throttles Taptic Engine events to 80–120ms intervals with a priority queue
/// so watchOS never rate-limits or drops high-priority road feedback.
public struct HapticPlanner: Sendable, Equatable {
    public let minInterval: Double
    private var lastEmitTime: Double
    private var pendingCue: HapticCue?

    public init(minInterval: Double = 0.095) {
        self.minInterval = Math2D.clamp(minInterval, min: 0.08, max: 0.12)
        self.lastEmitTime = -.infinity
        self.pendingCue = nil
    }

    public mutating func reset() {
        lastEmitTime = -.infinity
        pendingCue = nil
    }

    /// Enqueues a semantic cue, retaining only the highest-priority cue within a throttle window.
    public mutating func enqueue(_ cue: HapticCue) {
        if let existing = pendingCue {
            if cue > existing {
                pendingCue = cue
            }
        } else {
            pendingCue = cue
        }
    }

    /// Flushes the highest-priority pending cue if the throttle interval has elapsed.
    public mutating func flush(at now: Double) -> HapticCue? {
        guard let cue = pendingCue else { return nil }
        guard now - lastEmitTime >= minInterval else { return nil }
        pendingCue = nil
        lastEmitTime = now
        return cue
    }
}
