import Foundation

/// Identifies a daily seeded touge by calendar date (`YYYYMMDD`).
public struct DailySeed: Sendable, Equatable, Hashable, Codable {
    public let rawValue: Int

    public init(rawValue: Int) {
        self.rawValue = rawValue
    }

    public init(year: Int, month: Int, day: Int) {
        self.rawValue = year * 10_000 + month * 100 + day
    }

    public static func forDate(_ date: Date, calendar: Calendar = .current) -> DailySeed {
        let comps = calendar.dateComponents([.year, .month, .day], from: date)
        return DailySeed(
            year: comps.year ?? 2026,
            month: comps.month ?? 1,
            day: comps.day ?? 1
        )
    }

    /// Compact `#MMDD` tag matching the Watch UI (e.g. `#1215`).
    public var shortTag: String {
        let mmdd = abs(rawValue) % 10_000
        let month = mmdd / 100
        let day = mmdd % 100
        return String(format: "#%02d%02d", month, day)
    }
}

public struct TrackPoint: Sendable, Equatable {
    public let position: Vec2
    public let tangent: Vec2
    public let normal: Vec2
    public let distance: Double
    public let curvature: Double
    public let halfWidth: Double
    public let surface: SurfaceType

    public init(
        position: Vec2,
        tangent: Vec2,
        normal: Vec2,
        distance: Double,
        curvature: Double,
        halfWidth: Double = DailyTouge.defaultHalfWidth,
        surface: SurfaceType = .asphalt
    ) {
        self.position = position
        self.tangent = tangent
        self.normal = normal
        self.distance = distance
        self.curvature = curvature
        self.halfWidth = halfWidth
        self.surface = surface
    }
}

/// Inner apex clipping zone along a hairpin or tight S-curve.
public struct ApexZone: Sendable, Equatable {
    public let id: Int
    /// `-1` for left turn (inner apex on left), `+1` for right turn (inner apex on right).
    public let turnDirection: Double
    public let startDistance: Double
    public let endDistance: Double
    public let peakDistance: Double
    public let peakPoint: Vec2
    public let innerArcPoints: [Vec2]
}

/// 0.5-second pre-corner visual cue shown ahead of a sharp bend.
public struct CornerWarning: Sendable, Equatable {
    public let apexID: Int
    /// `-1` for left hairpin, `+1` for right hairpin.
    public let turnDirection: Double
    public let triggerDistance: Double
    public let cornerDistance: Double
    public let anchorPoint: Vec2
    public let tangent: Vec2
}

public struct TrackQuery: Sendable, Equatable {
    public let segmentIndex: Int
    public let centerlinePoint: Vec2
    public let tangent: Vec2
    public let normal: Vec2
    /// Signed lateral offset along `normal` (positive = right of centerline).
    public let lateralOffset: Double
    public let distanceAlongTrack: Double
    /// Positive when inside the road, <= 0 when touching/past a guardrail.
    public let wallClearance: Double
    public let halfWidth: Double
    public let surface: SurfaceType
    public let progress: Double
    public let isPastFinish: Bool
    public let activeApex: ApexZone?
    public let upcomingWarning: CornerWarning?
    public let activeBoostPad: BoostPad?
}

/// Deterministic daily seeded 30-second mountain pass or segment-built campaign stage.
public struct DailyTouge: Sendable, Equatable {
    public let seed: DailySeed
    public let halfWidth: Double
    public let points: [TrackPoint]
    public let totalLength: Double
    /// Arc distance where the car spawns on the start line (`> 0` leaves visible rear road behind the car).
    public let startDistance: Double
    /// Arc distance of the checkered finish line (`<= totalLength`, leaving smooth post-finish runoff).
    public let finishDistance: Double
    public let apexZones: [ApexZone]
    public let cornerWarnings: [CornerWarning]
    public let boostPads: [BoostPad]
    public let obstacles: [TrackObstacle]
    /// Optional racing guide line shown on early onboarding levels.
    public let guideLinePoints: [Vec2]

