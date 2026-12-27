import Foundation

public extension DailyTouge {
    /// Compiles a declarative `TrackBlueprint` into a smooth, uniformly sampled `DailyTouge`
    /// with variable road width, surface zones, boost pads, obstacles, and explicit finish line.
    static func generate(
        blueprint: TrackBlueprint,
        includeGuideLine: Bool = false
    ) -> DailyTouge {
        let stepSpacing: Double = 10.0
        var positions: [Vec2] = []
        var rawHalfWidths: [Double] = []
        var surfaces: [SurfaceType] = []

        // Heading = -pi/2 means straight upward (-Y in screen coords).
        let baseHeading = -Double.pi / 2.0
        var heading = baseHeading
        let rearLeadSteps = 22 // 220u rear road behind start line so car sees road behind on launch.
        let startHalfWidth = blueprint.segments.first?.halfWidth ?? blueprint.defaultHalfWidth
        var pos = Vec2(x: 0, y: Double(rearLeadSteps) * stepSpacing)

        for _ in 0..<rearLeadSteps {
            positions.append(pos)
            rawHalfWidths.append(startHalfWidth)
            surfaces.append(.asphalt)
            pos = pos + Vec2.fromAngle(heading, length: stepSpacing)
        }
        let startIndex = positions.count

        // Lead-in start straight (120 units) so the car launches cleanly onto the stage.
        let leadSteps = 12
        for i in 0..<leadSteps {
            positions.append(pos)
            rawHalfWidths.append(startHalfWidth)
            surfaces.append(.asphalt)
            if i < leadSteps - 1 {
                pos = pos + Vec2.fromAngle(heading, length: stepSpacing)
            }
        }

        // Track segment distance ranges for placing boost pads & obstacles.
        struct PlacedSegmentMeta {
            let spec: TrackSegmentSpec
            let startIndex: Int
            let endIndex: Int
        }
        var placedSegments: [PlacedSegmentMeta] = []

        // Keep cumulative heading within [-115°, +115°] of upward (-pi/2) so switchbacks
        // carve authentic mountain-pass hairpins without ever looping back across earlier road.
        let maxHeadingDeviation = Math2D.degreesToRadians(112.0)

        var lastBaselineHalfWidth = startHalfWidth
        for seg in blueprint.segments {
            let startIdx = positions.count
            let steps = max(4, Int((seg.length / stepSpacing).rounded()))
            let requestedRad = Math2D.degreesToRadians(seg.angleDegrees)

            // Build per-step curvature weights normalized to sum to 1.0 for single-turn shapes.
            let deltaAngles = stepTurnAngles(
                kind: seg.kind,
                steps: steps,
                totalAngleRad: requestedRad
            )

            for s in 0..<steps {
                let dTheta = deltaAngles[s]
                let candidateHeading = heading + dTheta
                let offset = Math2D.normalizeAngle(candidateHeading - baseHeading)
                if abs(offset) <= maxHeadingDeviation {
                    heading = candidateHeading
                } else {
                    // Gently clamp toward boundary while preserving smooth continuity.
                    let clampedOffset = Math2D.clamp(offset, min: -maxHeadingDeviation, max: maxHeadingDeviation)
                    heading = baseHeading + clampedOffset
                }

                pos = pos + Vec2.fromAngle(heading, length: stepSpacing)
                positions.append(pos)

                // Smoothly shape choke points narrower in the middle of the segment from local baseline.
                let t = Double(s + 1) / Double(steps)
                let segHW: Double
                if seg.kind == .chokePoint {
                    let pinch = sin(t * .pi)
                    segHW = Math2D.lerp(lastBaselineHalfWidth, seg.halfWidth, t: pinch)
                } else {
                    segHW = seg.halfWidth
                }
                rawHalfWidths.append(segHW)
                surfaces.append(seg.surface)
            }

            if seg.kind != .chokePoint {
                lastBaselineHalfWidth = seg.halfWidth
            }

            let endIdx = max(startIdx, positions.count - 1)
            placedSegments.append(PlacedSegmentMeta(spec: seg, startIndex: startIdx, endIndex: endIdx))
        }

        let finishIndex = max(1, positions.count - 1)

        // Post-finish straight runoff (320 units) so the car coasts smoothly past the checkered line.
        let runoffSteps = 32
        let endHalfWidth = rawHalfWidths.last ?? blueprint.defaultHalfWidth
        for _ in 0..<runoffSteps {
            // Gently straighten heading toward -pi/2 over runoff.
            let offset = Math2D.normalizeAngle(heading - baseHeading)
            heading -= offset * 0.08
            pos = pos + Vec2.fromAngle(heading, length: stepSpacing)
            positions.append(pos)
            rawHalfWidths.append(endHalfWidth)
            surfaces.append(.asphalt)
        }

        // Smooth road half-width transitions so lane drops feel organic (~140u taper).
        let smoothedHalfWidths = smoothScalarSeries(rawHalfWidths, radius: 7)
        let trackPoints = buildTrackPoints(
            from: positions,
            defaultHalfWidth: blueprint.defaultHalfWidth,
            halfWidths: smoothedHalfWidths,
            surfaces: surfaces
        )

        let startDistance = startIndex < trackPoints.count
            ? trackPoints[startIndex].distance
            : 0
        let finishDistance = finishIndex < trackPoints.count
            ? trackPoints[finishIndex].distance
            : (trackPoints.last?.distance ?? 0)

        let (apexZones, warnings) = extractApexZonesAndWarnings(
            points: trackPoints,
            defaultHalfWidth: blueprint.defaultHalfWidth,
            minDistance: startDistance + 120.0,
            maxDistance: finishDistance
        )

        // Build boost pads & obstacles from placed segment metadata.
        var boostPads: [BoostPad] = []
        var obstacles: [TrackObstacle] = []
        var nextPadID = 0
        var nextObsID = 0

        for meta in placedSegments {
            let midIdx = min(trackPoints.count - 1, (meta.startIndex + meta.endIndex) / 2)
            let pt = trackPoints[midIdx]

            if meta.spec.hasBoostPad {
                let exitIdx = min(trackPoints.count - 1, meta.startIndex + Int(Double(meta.endIndex - meta.startIndex) * 0.72))
                let padPt = trackPoints[exitIdx]
                boostPads.append(BoostPad(
                    id: nextPadID,
                    distance: padPt.distance,
                    length: 34.0,
                    lateralOffset: 0,
                    width: TrackLaneMetrics.boostPadWidth(forHalfWidth: padPt.halfWidth),
                    centerPoint: padPt.position,
                    tangent: padPt.tangent
                ))
                nextPadID += 1
            }

            if meta.spec.obstacleSide != 0,
               !TrackLaneMetrics.isInNarrowingTransition(points: trackPoints, index: midIdx) {
                let side: Double = meta.spec.obstacleSide > 0 ? 1.0 : -1.0
                let obsOffset = TrackLaneMetrics.outerLaneCenterOffset(side: side, halfWidth: pt.halfWidth)
                let obsPos = pt.position + pt.normal * obsOffset
                obstacles.append(TrackObstacle(
                    id: nextObsID,
                    distance: pt.distance,
                    lateralOffset: obsOffset,
                    radius: 6.5,
                    position: obsPos
                ))
                nextObsID += 1
            }
        }

        // Optional racing guide line for early onboarding levels (flows outside -> inner apex -> outside).
        let guidePoints: [Vec2]
        if includeGuideLine {
            guidePoints = buildOnboardingGuideLine(points: trackPoints, finishIndex: finishIndex)
        } else {
            guidePoints = []
        }

        return DailyTouge(
            seed: blueprint.seed,
            halfWidth: blueprint.defaultHalfWidth,
            points: trackPoints,
            startDistance: startDistance,
            finishDistance: finishDistance,
            apexZones: apexZones,
            cornerWarnings: warnings,
            boostPads: boostPads,
            obstacles: obstacles,
            guideLinePoints: guidePoints
        )
    }

