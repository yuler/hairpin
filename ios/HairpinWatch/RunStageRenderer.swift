import HairpinKit
import SwiftUI

/// Pure 60fps Canvas stage renderer for `RunView` (road, apex zones, chevrons, skids, sparks, car).
enum RunStageRenderer {
    static func drawStage(
        context: GraphicsContext,
        size: CGSize,
        engine: RunEngine,
        palette: HPThemePalette,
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

        // 1. Visible track slice around current segment index.
        let pts = engine.track.points
        guard pts.count >= 2 else { return }
        let idx = engine.car.trackSegmentIndex
        let startIdx = max(0, idx - 22)
        let endIdx = min(pts.count - 1, idx + 44)

        var roadPath = Path()
        roadPath.move(to: toScreen(pts[startIdx].position))
        for i in (startIdx + 1)...endIdx {
            roadPath.addLine(to: toScreen(pts[i].position))
        }

        let fullWidth = CGFloat(engine.track.halfWidth * 2.0)
        // High-contrast walls + asphalt interior (OLED black or daylight paper white).
        context.stroke(
            roadPath,
            with: .color(palette.roadWall),
            style: StrokeStyle(lineWidth: fullWidth + 4.0, lineCap: .round, lineJoin: .round)
        )
        context.stroke(
            roadPath,
            with: .color(palette.roadAsphalt),
            style: StrokeStyle(lineWidth: fullWidth - 1.0, lineCap: .round, lineJoin: .round)
        )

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

        // 4. Twin drift skid marks.
        for seg in engine.skidSegments {
            let age = max(0, engine.elapsedTime - seg.createdAt)
            let alpha = max(0.08, 0.78 - age * 0.25)
            let baseColor: Color = switch seg.color {
            case .normal: palette.normalSkid.opacity(alpha * 0.55)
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

        // 6. Minimal top-down sports car with contrast cabin & reactive brake lights.
        drawCar(
            context: context,
            position: toScreen(engine.car.position),
            heading: engine.car.carHeading,
            palette: palette,
            isHandbrakeActive: isHandbrakeActive
        )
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
            with: .color(palette.carBody)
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
