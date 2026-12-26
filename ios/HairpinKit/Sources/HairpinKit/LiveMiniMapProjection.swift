import Foundation

/// Sampled point along the vertical bottom-to-top live mini-map track silhouette.
public struct LiveMiniMapSample: Equatable, Sendable {
    /// Normalized position in `[0, 1] x [0, 1]` where `y = 1` is start (bottom) and `y = 0` is finish (top).
    public let point: Vec2
    /// Track progress in `[0, 1]` (`distance / finishDistance`).
    public let progress: Double
    /// Road surface at this sample.
    public let surface: SurfaceType
    /// `true` when this sample lies inside a high-curvature hairpin/apex zone.
    public let isSharpHairpin: Bool

    public init(point: Vec2, progress: Double, surface: SurfaceType, isSharpHairpin: Bool) {
        self.point = point
        self.progress = progress
        self.surface = surface
        self.isSharpHairpin = isSharpHairpin
    }
}

/// Directional hairpin tick for the Apple Watch ultra-thin edge corner progress rail.
public struct LiveMiniMapHairpinTick: Equatable, Sendable, Identifiable {
    public let id: Int
    /// Peak progress in `[0, 1]` along the playable stage.
    public let progress: Double
    /// `-1` for left hairpin, `+1` for right hairpin.
    public let turnDirection: Double

    public init(id: Int, progress: Double, turnDirection: Double) {
        self.id = id
        self.progress = progress
        self.turnDirection = turnDirection
    }
}

/// Precomputed vertical bottom-to-top projection of a `DailyTouge` for 60fps in-race rendering.
/// Preserves horizontal proportionality (with a minimum horizontal span floor) so gentle S-curves
/// are not stretched into fake hairpins.
public struct LiveMiniMapData: Equatable, Sendable {
    public let samples: [LiveMiniMapSample]
    public let boostPadPoints: [Vec2]
    public let hairpinTicks: [LiveMiniMapHairpinTick]

    private let minX: Double
    private let spanX: Double
    private let minY: Double
    private let spanY: Double

    public init(
        samples: [LiveMiniMapSample],
        boostPadPoints: [Vec2],
        hairpinTicks: [LiveMiniMapHairpinTick],
        minX: Double,
        spanX: Double,
        minY: Double,
        spanY: Double
    ) {
        self.samples = samples
        self.boostPadPoints = boostPadPoints
        self.hairpinTicks = hairpinTicks
        self.minX = minX
        self.spanX = max(1e-6, spanX)
        self.minY = minY
        self.spanY = max(1e-6, spanY)
    }

    /// Maps any world-space point (player car, opponent, ghost) into `[0, 1] x [0, 1]` mini-map coordinates.
    /// `y = 1` corresponds to start (bottom) and `y = 0` to finish (top).
    public func mapWorldPoint(_ world: Vec2) -> Vec2 {
        let nx = Math2D.clamp((world.x - minX) / spanX, min: 0.0, max: 1.0)
        let ny = Math2D.clamp((world.y - minY) / spanY, min: 0.0, max: 1.0)
        return Vec2(x: nx, y: ny)
    }
}

public extension DailyTouge {
    /// Builds a precomputed vertical bottom-to-top live mini-map projection covering `startDistance...finishDistance`.
    func makeLiveMiniMapData(sampleCount: Int = 72) -> LiveMiniMapData {
        guard points.count >= 2, sampleCount >= 2 else {
            return LiveMiniMapData(
                samples: [],
                boostPadPoints: [],
                hairpinTicks: [],
                minX: 0,
                spanX: 1,
                minY: 0,
                spanY: 1
            )
        }

        let playableStart = min(max(0, startDistance), totalLength)
        let playableEnd = finishDistance > playableStart ? min(finishDistance, totalLength) : totalLength
        let playableSpan = max(1e-6, playableEnd - playableStart)

        var sampledPoints: [TrackPoint] = []
        sampledPoints.reserveCapacity(sampleCount)
        for i in 0..<sampleCount {
            let t = Double(i) / Double(sampleCount - 1)
            sampledPoints.append(sample(atDistance: playableStart + t * playableSpan))
        }

        var rawMinX = Double.infinity
        var rawMaxX = -Double.infinity
        var rawMinY = Double.infinity
        var rawMaxY = -Double.infinity
        for tp in sampledPoints {
            rawMinX = min(rawMinX, tp.position.x)
            rawMaxX = max(rawMaxX, tp.position.x)
            rawMinY = min(rawMinY, tp.position.y)
            rawMaxY = max(rawMaxY, tp.position.y)
        }

        let spanY = max(1e-6, rawMaxY - rawMinY)
        let rawSpanX = max(1e-6, rawMaxX - rawMinX)
        // Enforce a sensible minimum X span (~22% of Y span) centered on the track's horizontal midpoint
        // so nearly-straight tracks stay visually narrow instead of exaggerating tiny bends.
        let effectiveSpanX = max(rawSpanX, spanY * 0.22)
        let midX = (rawMinX + rawMaxX) * 0.5
        let effectiveMinX = midX - effectiveSpanX * 0.5

        func project(_ world: Vec2) -> Vec2 {
            Vec2(
                x: Math2D.clamp((world.x - effectiveMinX) / effectiveSpanX, min: 0.0, max: 1.0),
                y: Math2D.clamp((world.y - rawMinY) / spanY, min: 0.0, max: 1.0)
            )
        }

        let samples: [LiveMiniMapSample] = sampledPoints.map { tp in
            let d = tp.distance
            let isHairpin = apexZones.contains { d >= $0.startDistance && d <= $0.endDistance }
                || abs(tp.curvature) >= 0.0115
            return LiveMiniMapSample(
                point: project(tp.position),
                progress: Math2D.clamp((d - playableStart) / playableSpan, min: 0.0, max: 1.0),
                surface: tp.surface,
                isSharpHairpin: isHairpin
            )
        }

        let boostPadPoints: [Vec2] = boostPads
            .filter { $0.distance >= playableStart && $0.distance <= playableEnd }
            .map { project($0.centerPoint) }

        let hairpinTicks: [LiveMiniMapHairpinTick] = apexZones
            .filter { $0.peakDistance >= playableStart && $0.peakDistance <= playableEnd }
            .map { zone in
                LiveMiniMapHairpinTick(
                    id: zone.id,
                    progress: Math2D.clamp((zone.peakDistance - playableStart) / playableSpan, min: 0.0, max: 1.0),
                    turnDirection: zone.turnDirection < 0 ? -1.0 : 1.0
                )
            }

        return LiveMiniMapData(
            samples: samples,
            boostPadPoints: boostPadPoints,
            hairpinTicks: hairpinTicks,
            minX: effectiveMinX,
            spanX: effectiveSpanX,
            minY: rawMinY,
            spanY: spanY
        )
    }
}