    // MARK: - Segment Curvature Profiles

    private static func stepTurnAngles(
        kind: TrackSegmentKind,
        steps: Int,
        totalAngleRad: Double
    ) -> [Double] {
        guard steps > 0 else { return [] }
        switch kind {
        case .straight, .chokePoint:
            return Array(repeating: 0, count: steps)

        case .gentleCurve:
            return bellDistribution(steps: steps, totalAngle: totalAngleRad)

        case .hairpin180:
            // Stronger concentrated peak in the middle for crisp hairpin entry/exit.
            return sharpBellDistribution(steps: steps, totalAngle: totalAngleRad)

        case .sCurve:
            let half = max(2, steps / 2)
            let rest = max(1, steps - half)
            return bellDistribution(steps: half, totalAngle: totalAngleRad)
                + bellDistribution(steps: rest, totalAngle: -totalAngleRad)

        case .chicane:
            let half = max(2, steps / 2)
            let rest = max(1, steps - half)
            return sharpBellDistribution(steps: half, totalAngle: totalAngleRad)
                + sharpBellDistribution(steps: rest, totalAngle: -totalAngleRad)

        case .doubleApex:
            let first = max(2, Int(Double(steps) * 0.42))
            let mid = max(1, Int(Double(steps) * 0.16))
            let second = max(1, steps - first - mid)
            return sharpBellDistribution(steps: first, totalAngle: totalAngleRad * 0.52)
                + Array(repeating: totalAngleRad * 0.04 / Double(mid), count: mid)
                + sharpBellDistribution(steps: second, totalAngle: totalAngleRad * 0.44)
        }
    }

