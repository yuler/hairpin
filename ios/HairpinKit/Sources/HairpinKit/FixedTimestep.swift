import Foundation

/// Fixed-rate simulation constants shared by single-player fixed-step runs and 1v1 PK rollback.
public enum FixedTimestep {
    /// Deterministic simulation tick rate in Hz.
    public static let simulationRateHz: Int = 60
    /// Exact duration of a single fixed simulation tick (`1 / 60` s).
    public static let stepDt: Double = 1.0 / Double(simulationRateHz)
    /// Protocol-level physics version exchanged during PK lobby handshake.
    public static let physicsVersion: UInt16 = 1
}

/// Accumulates variable display frame deltas and emits exact `stepDt` simulation ticks,
/// exposing interpolation `alpha ∈ [0, 1]` for smooth visual rendering between ticks.
public struct FixedTimestepAccumulator: Sendable, Equatable {
    public let stepDt: Double
    public let maxFrameDt: Double
    public let maxStepsPerUpdate: Int
    public private(set) var accumulator: Double

    /// Normalized remainder in `[0, 1]` for interpolating render transforms between the previous and current tick.
    public var alpha: Double {
        guard stepDt > 0 else { return 0 }
        return Math2D.clamp(accumulator / stepDt, min: 0, max: 1)
    }

    public init(
        stepDt: Double = FixedTimestep.stepDt,
        maxFrameDt: Double = 1.0 / 15.0,
        maxStepsPerUpdate: Int = 8
    ) {
        self.stepDt = max(1.0 / 240.0, stepDt)
        self.maxFrameDt = max(self.stepDt, maxFrameDt)
        self.maxStepsPerUpdate = max(1, maxStepsPerUpdate)
        self.accumulator = 0
    }

    public mutating func reset() {
        accumulator = 0
    }

    /// Adds a display frame `deltaTime` and returns how many fixed ticks should be stepped now.
    @discardableResult
    public mutating func accumulate(deltaTime: Double) -> Int {
        guard deltaTime.isFinite, deltaTime > 0 else { return 0 }
        accumulator += min(deltaTime, maxFrameDt)

        var steps = 0
        while accumulator + 1e-12 >= stepDt && steps < maxStepsPerUpdate {
            accumulator = max(0, accumulator - stepDt)
            steps += 1
        }
        // Prevent spiral of death if a frame hitch exceeded `maxStepsPerUpdate`.
        if steps == maxStepsPerUpdate && accumulator >= stepDt {
            accumulator = accumulator.truncatingRemainder(dividingBy: stepDt)
        }
        return steps
    }

    /// Accumulates `deltaTime` and invokes `body` once per emitted fixed tick with exact `stepDt`.
    @discardableResult
    public mutating func advance(deltaTime: Double, _ body: (Double) -> Void) -> Int {
        let steps = accumulate(deltaTime: deltaTime)
        for _ in 0..<steps {
            body(stepDt)
        }
        return steps
    }
}
