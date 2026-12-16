import HairpinKit
import SwiftUI

/// Pure 60fps portrait-first Canvas renderer for the iPhone Remote Control race stage.
/// Supports smooth track-up rotation and continuous zoom interpolation between Close and Overview modes.
enum PhoneStageRenderer {
    static func drawStage(
        context: GraphicsContext,
        size: CGSize,
        engine: RunEngine,
        palette: CompanionPalette,
        isHandbrakeActive: Bool,
        cameraPosition: Vec2,
        cameraWorldRotation: Double,
        cameraZoomNormalized: Double
    ) {
        let closeScale = max(1.55, min(size.width / 195.0, 2.05))
        let overviewScale = max(0.92, min(size.width / 335.0, 1.22))
        let scale = CGFloat(Math2D.lerp(Double(closeScale), Double(overviewScale), t: cameraZoomNormalized))
        let anchorYRatio = CGFloat(Math2D.lerp(0.62, 0.56, t: cameraZoomNormalized))
        let screenAnchor = CGPoint(x: size.width * 0.5, y: size.height * anchorYRatio)

        let cosR = cos(cameraWorldRotation)
        let sinR = sin(cameraWorldRotation)

        func toScreen(_ world: Vec2) -> CGPoint {
            let dx = world.x - cameraPosition.x
            let dy = world.y - cameraPosition.y
            let rx = dx * cosR - dy * sinR
            let ry = dx * sinR + dy * cosR
            return CGPoint(
                x: screenAnchor.x + CGFloat(rx) * scale,
                y: screenAnchor.y + CGFloat(ry) * scale
            )
        }

        // 1. Nitro speed lines along screen edges when boost is active.
        if engine.isNitroActive {
            drawNitroSpeedLines(context: context, size: size, elapsed: engine.elapsedTime, cyan: palette.accentCyan)
        }

        // 2. Visible track slice around current segment index (supports variable road width).
        let pts = engine.track.points
        guard pts.count >= 2 else { return }
        let idx = engine.car.trackSegmentIndex
        let startIdx = max(0, idx - 54)
        let endIdx = min(pts.count - 1, idx + 128)

        let roadWallColor = palette.isDark ? Color.white.opacity(0.84) : Color(red: 17 / 255, green: 17 / 255, blue: 20 / 255).opacity(0.78)
        let roadAsphaltColor = palette.isDark ? Color(red: 7 / 255, green: 7 / 255, blue: 10 / 255) : Color(red: 239 / 255, green: 239 / 255, blue: 234 / 255)

        var roadPoly = Path()
        var leftRail = Path()
        var rightRail = Path()

        let firstPt = pts[startIdx]
        let firstL = toScreen(firstPt.position - firstPt.normal * firstPt.halfWidth)
        let firstR = toScreen(firstPt.position + firstPt.normal * firstPt.halfWidth)
        roadPoly.move(to: firstL)
        leftRail.move(to: firstL)
        rightRail.move(to: firstR)

        for i in (startIdx + 1)...endIdx {
            let pt = pts[i]
            let l = toScreen(pt.position - pt.normal * pt.halfWidth)
            let r = toScreen(pt.position + pt.normal * pt.halfWidth)
            roadPoly.addLine(to: l)
            leftRail.addLine(to: l)
            rightRail.addLine(to: r)
        }
        for i in stride(from: endIdx, through: startIdx, by: -1) {
            let pt = pts[i]
            roadPoly.addLine(to: toScreen(pt.position + pt.normal * pt.halfWidth))
        }
        roadPoly.closeSubpath()

        context.fill(roadPoly, with: .color(roadAsphaltColor))
        context.stroke(leftRail, with: .color(roadWallColor), style: StrokeStyle(lineWidth: 2.6 * scale, lineCap: .round, lineJoin: .round))
        context.stroke(rightRail, with: .color(roadWallColor), style: StrokeStyle(lineWidth: 2.6 * scale, lineCap: .round, lineJoin: .round))

        // 2b. Optional onboarding racing guide line.
        let guidePts = engine.track.guideLinePoints
        if guidePts.count >= 2 {
            let gStart = min(guidePts.count - 1, startIdx)
            let gEnd = min(guidePts.count - 1, endIdx)
            if gEnd > gStart {
                var guidePath = Path()
                guidePath.move(to: toScreen(guidePts[gStart]))
                for i in (gStart + 1)...gEnd {
                    guidePath.addLine(to: toScreen(guidePts[i]))
                }
                context.stroke(
                    guidePath,
                    with: .color(palette.accentCyan.opacity(0.32)),
                    style: StrokeStyle(lineWidth: 1.8 * scale, lineCap: .round, dash: [6 * scale, 7 * scale])
                )
            }
        }

        // 2c. Checkered finish gate in Time Trial mode.
        if engine.runMode == .timeTrial {
            let finishDist = engine.track.finishDistance
            if finishDist >= engine.lastQuery.distanceAlongTrack - 220
                && finishDist <= engine.lastQuery.distanceAlongTrack + 520 {
                let fp = engine.track.sample(atDistance: finishDist)
                drawCheckeredGate(context: context, point: fp, toScreen: toScreen)
            }
        }

        // 3. Golden dashed inner apex zones.
        for zone in engine.track.apexZones {
            guard zone.endDistance >= engine.lastQuery.distanceAlongTrack - 180,
                  zone.startDistance <= engine.lastQuery.distanceAlongTrack + 480,
                  zone.innerArcPoints.count >= 2 else { continue }
            var apexPath = Path()
            apexPath.move(to: toScreen(zone.innerArcPoints[0]))
            for p in zone.innerArcPoints.dropFirst() {
                apexPath.addLine(to: toScreen(p))
            }
            context.stroke(
                apexPath,
                with: .color(palette.accentGold),
                style: StrokeStyle(lineWidth: 2.2 * scale, lineCap: .round, dash: [4.5 * scale, 4.5 * scale])
            )

            let peak = toScreen(zone.peakPoint)
            let dotR = 3.2 * scale
            context.fill(
                Path(ellipseIn: CGRect(x: peak.x - dotR, y: peak.y - dotR, width: dotR * 2, height: dotR * 2)),
                with: .color(palette.accentGold.opacity(0.92))
            )
        }

        // 4. Upcoming corner chevrons.
        if let warning = engine.lastQuery.upcomingWarning {
            drawCornerChevrons(context: context, size: size, turnDirection: warning.turnDirection, color: palette.accentCyan)
        }

        // 5. Skid marks.
        let skidCount = engine.skidSegments.count
        for (i, seg) in engine.skidSegments.enumerated() {
            let ageAlpha = Double(i + 1) / Double(max(1, skidCount))
            let color: Color
            if engine.isNitroActive && i > skidCount - 14 {
                color = palette.accentCyan.opacity(0.45 + 0.45 * ageAlpha)
            } else {
                switch seg.color {
                case .normal:
                    color = (palette.isDark ? Color.white : Color.black).opacity(0.16 + 0.34 * ageAlpha)
                case .apexGold:
                    color = palette.accentGold.opacity(0.32 + 0.58 * ageAlpha)
                case .wallRed:
                    color = palette.accentRed.opacity(0.35 + 0.55 * ageAlpha)
                }
            }
            var left = Path()
            left.move(to: toScreen(seg.leftStart))
            left.addLine(to: toScreen(seg.leftEnd))
            var right = Path()
            right.move(to: toScreen(seg.rightStart))
            right.addLine(to: toScreen(seg.rightEnd))
            context.stroke(left, with: .color(color), style: StrokeStyle(lineWidth: 2.0 * scale, lineCap: .round))
            context.stroke(right, with: .color(color), style: StrokeStyle(lineWidth: 2.0 * scale, lineCap: .round))
        }

        // 6. Sparks.
        for spark in engine.sparks {
            let p = toScreen(spark.position)
            let alpha = Math2D.clamp(spark.remainingLife / 0.38, min: 0.1, max: 1.0)
            let r = 2.0 * scale
            context.fill(
                Path(ellipseIn: CGRect(x: p.x - r, y: p.y - r, width: r * 2, height: r * 2)),
                with: .color((spark.isGold ? palette.accentGold : palette.accentRed).opacity(alpha))
            )
        }

        // 7. Player car with brake lights & Nitro exhaust flame (rotated into camera space).
        drawCar(
            context: context,
            center: toScreen(engine.car.position),
            heading: engine.car.carHeading + cameraWorldRotation,
            scale: scale,
            palette: palette,
            isHandbrakeActive: isHandbrakeActive,
            isNitroActive: engine.isNitroActive,
            isInSweetSpot: engine.isInSweetSpot
        )
    }