    public static let defaultHalfWidth: Double = TrackLaneMetrics.halfWidth(forLanes: 3)
    public static let nominalSpeed: Double = 112.0
    /// Rear road apron behind the start line so the road behind the car is visible on launch.
    public static let defaultStartLeadIn: Double = 220.0

    public init(
        seed: DailySeed,
        halfWidth: Double = DailyTouge.defaultHalfWidth,
        points: [TrackPoint],
        startDistance: Double = 0,
        finishDistance: Double? = nil,
        apexZones: [ApexZone],
        cornerWarnings: [CornerWarning],
        boostPads: [BoostPad] = [],
        obstacles: [TrackObstacle] = [],
        guideLinePoints: [Vec2] = []
    ) {
        self.seed = seed
        self.halfWidth = halfWidth
        self.points = points
        let total = points.last?.distance ?? 0
        self.totalLength = total
        self.startDistance = Math2D.clamp(startDistance, min: 0, max: max(0, total * 0.4))
        self.finishDistance = finishDistance ?? (total * 0.86)
        self.apexZones = apexZones
        self.cornerWarnings = cornerWarnings
        self.boostPads = boostPads
        self.obstacles = obstacles
        self.guideLinePoints = guideLinePoints
    }

    /// Generates a continuous mountain pass scaled for `durationSeconds` (30s for PK, 60–300s for Score Attack)
    /// from `seed` and `profile`, including a rear lead-in behind the start line and post-finish runoff.
    public static func generate(
        seed: DailySeed,
        profile: TrackProfile = .dailyStandard,
        durationSeconds: Double = RunEngine.defaultScoreAttackDuration
    ) -> DailyTouge {
        var rng = SplitMix64(seed: UInt64(bitPattern: Int64(seed.rawValue)) ^ 0x4841495250494E)
        let halfWidth = profile.halfWidth

        // Build control waypoints progressing upward (-Y) with a 220u rear apron behind start (y = 0)
        // followed by alternating hairpins & S-curves.
        // Screen coordinates: +X right, -Y forward (upward).
        var controls: [Vec2] = [
            Vec2(x: 0, y: 220),
            Vec2(x: 0, y: 110),
            Vec2(x: 0, y: 0),
            Vec2(x: 0, y: -110),
        ]

        var currentX: Double = 0
        var currentY: Double = -110
        var side: Double = rng.nextUnit() < 0.5 ? 1.0 : -1.0

        // Scale corner count smoothly with durationSeconds so 1–5 min runs never run out of track.
        let durationScale = max(1.0, durationSeconds / 30.0)
        let cornerCount = max(profile.cornerCount, Int((Double(profile.cornerCount) * durationScale).rounded()))
        for index in 0..<cornerCount {
            let forcedHairpin = profile.forcedHairpinStride.map { $0 > 0 && index % $0 == 0 } ?? false
            let isHairpin = forcedHairpin || rng.nextUnit() < profile.hairpinProbability
            let swingRange = isHairpin ? profile.hairpinSwingRange : profile.sCurveSwingRange
            let advanceRange = isHairpin ? profile.hairpinAdvanceRange : profile.sCurveAdvanceRange
            let swing = rng.nextRange(swingRange.lowerBound, swingRange.upperBound)
            let advanceY = rng.nextRange(advanceRange.lowerBound, advanceRange.upperBound)

            let targetX = side * swing
            let midY = currentY - advanceY * 0.48
            let endY = currentY - advanceY

            // Lead-in and apex-shaping control points for authentic sweeping hairpins.
            let leadX = Math2D.lerp(currentX, targetX, t: isHairpin ? 0.82 : 0.55)
            controls.append(Vec2(x: leadX, y: midY))
            controls.append(Vec2(x: targetX, y: endY))

            currentX = targetX
            currentY = endY
            side = -side
        }

        // Smooth finish straight runoff.
        controls.append(Vec2(x: currentX * 0.4, y: currentY - 160))
        controls.append(Vec2(x: 0, y: currentY - 340))
        controls.append(Vec2(x: 0, y: currentY - 520))

        // Sample Catmull-Rom spline into evenly spaced polyline vertices.
        let rawSamples = sampleCatmullRom(controls: controls, subdivisionsPerSpan: 14)
        let resampled = resampleUniform(rawSamples, spacing: 10.0)
        let dailySurfaces = dailyRotationSurfaces(seed: seed, pointCount: resampled.count)
        let progressiveHalfWidths = TrackLaneMetrics.buildProgressiveHalfWidths(
            pointCount: resampled.count,
            stages: profile.laneStages
        )
        let trackPoints = buildTrackPoints(
            from: resampled,
            defaultHalfWidth: halfWidth,
            halfWidths: progressiveHalfWidths,
            surfaces: dailySurfaces
        )

        // Extract apex zones and 0.5s pre-corner chevron triggers from curvature peaks.
        let startDist = defaultStartLeadIn
        let (apexZones, warnings) = extractApexZonesAndWarnings(
            points: trackPoints,
            defaultHalfWidth: halfWidth,
            minDistance: startDist + 120.0
        )
        let (dailyPads, dailyObstacles) = dailyRotationInteractives(
            seed: seed,
            points: trackPoints,
            startDistance: startDist
        )

        return DailyTouge(
            seed: seed,
            halfWidth: halfWidth,
            points: trackPoints,
            startDistance: startDist,
            apexZones: apexZones,
            cornerWarnings: warnings,
            boostPads: dailyPads,
            obstacles: dailyObstacles
        )
    }

