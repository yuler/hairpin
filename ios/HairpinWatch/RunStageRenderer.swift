import HairpinKit
import SwiftUI

/// Pure 60fps Canvas stage renderer for `RunView` (road, apex zones, chevrons, skids, sparks, car).
enum RunStageRenderer {
    static func drawStage(
        context: GraphicsContext,
        size: CGSize,
        engine: RunEngine,
        palette: HPThemePalette,
        chapterTheme: ChapterTheme? = nil,
        ghostRecording: GhostRecording? = nil,
        cosmetics: CosmeticSelection = .default,
        isHandbrakeActive: Bool
    ) {
        let cam = engine.cameraCenter(viewportHeight: Double(size.height))
        let screenCenter = CGPoint(x: size.width * 0.5, y: size.height * 0.52)

        func toScreen(_ world: Vec2) -> CGPoint {
            CGPoint(
                x: screenCenter.x + CGFloat(world.x - cam.x),
                y: screenCenter.y + CGFloat(world.y - cam.y)
            )
        }

        // 1. Visible track slice around current segment index (supports variable road width).
        let pts = engine.track.points
        guard pts.count >= 2 else { return }
        let idx = engine.car.trackSegmentIndex
        let startIdx = max(0, idx - 22)
        let endIdx = min(pts.count - 1, idx + 44)

        var roadPoly = Path()
        var leftRail = Path()
        var rightRail = Path()

        let firstPt = pts[startIdx]
        let firstLeft = toScreen(firstPt.position - firstPt.normal * firstPt.halfWidth)
        let firstRight = toScreen(firstPt.position + firstPt.normal * firstPt.halfWidth)
        roadPoly.move(to: firstLeft)
        leftRail.move(to: firstLeft)
        rightRail.move(to: firstRight)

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

        let asphaltColor = chapterTheme.map {
            Color(red: $0.asphalt.r, green: $0.asphalt.g, blue: $0.asphalt.b, opacity: $0.asphalt.a)
        } ?? palette.roadAsphalt
        let railColor = chapterTheme.map {
            Color(red: $0.rail.r, green: $0.rail.g, blue: $0.rail.b, opacity: $0.rail.a)
        } ?? palette.roadWall

        context.fill(roadPoly, with: .color(asphaltColor))

        // 1a. Surface grip zone tints (wet / gravel / ice).
        for i in startIdx..<endIdx {
            let pt0 = pts[i]
            guard pt0.surface != .asphalt else { continue }
            let pt1 = pts[i + 1]
            let tint: Color = switch pt0.surface {
            case .asphalt: .clear
            case .wet: Color(red: 0.16, green: 0.56, blue: 0.96).opacity(0.22)
            case .gravel: Color(red: 0.78, green: 0.62, blue: 0.38).opacity(0.24)
            case .ice: Color(red: 0.68, green: 0.92, blue: 1.0).opacity(0.28)
            }
            var quad = Path()
            quad.move(to: toScreen(pt0.position - pt0.normal * pt0.halfWidth))
            quad.addLine(to: toScreen(pt1.position - pt1.normal * pt1.halfWidth))
            quad.addLine(to: toScreen(pt1.position + pt1.normal * pt1.halfWidth))
            quad.addLine(to: toScreen(pt0.position + pt0.normal * pt0.halfWidth))
            quad.closeSubpath()
            context.fill(quad, with: .color(tint))
        }

        context.stroke(leftRail, with: .color(railColor), style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
        context.stroke(rightRail, with: .color(railColor), style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))

        // 1b. Boost Pads & Road Obstacles.
        for pad in engine.track.boostPads {
            guard abs(pad.distance - engine.lastQuery.distanceAlongTrack) <= 300 else { continue }
            drawBoostPad(context: context, pad: pad, toScreen: toScreen, color: palette.cyan)
        }
        for obs in engine.track.obstacles {
            guard abs(obs.distance - engine.lastQuery.distanceAlongTrack) <= 300 else { continue }
            let p = toScreen(obs.position)
            let r = CGFloat(obs.radius)
            context.fill(
                Path(ellipseIn: CGRect(x: p.x - r, y: p.y - r, width: r * 2, height: r * 2)),
                with: .color(palette.red)
            )
            context.stroke(
                Path(ellipseIn: CGRect(x: p.x - r, y: p.y - r, width: r * 2, height: r * 2)),
                with: .color(palette.gold),
                lineWidth: 1.5
            )
        }

        // 1b. Optional onboarding racing guide line.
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
                    with: .color(palette.cyan.opacity(0.32)),
                    style: StrokeStyle(lineWidth: 1.6, lineCap: .round, dash: [5, 6])
                )
            }
        }

        // 1c. Checkered finish gate when visible in Time Trial mode.
        if engine.runMode == .timeTrial {
            let finishDist = engine.track.finishDistance
            if finishDist >= engine.lastQuery.distanceAlongTrack - 140
                && finishDist <= engine.lastQuery.distanceAlongTrack + 360 {
                let fp = engine.track.sample(atDistance: finishDist)
                drawCheckeredGate(context: context, point: fp, toScreen: toScreen, palette: palette)
            }
        }

        // 2. Golden dashed inner apex lines.
        for zone in engine.track.apexZones {
            guard zone.endDistance >= engine.lastQuery.distanceAlongTrack - 120,
                  zone.startDistance <= engine.lastQuery.distanceAlongTrack + 320,
                  zone.innerArcPoints.count >= 2 else { continue }
            var apexPath = Path()
            apexPath.move(to: toScreen(zone.innerArcPoints[0]))
            for p in zone.innerArcPoints.dropFirst() {
                apexPath.addLine(to: toScreen(p))
            }
            context.stroke(
                apexPath,
                with: .color(palette.gold),
                style: StrokeStyle(lineWidth: 2.2, lineCap: .round, dash: [4, 4])
            )

            let peak = toScreen(zone.peakPoint)
            context.fill(
                Path(ellipseIn: CGRect(x: peak.x - 3.5, y: peak.y - 3.5, width: 7, height: 7)),
                with: .color(palette.gold.opacity(0.9))
            )
            context.stroke(
                Path(ellipseIn: CGRect(x: peak.x - 8, y: peak.y - 8, width: 16, height: 16)),
                with: .color(palette.gold.opacity(0.5)),
                lineWidth: 1.2
            )
        }

        // 3. 0.5s pre-corner blue chevrons.
        if let warning = engine.lastQuery.upcomingWarning {
            drawCornerChevrons(context: context, size: size, turnDirection: warning.turnDirection, palette: palette)
        }

        // 4. Twin drift skid marks (tinted by equipped TrailStyle).
        let trailColor = cosmetics.trail == .classic
            ? palette.normalSkid
            : Color(red: cosmetics.trail.primaryColor.r, green: cosmetics.trail.primaryColor.g, blue: cosmetics.trail.primaryColor.b)
        for seg in engine.skidSegments {
            let age = max(0, engine.elapsedTime - seg.createdAt)
            let alpha = max(0.08, 0.78 - age * 0.25)
            let baseColor: Color = switch seg.color {
            case .normal: trailColor.opacity(alpha * (cosmetics.trail == .classic ? 0.55 : 0.78))
            case .apexGold: palette.gold.opacity(alpha)
            case .wallRed: palette.red.opacity(alpha * 0.85)
            }

            var left = Path()
            left.move(to: toScreen(seg.leftStart))
            left.addLine(to: toScreen(seg.leftEnd))
            context.stroke(left, with: .color(baseColor), style: StrokeStyle(lineWidth: 2.1, lineCap: .round))

            var right = Path()
            right.move(to: toScreen(seg.rightStart))
            right.addLine(to: toScreen(seg.rightEnd))
            context.stroke(right, with: .color(baseColor.opacity(0.7)), style: StrokeStyle(lineWidth: 2.1, lineCap: .round))
        }

        // 5. Wall-hit & apex sparks.
        for spark in engine.sparks {
            let p = toScreen(spark.position)
            let tail = toScreen(spark.position - spark.velocity * 0.05)
            var line = Path()
            line.move(to: p)
            line.addLine(to: tail)
            context.stroke(
                line,
                with: .color(spark.isGold ? palette.gold : palette.redLight),
                style: StrokeStyle(lineWidth: 1.8, lineCap: .round)
            )
        }

        // 5b. Personal Best Ghost Car (translucent cyan silhouette).
        if let ghost = ghostRecording, let frame = ghost.sample(at: engine.elapsedTime) {
            drawGhostCar(
                context: context,
                position: toScreen(frame.position),
                heading: frame.heading,
                tint: palette.cyan
            )
        }

        // 6. Minimal top-down sports car with equipped CarLivery & reactive brake lights.
        let bodyColor = cosmetics.livery == .stock
            ? palette.carBody
            : Color(red: cosmetics.livery.primaryColor.r, green: cosmetics.livery.primaryColor.g, blue: cosmetics.livery.primaryColor.b)
        drawCar(
            context: context,
            position: toScreen(engine.car.position),
            heading: engine.car.carHeading,
            bodyColor: bodyColor,
            palette: palette,
            isHandbrakeActive: isHandbrakeActive
        )
    }

    private static func drawGhostCar(
        context: GraphicsContext,
        position: CGPoint,
        heading: Double,
        tint: Color
    ) {
        var ghostCtx = context
        ghostCtx.translateBy(x: position.x, y: position.y)
        ghostCtx.rotate(by: .radians(heading + .pi / 2.0))
        let bodyRect = CGRect(x: -7.5, y: -14, width: 15, height: 28)
        let path = Path(roundedRect: bodyRect, cornerRadius: 4.5)
        ghostCtx.fill(path, with: .color(tint.opacity(0.24)))
        ghostCtx.stroke(path, with: .color(tint.opacity(0.72)), style: StrokeStyle(lineWidth: 1.4, dash: [3, 2]))
    }

    private static func drawBoostPad(
        context: GraphicsContext,
        pad: BoostPad,
        toScreen: (Vec2) -> CGPoint,
        color: Color
    ) {
        let norm = pad.tangent.rightNormal
        let halfW = pad.width * 0.45
        for step in [-9.0, 0.0, 9.0] {
            let base = pad.centerPoint + pad.tangent * step
            let left = toScreen(base - norm * halfW - pad.tangent * 4.0)
            let tip = toScreen(base + pad.tangent * 5.0)
            let right = toScreen(base + norm * halfW - pad.tangent * 4.0)
            var chev = Path()
            chev.move(to: left); chev.addLine(to: tip); chev.addLine(to: right)
            context.stroke(chev, with: .color(color.opacity(0.90)), style: StrokeStyle(lineWidth: 2.2, lineCap: .round, lineJoin: .round))
        }
    }

    private static func drawCheckeredGate(
        context: GraphicsContext,
        point: TrackPoint,
        toScreen: (Vec2) -> CGPoint,
        palette: HPThemePalette
    ) {
        let cells = 6
        let fullW = point.halfWidth * 2.0
        let cellW = fullW / Double(cells)
        let depth = 5.0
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
                context.fill(quad, with: .color(isLight ? palette.primaryText : palette.background))
            }
        }
    }

    private static func drawCornerChevrons(
        context: GraphicsContext,
        size: CGSize,
        turnDirection: Double,
        palette: HPThemePalette
    ) {
        let isLeft = turnDirection < 0
        let baseX: CGFloat = isLeft ? size.width * 0.34 : size.width * 0.66
        let baseY: CGFloat = max(56, size.height * 0.25)
        let dir: CGFloat = isLeft ? -1 : 1

        for offsetIndex in 0..<2 {
            let ox = baseX + CGFloat(offsetIndex) * (dir * 8)
            var chevron = Path()
            chevron.move(to: CGPoint(x: ox - dir * 4, y: baseY - 6))
            chevron.addLine(to: CGPoint(x: ox + dir * 3, y: baseY))
            chevron.addLine(to: CGPoint(x: ox - dir * 4, y: baseY + 6))
            context.stroke(
                chevron,
                with: .color(palette.cyan.opacity(0.92)),
                style: StrokeStyle(lineWidth: 2.2, lineCap: .round, lineJoin: .round)
            )
        }
    }

    private static func drawCar(
        context: GraphicsContext,
        position: CGPoint,
        heading: Double,
        bodyColor: Color,
        palette: HPThemePalette,
        isHandbrakeActive: Bool
    ) {
        var carCtx = context
        carCtx.translateBy(x: position.x, y: position.y)
        // Car body points along -Y in local coords; heading=0 points along +X, so add +pi/2.
        carCtx.rotate(by: .radians(heading + .pi / 2.0))

        let bodyRect = CGRect(x: -7.5, y: -14, width: 15, height: 28)
        carCtx.fill(
            Path(roundedRect: bodyRect, cornerRadius: 4.5),
            with: .color(bodyColor)
        )

        let cabinRect = CGRect(x: -5, y: -6.5, width: 10, height: 9.5)
        carCtx.fill(
            Path(roundedRect: cabinRect, cornerRadius: 2),
            with: .color(palette.carCabin)
        )

        if isHandbrakeActive {
            let glowRect = CGRect(x: -8.5, y: 10.5, width: 17, height: 6.5)
            carCtx.fill(
                Path(roundedRect: glowRect, cornerRadius: 3),
                with: .color(palette.tailLight.opacity(0.45))
            )
            let brakeStrip = CGRect(x: -6.8, y: 11.6, width: 13.6, height: 3.2)
            carCtx.fill(
                Path(roundedRect: brakeStrip, cornerRadius: 1.4),
                with: .color(palette.redLight)
            )
        } else {
            let leftTail = CGRect(x: -6.5, y: 12, width: 4.2, height: 2.4)
            let rightTail = CGRect(x: 2.3, y: 12, width: 4.2, height: 2.4)
            carCtx.fill(Path(roundedRect: leftTail, cornerRadius: 1), with: .color(palette.tailLight))
            carCtx.fill(Path(roundedRect: rightTail, cornerRadius: 1), with: .color(palette.tailLight))
        }
    }
}