    private static func drawCheckeredGate(
        context: GraphicsContext,
        point: TrackPoint,
        toScreen: (Vec2) -> CGPoint
    ) {
        let cells = 8
        let fullW = point.halfWidth * 2.0
        let cellW = fullW / Double(cells)
        let depth = 5.5
        for row in 0..<2 {
            let along = (Double(row) - 0.5) * depth
            for col in 0..<cells {
                let lat0 = -point.halfWidth + Double(col) * cellW
                let lat1 = lat0 + cellW
                let a = toScreen(point.position + point.normal * lat0 + point.tangent * (along - depth * 0.5))
                let b = toScreen(point.position + point.normal * lat1 + point.tangent * (along - depth * 0.5))
                let c = toScreen(point.position + point.normal * lat1 + point.tangent * (along + depth * 0.5))
                let d = toScreen(point.position + point.normal * lat0 + point.tangent * (along + depth * 0.5))
                var quad = Path()
                quad.move(to: a); quad.addLine(to: b); quad.addLine(to: c); quad.addLine(to: d); quad.closeSubpath()
                let isLight = (row + col) % 2 == 0
                context.fill(quad, with: .color(isLight ? Color.white : Color.black))
            }
        }
    }

    private static func drawCar(
        context: GraphicsContext,
        center: CGPoint,
        heading: Double,
        scale: CGFloat,
        palette: CompanionPalette,
        isHandbrakeActive: Bool,
        isNitroActive: Bool,
        isInSweetSpot: Bool
    ) {
        var ctx = context
        ctx.translateBy(x: center.x, y: center.y)
        ctx.rotate(by: Angle(radians: heading + .pi / 2))

        let w = 12.0 * scale
        let h = 21.0 * scale

        if isNitroActive {
            var outerFlame = Path()
            outerFlame.move(to: CGPoint(x: -w * 0.34, y: h * 0.48))
            outerFlame.addLine(to: CGPoint(x: 0, y: h * 1.15))
            outerFlame.addLine(to: CGPoint(x: w * 0.34, y: h * 0.48))
            outerFlame.closeSubpath()
            ctx.fill(outerFlame, with: .color(palette.accentCyan.opacity(0.92)))

            var innerFlame = Path()
            innerFlame.move(to: CGPoint(x: -w * 0.18, y: h * 0.48))
            innerFlame.addLine(to: CGPoint(x: 0, y: h * 0.85))
            innerFlame.addLine(to: CGPoint(x: w * 0.18, y: h * 0.48))
            innerFlame.closeSubpath()
            ctx.fill(innerFlame, with: .color(Color.white.opacity(0.95)))
        }

        let bodyRect = CGRect(x: -w / 2, y: -h / 2, width: w, height: h)
        let bodyPath = Path(roundedRect: bodyRect, cornerRadius: 3.2 * scale)
        let bodyFill: Color = isNitroActive
            ? palette.accentCyan
            : (isInSweetSpot ? palette.accentGold : (palette.isDark ? Color.white : Color(red: 24 / 255, green: 24 / 255, blue: 28 / 255)))
        ctx.fill(bodyPath, with: .color(bodyFill))

        let windshield = CGRect(x: -w * 0.33, y: -h * 0.28, width: w * 0.66, height: h * 0.28)
        ctx.fill(
            Path(roundedRect: windshield, cornerRadius: 1.5 * scale),
            with: .color(Color.black.opacity(0.65))
        )

        let tailColor = isHandbrakeActive ? palette.accentRed : palette.accentRed.opacity(0.75)
        let tailH = (isHandbrakeActive ? 3.2 : 2.0) * scale
        let leftTail = CGRect(x: -w * 0.42, y: h * 0.36, width: w * 0.30, height: tailH)
        let rightTail = CGRect(x: w * 0.12, y: h * 0.36, width: w * 0.30, height: tailH)
        ctx.fill(Path(roundedRect: leftTail, cornerRadius: 1 * scale), with: .color(tailColor))
        ctx.fill(Path(roundedRect: rightTail, cornerRadius: 1 * scale), with: .color(tailColor))
    }