    /// Queries the closest point on the track centerline around `hintIndex`.
    public func query(point: Vec2, hintIndex: Int = 0) -> TrackQuery {
        guard !points.isEmpty else {
            return TrackQuery(
                segmentIndex: 0,
                centerlinePoint: .zero,
                tangent: Vec2(x: 0, y: -1),
                normal: Vec2(x: 1, y: 0),
                lateralOffset: 0,
                distanceAlongTrack: 0,
                wallClearance: halfWidth,
                halfWidth: halfWidth,
                surface: .asphalt,
                progress: 0,
                isPastFinish: false,
                activeApex: nil,
                upcomingWarning: nil,
                activeBoostPad: nil
            )
        }

        let clampedHint = max(0, min(points.count - 1, hintIndex))
        let searchBack = 18
        let searchAhead = 45
        let lo = max(0, clampedHint - searchBack)
        let hi = min(points.count - 1, clampedHint + searchAhead)

        var bestIndex = clampedHint
        var bestDistSq = Double.infinity

        for i in lo...hi {
            let dSq = (point - points[i].position).lengthSquared
            if dSq < bestDistSq {
                bestDistSq = dSq
                bestIndex = i
            }
        }

        // Fallback full scan if the hint was far off.
        if bestDistSq > (halfWidth * 4.5) * (halfWidth * 4.5) {
            for i in 0..<points.count {
                let dSq = (point - points[i].position).lengthSquared
                if dSq < bestDistSq {
                    bestDistSq = dSq
                    bestIndex = i
                }
            }
        }

        // Project onto neighboring segment for continuous distance & lateral offset.
        let p = points[bestIndex]
        let delta = point - p.position
        let along = delta.dot(p.tangent)
        let projectedCenter = p.position + p.tangent * along
        let lateral = (point - projectedCenter).dot(p.normal)
        let distanceAlong = Math2D.clamp(p.distance + along, min: 0, max: totalLength)
        let localHalfWidth = p.halfWidth
        let clearance = localHalfWidth - abs(lateral)
        let playableEnd = finishDistance > startDistance ? finishDistance : totalLength
        let denom = max(1e-3, playableEnd - startDistance)
        let progress = Math2D.clamp((distanceAlong - startDistance) / denom, min: 0, max: 1)
        let isPastFinish = finishDistance > startDistance && distanceAlong >= finishDistance

        let activeApex = apexZones.first { zone in
            distanceAlong >= zone.startDistance && distanceAlong <= zone.endDistance
        }

        let upcomingWarning = cornerWarnings.first { warning in
            distanceAlong >= warning.triggerDistance && distanceAlong <= warning.cornerDistance
        }

        let activeBoostPad = boostPads.first { pad in
            distanceAlong >= pad.distance - pad.length * 0.5
                && distanceAlong <= pad.distance + pad.length * 0.5
                && abs(lateral - pad.lateralOffset) <= pad.width * 0.5 + 7.0
        }

        return TrackQuery(
            segmentIndex: bestIndex,
            centerlinePoint: projectedCenter,
            tangent: p.tangent,
            normal: p.normal,
            lateralOffset: lateral,
            distanceAlongTrack: distanceAlong,
            wallClearance: clearance,
            halfWidth: localHalfWidth,
            surface: p.surface,
            progress: progress,
            isPastFinish: isPastFinish,
            activeApex: activeApex,
            upcomingWarning: upcomingWarning,
            activeBoostPad: activeBoostPad
        )
    }

