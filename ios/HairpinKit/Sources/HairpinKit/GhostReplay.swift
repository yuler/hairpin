import Foundation

/// Single sampled car pose along a Time Trial ghost replay.
public struct GhostFrame: Codable, Equatable, Sendable {
    public let time: Double
    public let x: Double
    public let y: Double
    public let heading: Double

    public init(time: Double, x: Double, y: Double, heading: Double) {
        self.time = time
        self.x = x
        self.y = y
        self.heading = heading
    }

    public var position: Vec2 {
        Vec2(x: x, y: y)
    }
}

/// Compact ~8Hz Personal Best ghost replay with smooth linear + angular interpolation.
public struct GhostRecording: Codable, Equatable, Sendable {
    public let frames: [GhostFrame]

    public init(frames: [GhostFrame]) {
        self.frames = frames
    }

    public var isEmpty: Bool {
        frames.isEmpty
    }

    public var duration: Double {
        frames.last?.time ?? 0
    }

    /// Interpolates the ghost car pose at `time` seconds, or `nil` if empty or past the finish.
    public func sample(at time: Double) -> GhostFrame? {
        guard let first = frames.first, let last = frames.last else { return nil }
        if time <= first.time { return first }
        if time >= last.time { return last }

        var lo = 0
        var hi = frames.count - 1
        while lo < hi {
            let mid = (lo + hi) / 2
            if frames[mid].time < time {
                lo = mid + 1
            } else {
                hi = mid
            }
        }
        guard lo > 0 else { return first }
        let a = frames[lo - 1]
        let b = frames[lo]
        let span = max(1e-6, b.time - a.time)
        let t = Math2D.clamp((time - a.time) / span, min: 0, max: 1)

        let ix = Math2D.lerp(a.x, b.x, t: t)
        let iy = Math2D.lerp(a.y, b.y, t: t)
        let dHeading = Math2D.normalizeAngle(b.heading - a.heading)
        let iHeading = Math2D.normalizeAngle(a.heading + dHeading * t)
        return GhostFrame(time: time, x: ix, y: iy, heading: iHeading)
    }
}