    private static func drawNitroSpeedLines(
        context: GraphicsContext,
        size: CGSize,
        elapsed: Double,
        cyan: Color
    ) {
        let phase = CGFloat((elapsed * 6.0).truncatingRemainder(dividingBy: 1.0))
        let xOffsets: [CGFloat] = [18, 36, size.width - 36, size.width - 18]
        for (i, x) in xOffsets.enumerated() {
            let baseY = ((CGFloat(i) * 0.27 + phase).truncatingRemainder(dividingBy: 1.0)) * size.height
            var line = Path()
            line.move(to: CGPoint(x: x, y: baseY - 70))
            line.addLine(to: CGPoint(x: x, y: baseY + 70))
            context.stroke(line, with: .color(cyan.opacity(0.35)), style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
        }
    }

    private static func drawCornerChevrons(
        context: GraphicsContext,
        size: CGSize,
        turnDirection: Double,
        color: Color
    ) {
        let isRight = turnDirection > 0
        let xEdge: CGFloat = isRight ? size.width - 26 : 26
        let dir: CGFloat = isRight ? 1 : -1
        for i in 0..<3 {
            let cy = size.height * 0.26 + CGFloat(i) * 20
            var chevron = Path()
            chevron.move(to: CGPoint(x: xEdge - dir * 8, y: cy - 7))
            chevron.addLine(to: CGPoint(x: xEdge + dir * 2, y: cy))
            chevron.addLine(to: CGPoint(x: xEdge - dir * 8, y: cy + 7))
            context.stroke(
                chevron,
                with: .color(color.opacity(0.85 - Double(i) * 0.2)),
                style: StrokeStyle(lineWidth: 3.0, lineCap: .round, lineJoin: .round)
            )
        }
    }
}