    /// Returns a point along the track at the requested arc distance.
    public func sample(atDistance distance: Double) -> TrackPoint {
        guard !points.isEmpty else {
            return TrackPoint(
                position: .zero,
                tangent: Vec2(x: 0, y: -1),
                normal: Vec2(x: 1, y: 0),
                distance: 0,
                curvature: 0
            )
        }
        let d = Math2D.clamp(distance, min: 0, max: totalLength)
        var lo = 0
        var hi = points.count - 1
        while lo < hi {
            let mid = (lo + hi) / 2
            if points[mid].distance < d {
                lo = mid + 1
            } else {
                hi = mid
            }
        }
        if lo == 0 { return points[0] }
        let a = points[lo - 1]
        let b = points[lo]
        let span = max(1e-6, b.distance - a.distance)
        let t = Math2D.clamp((d - a.distance) / span, min: 0, max: 1)
        let pos = Math2D.lerp(a.position, b.position, t: t)
        let tan = Math2D.lerp(a.tangent, b.tangent, t: t).normalized
        let norm = tan.rightNormal
        let curv = Math2D.lerp(a.curvature, b.curvature, t: t)
        let hw = Math2D.lerp(a.halfWidth, b.halfWidth, t: t)
        let surf = t < 0.5 ? a.surface : b.surface
        return TrackPoint(position: pos, tangent: tan, normal: norm, distance: d, curvature: curv, halfWidth: hw, surface: surf)
    }

    /// Returns normalized `[0, 1] x [0, 1]` points for rendering the Home/Result mini-track silhouette.
    /// Oriented left-to-right horizontally so it fits the wide watch preview box.
    public func normalizedMiniPoints(count: Int = 64) -> [Vec2] {
        guard points.count >= 2, count >= 2 else { return [] }
        // Use the playable section from startDistance to finishDistance (excluding rear apron & post-finish runoff).
        let startRatio = totalLength > 0 ? Math2D.clamp(startDistance / totalLength, min: 0.0, max: 0.35) : 0.0
        let finishRatio = totalLength > 0 ? Math2D.clamp(finishDistance / totalLength, min: max(startRatio + 0.1, 0.5), max: 1.0) : 0.84
        let minIdx = min(points.count - 2, Int((Double(points.count - 1) * startRatio).rounded()))
        let maxIdx = max(minIdx + 1, Int(Double(points.count - 1) * finishRatio))
        let spanIdx = Double(maxIdx - minIdx)
        var raw: [Vec2] = []
        raw.reserveCapacity(count)
        for i in 0..<count {
            let t = Double(i) / Double(count - 1)
            let idx = min(maxIdx, minIdx + Int((t * spanIdx).rounded()))
            let p = points[idx].position
            // Rotate 90 degrees so progression (-Y) flows left-to-right (+X).
            raw.append(Vec2(x: -p.y, y: p.x))
        }

        var minX = Double.infinity
        var maxX = -Double.infinity
        var minY = Double.infinity
        var maxY = -Double.infinity
        for p in raw {
            minX = min(minX, p.x)
            maxX = max(maxX, p.x)
            minY = min(minY, p.y)
            maxY = max(maxY, p.y)
        }
        let spanX = max(1e-6, maxX - minX)
        let spanY = max(1e-6, maxY - minY)

        return raw.map { p in
            Vec2(
                x: (p.x - minX) / spanX,
                y: (p.y - minY) / spanY
            )
        }
    }