    private static func bellDistribution(steps: Int, totalAngle: Double) -> [Double] {
        var weights: [Double] = []
        weights.reserveCapacity(steps)
        var sum = 0.0
        for i in 0..<steps {
            let t = (Double(i) + 0.5) / Double(steps)
            let w = sin(t * .pi)
            weights.append(w)
            sum += w
        }
        let scale = sum > 1e-9 ? totalAngle / sum : 0
        return weights.map { $0 * scale }
    }

    private static func sharpBellDistribution(steps: Int, totalAngle: Double) -> [Double] {
        var weights: [Double] = []
        weights.reserveCapacity(steps)
        var sum = 0.0
        for i in 0..<steps {
            let t = (Double(i) + 0.5) / Double(steps)
            let s = sin(t * .pi)
            let w = s * s
            weights.append(w)
            sum += w
        }
        let scale = sum > 1e-9 ? totalAngle / sum : 0
        return weights.map { $0 * scale }
    }

    private static func smoothScalarSeries(_ values: [Double], radius: Int) -> [Double] {
        guard values.count > 2, radius > 0 else { return values }
        var out = values
        for i in 0..<values.count {
            let lo = max(0, i - radius)
            let hi = min(values.count - 1, i + radius)
            var total = 0.0
            for j in lo...hi {
                total += values[j]
            }
            out[i] = total / Double(hi - lo + 1)
        }
        return out
    }

    private static func buildOnboardingGuideLine(points: [TrackPoint], finishIndex: Int) -> [Vec2] {
        let count = min(points.count, finishIndex + 1)
        guard count >= 2 else { return [] }
        var rawOffsets: [Double] = []
        rawOffsets.reserveCapacity(count)
        for i in 0..<count {
            let pt = points[i]
            // Shift gently toward the inside of corners to visualize the ideal racing line.
            let normCurv = Math2D.clamp(pt.curvature / 0.015, min: -1.0, max: 1.0)
            let targetOffset = normCurv * (pt.halfWidth * 0.45)
            rawOffsets.append(targetOffset)
        }
        let smoothOffsets = smoothScalarSeries(rawOffsets, radius: 5)
        var line: [Vec2] = []
        line.reserveCapacity(count)
        for i in 0..<count {
            line.append(points[i].position + points[i].normal * smoothOffsets[i])
        }
        return line
    }
}
