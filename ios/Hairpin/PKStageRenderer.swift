import HairpinKit
import SwiftUI

/// Transient spark particle spawned at `CarCollisionEvent.contactPoint` on car-to-car impacts.
struct PKCollisionSpark: Sendable {
    var position: Vec2
    var velocity: Vec2
    var remainingLife: Double
    let maxLife: Double
    let isWhiteHot: Bool
}

/// Dual-car landscape Canvas renderer for 1v1 real-time PK.
/// Renders the local car in crisp white, the opponent car in cyan, plus collision spark particles.
enum PKStageRenderer {
    static func drawPKStage(
        context: GraphicsContext,
        size: CGSize,
        matchEngine: MatchEngine,
        localSlot: PKPlayerSlot,
        palette: CompanionPalette,
        chapterTheme: ChapterTheme? = nil,
        isLocalHandbrakeActive: Bool,
        collisionSparks: [PKCollisionSpark],
        cameraPosition: Vec2,
        cameraWorldRotation: Double,
        cameraZoomNormalized: Double
    ) {
        let localEngine = matchEngine.engine(for: localSlot)
        let opponentEngine = matchEngine.engine(for: localSlot.opponent)

        let isLandscape = size.width > size.height
        let referenceSpan = min(size.width, size.height)
        let closeScale = isLandscape
            ? max(1.45, min(referenceSpan / 210.0, 1.95))
            : max(1.55, min(size.width / 195.0, 2.05))
        let overviewScale = isLandscape
            ? max(0.88, min(referenceSpan / 335.0, 1.18))
            : max(0.92, min(size.width / 335.0, 1.22))
        let laneZoom = TrackLaneMetrics.cameraZoomFactor(forHalfWidth: localEngine.lastQuery.halfWidth)
        let scale = CGFloat(Math2D.lerp(Double(closeScale), Double(overviewScale), t: cameraZoomNormalized) * laneZoom)
        let anchorYRatio = isLandscape
            ? CGFloat(Math2D.lerp(0.60, 0.54, t: cameraZoomNormalized))
            : CGFloat(Math2D.lerp(0.62, 0.56, t: cameraZoomNormalized))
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

        // 0. Chapter-tinted off-road mountain backdrop.
        StageTrackElementsRenderer.drawBackdrop(
            context: context,
            size: size,
            chapterTheme: chapterTheme,
            defaultColor: Color(red: 5 / 255, green: 5 / 255, blue: 7 / 255)
        )

        // 1. Nitro / Boost Pad speed lines for local car.
        let isLocalBoostActive = localEngine.isNitroActive || localEngine.isBoostPadActive
        if isLocalBoostActive {
            PhoneStageRenderer.drawNitroSpeedLines(
                context: context,
                size: size,
                elapsed: localEngine.elapsedTime,
                cyan: palette.accentCyan
            )
        }

        // 2. Visible track slice around local car.
        let pts = matchEngine.track.points
        guard pts.count >= 2 else { return }
        let idx = localEngine.car.trackSegmentIndex
        let startIdx = max(0, idx - 64)
        let endIdx = min(pts.count - 1, idx + 148)

        let roadWallColor = chapterTheme.map {
            Color(red: $0.rail.r, green: $0.rail.g, blue: $0.rail.b, opacity: $0.rail.a)
        } ?? Color.white.opacity(0.84)
        let roadAsphaltColor = chapterTheme.map {
            Color(red: $0.asphalt.r, green: $0.asphalt.g, blue: $0.asphalt.b, opacity: $0.asphalt.a)
        } ?? Color(red: 7 / 255, green: 7 / 255, blue: 10 / 255)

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

        // Centerline dash & procedural surface grip zones (shared with PhoneStageRenderer).
        StageTrackElementsRenderer.drawCenterDash(
            context: context,
            points: pts,
            startIdx: startIdx,
            endIdx: endIdx,
            scale: scale,
            chapterTheme: chapterTheme,
            toScreen: toScreen
        )
        StageTrackElementsRenderer.drawSurfaceZones(
            context: context,
            points: pts,
            startIdx: startIdx,
            endIdx: endIdx,
            scale: scale,
            toScreen: toScreen
        )

        context.stroke(leftRail, with: .color(roadWallColor), style: StrokeStyle(lineWidth: 2.6 * scale, lineCap: .round, lineJoin: .round))
        context.stroke(rightRail, with: .color(roadWallColor), style: StrokeStyle(lineWidth: 2.6 * scale, lineCap: .round, lineJoin: .round))

        // Boost pads & obstacles.
        let localDist = localEngine.lastQuery.distanceAlongTrack
        for pad in matchEngine.track.boostPads where abs(pad.distance - localDist) <= 460 {
            StageTrackElementsRenderer.drawBoostPad(
                context: context,
                pad: pad,
                scale: scale,
                elapsed: localEngine.elapsedTime,
                toScreen: toScreen,
                color: palette.accentCyan
            )
        }
        for obs in matchEngine.track.obstacles where abs(obs.distance - localDist) <= 460 {
            StageTrackElementsRenderer.drawObstacle(
                context: context,
                obstacle: obs,
                scale: scale,
                toScreen: toScreen,
                red: palette.accentRed,
                gold: palette.accentGold
            )
        }

        // Checkered finish gate in Time Trial PK mode.
        if matchEngine.winMode == .timeTrial {
            let finishDist = matchEngine.track.finishDistance
            if finishDist >= localDist - 220 && finishDist <= localDist + 520 {
                let fp = matchEngine.track.sample(atDistance: finishDist)
                PhoneStageRenderer.drawCheckeredGate(context: context, point: fp, toScreen: toScreen)
            }
        }

        // Golden apex zones.
        for zone in matchEngine.track.apexZones {
            guard zone.endDistance >= localDist - 180,
                  zone.startDistance <= localDist + 480,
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

        // Upcoming corner chevrons.
        if let warning = localEngine.lastQuery.upcomingWarning {
            PhoneStageRenderer.drawCornerChevrons(
                context: context,
                size: size,
                turnDirection: warning.turnDirection,
                color: palette.accentCyan
            )
        }

        // 3. Skid marks for opponent (cyan tint) and local car (white/gold).
        drawSkids(context: context, engine: opponentEngine, baseColor: palette.accentCyan, scale: scale, palette: palette, toScreen: toScreen)
        drawSkids(context: context, engine: localEngine, baseColor: .white, scale: scale, palette: palette, toScreen: toScreen)

        // 4. Engine sparks for both cars.
        drawSparks(context: context, sparks: opponentEngine.sparks, scale: scale, palette: palette, toScreen: toScreen)
        drawSparks(context: context, sparks: localEngine.sparks, scale: scale, palette: palette, toScreen: toScreen)

        // 5. Opponent car (real physical car in cyan).
        let opponentCenter = toScreen(opponentEngine.car.position)
        PhoneStageRenderer.drawCar(
            context: context,
            center: opponentCenter,
            heading: opponentEngine.car.carHeading + cameraWorldRotation,
            scale: scale,
            liveryColor: palette.accentCyan,
            palette: palette,
            isHandbrakeActive: false,
            isNitroActive: opponentEngine.isNitroActive || opponentEngine.isBoostPadActive,
            isInSweetSpot: false
        )

        // 6. Local car (real physical car in crisp white).
        PhoneStageRenderer.drawCar(
            context: context,
            center: toScreen(localEngine.car.position),
            heading: localEngine.car.carHeading + cameraWorldRotation,
            scale: scale,
            liveryColor: .white,
            palette: palette,
            isHandbrakeActive: isLocalHandbrakeActive,
            isNitroActive: isLocalBoostActive,
            isInSweetSpot: localEngine.isInSweetSpot
        )

        // 7. Car-to-car collision spark burst particles at contactPoint.
        for spark in collisionSparks {
            let p = toScreen(spark.position)
            let alpha = Math2D.clamp(spark.remainingLife / max(0.05, spark.maxLife), min: 0.08, max: 1.0)
            let r = (spark.isWhiteHot ? 2.6 : 2.1) * scale
            let color = spark.isWhiteHot ? Color.white : palette.accentGold
            context.fill(
                Path(ellipseIn: CGRect(x: p.x - r, y: p.y - r, width: r * 2, height: r * 2)),
                with: .color(color.opacity(alpha))
            )
        }
    }

    private static func drawSkids(
        context: GraphicsContext,
        engine: RunEngine,
        baseColor: Color,
        scale: CGFloat,
        palette: CompanionPalette,
        toScreen: (Vec2) -> CGPoint
    ) {
        let count = engine.skidSegments.count
        for (i, seg) in engine.skidSegments.enumerated() {
            let ageAlpha = Double(i + 1) / Double(max(1, count))
            let color: Color = switch seg.color {
            case .normal: baseColor.opacity(0.18 + 0.42 * ageAlpha)
            case .apexGold: palette.accentGold.opacity(0.30 + 0.56 * ageAlpha)
            case .wallRed: palette.accentRed.opacity(0.32 + 0.54 * ageAlpha)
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
    }

    private static func drawSparks(
        context: GraphicsContext,
        sparks: [SparkParticle],
        scale: CGFloat,
        palette: CompanionPalette,
        toScreen: (Vec2) -> CGPoint
    ) {
        for spark in sparks {
            let p = toScreen(spark.position)
            let alpha = Math2D.clamp(spark.remainingLife / 0.38, min: 0.1, max: 1.0)
            let r = 2.0 * scale
            context.fill(
                Path(ellipseIn: CGRect(x: p.x - r, y: p.y - r, width: r * 2, height: r * 2)),
                with: .color((spark.isGold ? palette.accentGold : palette.accentRed).opacity(alpha))
            )
        }
    }
}