    // MARK: - Private Geometry Builders

    private static func sampleCatmullRom(controls: [Vec2], subdivisionsPerSpan: Int) -> [Vec2] {
        guard controls.count >= 2 else { return controls }
        var result: [Vec2] = []
        for i in 0..<(controls.count - 1) {
            let p0 = controls[max(0, i - 1)]
            let p1 = controls[i]
            let p2 = controls[i + 1]
            let p3 = controls[min(controls.count - 1, i + 2)]

            for step in 0..<subdivisionsPerSpan {
                let t = Double(step) / Double(subdivisionsPerSpan)
                result.append(catmullRom(p0, p1, p2, p3, t: t))
            }
        }
        if let last = controls.last {
            result.append(last)
        }
        return result
    }

    private static func catmullRom(_ p0: Vec2, _ p1: Vec2, _ p2: Vec2, _ p3: Vec2, t: Double) -> Vec2 {
        let t2 = t * t
        let t3 = t2 * t
        let x = 0.5 * (
            (2.0 * p1.x) +
            (-p0.x + p2.x) * t +
            (2.0 * p0.x - 5.0 * p1.x + 4.0 * p2.x - p3.x) * t2 +
            (-p0.x + 3.0 * p1.x - 3.0 * p2.x + p3.x) * t3
        )
        let y = 0.5 * (
            (2.0 * p1.y) +
            (-p0.y + p2.y) * t +
            (2.0 * p0.y - 5.0 * p1.y + 4.0 * p2.y - p3.y) * t2 +
            (-p0.y + 3.0 * p1.y - 3.0 * p2.y + p3.y) * t3
        )
        return Vec2(x: x, y: y)
    }

    private static func resampleUniform(_ input: [Vec2], spacing: Double) -> [Vec2] {
        guard let first = input.first else { return [] }
        var output: [Vec2] = [first]
        var carry: Double = 0
        var prev = first

        for i in 1..<input.count {
            let curr = input[i]
            let seg = curr - prev
            let segLen = seg.length
            guard segLen.isFinite, segLen > 1e-6 else { continue }
            var cursor = spacing - carry
            while cursor <= segLen {
                let t = cursor / segLen
                output.append(prev + seg * t)
                cursor += spacing
            }
            carry = segLen - (cursor - spacing)
            prev = curr
        }
        if let last = input.last, let outLast = output.last, outLast.distance(to: last) > 1.0 {
            output.append(last)
        }
        return output
    }

    internal static func buildTrackPoints(
        from positions: [Vec2],
        defaultHalfWidth: Double = DailyTouge.defaultHalfWidth,
        halfWidths: [Double]? = nil,
        surfaces: [SurfaceType]? = nil
    ) -> [TrackPoint] {
        guard positions.count >= 2 else { return [] }
        var distances: [Double] = [0]
        distances.reserveCapacity(positions.count)
        for i in 1..<positions.count {
            distances.append(distances[i - 1] + positions[i].distance(to: positions[i - 1]))
        }

        var tangents: [Vec2] = []
        tangents.reserveCapacity(positions.count)
        for i in 0..<positions.count {
            let prev = positions[max(0, i - 1)]
            let next = positions[min(positions.count - 1, i + 1)]
            let dir = (next - prev).normalized
            tangents.append(dir.length > 0 ? dir : Vec2(x: 0, y: -1))
        }

        var result: [TrackPoint] = []
        result.reserveCapacity(positions.count)
        for i in 0..<positions.count {
            let tPrev = tangents[max(0, i - 1)]
            let tNext = tangents[min(positions.count - 1, i + 1)]
            let dAngle = Math2D.normalizeAngle(tNext.angle - tPrev.angle)
            let dDist = max(1e-3, distances[min(positions.count - 1, i + 1)] - distances[max(0, i - 1)])
            let curvature = dAngle / dDist
            let hw = (halfWidths != nil && i < halfWidths!.count) ? halfWidths![i] : defaultHalfWidth
            let surf = (surfaces != nil && i < surfaces!.count) ? surfaces![i] : .asphalt
            result.append(TrackPoint(
                position: positions[i],
                tangent: tangents[i],
                normal: tangents[i].rightNormal,
                distance: distances[i],
                curvature: curvature,
                halfWidth: hw,
                surface: surf
            ))
        }
        return result
    }

