import Foundation

/// Discrete lane-count road geometry model shared across Campaign, Daily Touge,
/// Curated Stages, PK, and iPhone/Watch renderers.
public enum TrackLaneMetrics {
    /// Width of a single driving lane in world units (~1.71x car width of 14u).
    public static let laneWidth: Double = 24.0

    /// Guardrail clearance margin added on each side of the drivable lanes.
    public static let shoulderMargin: Double = 2.0

    public static let minLanes: Int = 2
    public static let maxLanes: Int = 5

    /// Road half-width for a discrete lane count (`2...5`):
    /// - 2 lanes: `26.0` (total `52u`)
    /// - 3 lanes: `38.0` (total `76u`, new default ~19% wider than legacy `64u`)
    /// - 4 lanes: `50.0` (total `100u`)
    /// - 5 lanes: `62.0` (total `124u`)
    public static func halfWidth(forLanes lanes: Int) -> Double {
        let clamped = max(minLanes, min(maxLanes, lanes))
        return Double(clamped) * (laneWidth * 0.5) + shoulderMargin
    }

    /// Continuous lane count corresponding to a road half-width.
    public static func continuousLanes(forHalfWidth halfWidth: Double) -> Double {
        let drivableHalf = max(laneWidth * 0.5, halfWidth - shoulderMargin)
        return drivableHalf / (laneWidth * 0.5)
    }

    /// Signed lateral offset from track centerline for `laneIndex` (`0..<laneCount`, left to right).
    public static func laneCenterOffset(laneIndex: Int, laneCount: Int) -> Double {
        let count = max(1, laneCount)
        let clampedIndex = max(0, min(count - 1, laneIndex))
        let centerIndex = Double(count - 1) * 0.5
        return (Double(clampedIndex) - centerIndex) * laneWidth
    }

    /// Lateral offset for an obstacle centered in the outermost lane on `side` (`-1` left, `+1` right).
    public static func outerLaneCenterOffset(side: Double, halfWidth: Double) -> Double {
        let dir: Double = side >= 0 ? 1.0 : -1.0
        let drivableHalf = max(laneWidth * 0.5, halfWidth - shoulderMargin)
        let target = max(6.0, drivableHalf - laneWidth * 0.5)
        return dir * target
    }

    /// Boost pad width aligned cleanly to a single lane.
    public static func boostPadWidth(forHalfWidth halfWidth: Double) -> Double {
        min(laneWidth * 0.85, halfWidth * 0.82)
    }

    /// Subtle adaptive camera scale multiplier (`1.0` for 2–4 lanes, smoothly easing to `0.95` on 5-lane stretches)
    /// so players feel the ~15–20% wider road while keeping 5-lane curves readable on Apple Watch and iPhone.
    public static func cameraZoomFactor(forHalfWidth halfWidth: Double) -> Double {
        let fourLaneHW = Self.halfWidth(forLanes: 4)
        let fiveLaneHW = Self.halfWidth(forLanes: 5)
        guard halfWidth > fourLaneHW else { return 1.0 }
        let t = Math2D.clamp((halfWidth - fourLaneHW) / max(1.0, fiveLaneHW - fourLaneHW), min: 0.0, max: 1.0)
        let smoothT = t * t * (3.0 - 2.0 * t)
        return Math2D.lerp(1.0, 0.95, t: smoothT)
    }

    /// Signed lateral offsets of internal lane dividers for a discrete integer lane count (`2...5`).
    /// - 2 lanes: `[0]`
    /// - 3 lanes: `[-12, +12]`
    /// - 4 lanes: `[-24, 0, +24]`
    /// - 5 lanes: `[-36, -12, +12, +36]`
    public static func dividerOffsets(forLanes lanes: Int) -> [Double] {
        let count = max(minLanes, min(maxLanes, lanes))
        guard count >= 2 else { return [] }
        let halfTotal = Double(count) * laneWidth * 0.5
        return (1..<count).map { idx in
            -halfTotal + Double(idx) * laneWidth
        }
    }

    /// Builds a smooth progressive half-width series across `pointCount` samples from ordered lane stages
    /// (e.g. `[4, 3, 2]` or `[5, 4]`), keeping start lead-in at the opening stage and runoff at the final stage.
    public static func buildProgressiveHalfWidths(
        pointCount: Int,
        stages: [Int],
        leadInPoints: Int = 24,
        runoffPoints: Int = 44,
        smoothingRadius: Int = 9
    ) -> [Double] {
        guard pointCount > 0 else { return [] }
        let cleanStages = stages.isEmpty ? [3] : stages
        if cleanStages.count == 1 {
            return Array(repeating: halfWidth(forLanes: cleanStages[0]), count: pointCount)
        }

        let playableStart = min(pointCount - 1, max(0, leadInPoints))
        let playableEnd = max(playableStart + 1, pointCount - max(0, runoffPoints))
        let playableSpan = max(1, playableEnd - playableStart)

        var raw = Array(repeating: halfWidth(forLanes: cleanStages[0]), count: pointCount)
        for i in 0..<pointCount {
            if i < playableStart {
                raw[i] = halfWidth(forLanes: cleanStages[0])
            } else if i >= playableEnd {
                raw[i] = halfWidth(forLanes: cleanStages[cleanStages.count - 1])
            } else {
                let progress = Double(i - playableStart) / Double(playableSpan)
                let stageIdx = min(cleanStages.count - 1, Int(progress * Double(cleanStages.count)))
                raw[i] = halfWidth(forLanes: cleanStages[stageIdx])
            }
        }

        guard smoothingRadius > 0, pointCount > 2 else { return raw }
        var smoothed = raw
        for i in 0..<pointCount {
            let lo = max(0, i - smoothingRadius)
            let hi = min(pointCount - 1, i + smoothingRadius)
            var sum = 0.0
            for j in lo...hi {
                sum += raw[j]
            }
            smoothed[i] = sum / Double(hi - lo + 1)
        }
        return smoothed
    }

    /// Returns `true` when the track half-width is actively tapering around `index`,
    /// used to keep narrowing throats free of road obstacles and to draw merge warning cues.
    public static func isInNarrowingTransition(
        points: [TrackPoint],
        index: Int,
        window: Int = 8,
        threshold: Double = 2.5
    ) -> Bool {
        guard points.count > 2 else { return false }
        let lo = max(0, index - window)
        let hi = min(points.count - 1, index + window)
        return (points[lo].halfWidth - points[hi].halfWidth) >= threshold
    }
}