    internal static func extractApexZonesAndWarnings(
        points: [TrackPoint],
        defaultHalfWidth: Double,
        minDistance: Double = 120.0,
        maxDistance: Double? = nil
    ) -> ([ApexZone], [CornerWarning]) {
        let curvatureThreshold = 0.0055
        let minCornerSeparation = 110.0
        var zones: [ApexZone] = []
        var warnings: [CornerWarning] = []

        var i = 4
        var lastPeakDist = -minCornerSeparation
        var nextID = 0

        while i < points.count - 4 {
            let curv = points[i].curvature
            if abs(curv) >= curvatureThreshold {
                // Find local curvature extremum in this corner span.
                var peakIndex = i
                var maxAbs = abs(curv)
                var j = i + 1
                while j < points.count - 4 && abs(points[j].curvature) >= curvatureThreshold * 0.65 {
                    if abs(points[j].curvature) > maxAbs {
                        maxAbs = abs(points[j].curvature)
                        peakIndex = j
                    }
                    j += 1
                }

                let peak = points[peakIndex]
                let withinFinish = maxDistance.map { peak.distance <= $0 - 50 } ?? true
                if withinFinish && peak.distance - lastPeakDist >= minCornerSeparation && peak.distance > minDistance {
                    // Positive curvature in screen coords (+X right, +Y down) means turning right (+1).
                    let turnDir: Double = peak.curvature >= 0 ? 1.0 : -1.0
                    let startIdx = max(0, peakIndex - 4)
                    let endIdx = min(points.count - 1, peakIndex + 4)

                    var innerArc: [Vec2] = []
                    for k in startIdx...endIdx {
                        let pt = points[k]
                        let hw = pt.halfWidth > 0 ? pt.halfWidth : defaultHalfWidth
                        let innerPos = pt.position + pt.normal * (turnDir * (hw - 6.0))
                        innerArc.append(innerPos)
                    }

                    let peakHW = peak.halfWidth > 0 ? peak.halfWidth : defaultHalfWidth
                    let peakInner = peak.position + peak.normal * (turnDir * (peakHW - 6.0))
                    let zone = ApexZone(
                        id: nextID,
                        turnDirection: turnDir,
                        startDistance: points[startIdx].distance,
                        endDistance: points[endIdx].distance,
                        peakDistance: peak.distance,
                        peakPoint: peakInner,
                        innerArcPoints: innerArc
                    )
                    zones.append(zone)

                    // 0.5s pre-corner chevron warning (~56 units ahead of corner entry).
                    let lookaheadDist = nominalSpeed * 0.55
                    let triggerDist = max(0, zone.startDistance - lookaheadDist)
                    let entryIdx = max(0, startIdx - 2)
                    let entryPt = points[entryIdx]
                    warnings.append(CornerWarning(
                        apexID: nextID,
                        turnDirection: turnDir,
                        triggerDistance: triggerDist,
                        cornerDistance: zone.peakDistance,
                        anchorPoint: entryPt.position,
                        tangent: entryPt.tangent
                    ))

                    lastPeakDist = peak.distance
                    nextID += 1
                }

                i = j
            } else {
                i += 1
            }
        }

        return (zones, warnings)
    }
}
