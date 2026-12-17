import HairpinKit
import SwiftUI

/// Shared 60fps Canvas drawing helpers for track backdrop, procedural surface zones
/// (wet / gravel / ice), animated boost pads, and hazard road obstacles.
/// Used by both `PhoneStageRenderer` (solo) and `PKStageRenderer` (1v1 PK).
enum StageTrackElementsRenderer {
    static func drawBackdrop(
        context: GraphicsContext,
        size: CGSize,
        chapterTheme: ChapterTheme?,
        defaultColor: Color
    ) {
        let bgColor = chapterTheme.map {
            Color(red: $0.background.r, green: $0.background.g, blue: $0.background.b, opacity: $0.background.a)
        } ?? defaultColor
        context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(bgColor))
    }

    static func drawCenterDash(
        context: GraphicsContext,
        points: [TrackPoint],
        startIdx: Int,
        endIdx: Int,
        scale: CGFloat,
        chapterTheme: ChapterTheme?,
        toScreen: (Vec2) -> CGPoint
    ) {
        guard endIdx > startIdx else { return }
        var centerPath = Path()
        centerPath.move(to: toScreen(points[startIdx].position))
        for i in (startIdx + 1)...endIdx {
            centerPath.addLine(to: toScreen(points[i].position))
        }
        let dashColor: Color = chapterTheme.map {
            Color(red: $0.accent.r, green: $0.accent.g, blue: $0.accent.b, opacity: 0.24)
        } ?? Color.white.opacity(0.13)
        context.stroke(
            centerPath,
            with: .color(dashColor),
            style: StrokeStyle(lineWidth: 1.4 * scale, lineCap: .round, dash: [8 * scale, 10 * scale])
        )
    }

    static func drawSurfaceZones(
        context: GraphicsContext,
        points: [TrackPoint],
        startIdx: Int,
        endIdx: Int,
        scale: CGFloat,
        toScreen: (Vec2) -> CGPoint
    ) {
        guard endIdx > startIdx else { return }

        for i in startIdx..<endIdx {
            let pt0 = points[i]
            guard pt0.surface != .asphalt else { continue }
            let pt1 = points[i + 1]

            let l0 = toScreen(pt0.position - pt0.normal * pt0.halfWidth)
            let l1 = toScreen(pt1.position - pt1.normal * pt1.halfWidth)
            let r1 = toScreen(pt1.position + pt1.normal * pt1.halfWidth)
            let r0 = toScreen(pt0.position + pt0.normal * pt0.halfWidth)

            var quad = Path()
            quad.move(to: l0)
            quad.addLine(to: l1)
            quad.addLine(to: r1)
            quad.addLine(to: r0)
            quad.closeSubpath()

            let baseTint: Color
            let edgeAccent: Color
            switch pt0.surface {
            case .asphalt:
                continue
            case .wet:
                baseTint = Color(red: 0.12, green: 0.56, blue: 0.98).opacity(0.46)
                edgeAccent = Color(red: 0.42, green: 0.84, blue: 1.0)
            case .gravel:
                baseTint = Color(red: 0.78, green: 0.56, blue: 0.28).opacity(0.48)
                edgeAccent = Color(red: 0.96, green: 0.78, blue: 0.46)
            case .ice:
                baseTint = Color(red: 0.60, green: 0.91, blue: 1.0).opacity(0.54)
                edgeAccent = Color.white
            }

            context.fill(quad, with: .color(baseTint))

            // Lightweight deterministic procedural texture per segment.
            switch pt0.surface {
            case .asphalt:
                break
            case .wet:
                if i % 2 == 0 {
                    let laneShift = (i % 4 == 0 ? -0.35 : 0.25) * pt0.halfWidth
                    let s0 = toScreen(pt0.position + pt0.normal * (laneShift - pt0.halfWidth * 0.22))
                    let s1 = toScreen(pt1.position + pt1.normal * (laneShift + pt1.halfWidth * 0.28))
                    var sheen = Path()
                    sheen.move(to: s0)
                    sheen.addLine(to: s1)
                    context.stroke(
                        sheen,
                        with: .color(Color.white.opacity(0.28)),
                        style: StrokeStyle(lineWidth: 1.6 * scale, lineCap: .round)
                    )
                }
            case .gravel:
                let offsets: [Double] = [-0.62, -0.18, 0.24, 0.66]
                for (k, frac) in offsets.enumerated() {
                    let jitter = Double(((i * 7 + k * 13) % 9) - 4) * 0.04
                    let lat = (frac + jitter) * pt0.halfWidth
                    let along = Double(((i + k * 3) % 5) - 2) * 1.4
                    let dotPos = toScreen(pt0.position + pt0.normal * lat + pt0.tangent * along)
                    let dotR = (k % 2 == 0 ? 1.45 : 1.1) * scale
                    let dotColor = (k % 2 == 0)
                        ? Color(red: 0.95, green: 0.83, blue: 0.62).opacity(0.55)
                        : Color(red: 0.34, green: 0.22, blue: 0.10).opacity(0.50)
                    context.fill(
                        Path(ellipseIn: CGRect(x: dotPos.x - dotR, y: dotPos.y - dotR, width: dotR * 2, height: dotR * 2)),
                        with: .color(dotColor)
                    )
                }
            case .ice:
                if i % 2 == 0 {
                    let a = toScreen(pt0.position - pt0.normal * (pt0.halfWidth * 0.55))
                    let mid = toScreen((pt0.position + pt1.position) * 0.5 + pt0.normal * (i % 4 == 0 ? pt0.halfWidth * 0.18 : -pt0.halfWidth * 0.18))
                    let b = toScreen(pt1.position + pt1.normal * (pt1.halfWidth * 0.52))
                    var crack = Path()
                    crack.move(to: a)
                    crack.addLine(to: mid)
                    crack.addLine(to: b)
                    context.stroke(
                        crack,
                        with: .color(Color.white.opacity(0.45)),
                        style: StrokeStyle(lineWidth: 1.3 * scale, lineCap: .round, lineJoin: .round)
                    )
                }
            }

            // Crisp entry/exit boundary stripes where surface type changes.
            let prevSurface = i > 0 ? points[i - 1].surface : .asphalt
            if prevSurface != pt0.surface {
                var entryLine = Path()
                entryLine.move(to: l0)
                entryLine.addLine(to: r0)
                context.stroke(
                    entryLine,
                    with: .color(edgeAccent.opacity(0.85)),
                    style: StrokeStyle(lineWidth: 2.2 * scale, lineCap: .butt, dash: [5 * scale, 3.5 * scale])
                )
            }
            if pt1.surface != pt0.surface {
                var exitLine = Path()
                exitLine.move(to: l1)
                exitLine.addLine(to: r1)
                context.stroke(
                    exitLine,
                    with: .color(edgeAccent.opacity(0.70)),
                    style: StrokeStyle(lineWidth: 1.8 * scale, lineCap: .butt, dash: [5 * scale, 3.5 * scale])
                )
            }
        }
    }

    static func drawBoostPad(
        context: GraphicsContext,
        pad: BoostPad,
        scale: CGFloat,
        elapsed: Double,
        toScreen: (Vec2) -> CGPoint,
        color: Color
    ) {
        let norm = pad.tangent.rightNormal
        let halfW = pad.width * 0.48
        let halfL = pad.length * 0.52

        // Glowing deck polygon.
        let fl = toScreen(pad.centerPoint - norm * halfW + pad.tangent * halfL)
        let fr = toScreen(pad.centerPoint + norm * halfW + pad.tangent * halfL)
        let br = toScreen(pad.centerPoint + norm * halfW - pad.tangent * halfL)
        let bl = toScreen(pad.centerPoint - norm * halfW - pad.tangent * halfL)
        var deck = Path()
        deck.move(to: fl); deck.addLine(to: fr); deck.addLine(to: br); deck.addLine(to: bl)
        deck.closeSubpath()
        context.fill(deck, with: .color(color.opacity(0.24)))
        context.stroke(deck, with: .color(color.opacity(0.75)), lineWidth: 1.3 * scale)

        // Three animated forward-pulsing chevrons.
        let phase = (elapsed * 3.0).truncatingRemainder(dividingBy: 1.0)
        let steps: [Double] = [-9.0, 0.0, 9.0]
        for (idx, step) in steps.enumerated() {
            let pulse = 0.55 + 0.45 * sin((phase + Double(idx) * 0.33) * .pi * 2.0)
            let base = pad.centerPoint + pad.tangent * step
            let left = toScreen(base - norm * (halfW * 0.78) - pad.tangent * 3.8)
            let tip = toScreen(base + pad.tangent * 4.8)
            let right = toScreen(base + norm * (halfW * 0.78) - pad.tangent * 3.8)
            var chev = Path()
            chev.move(to: left); chev.addLine(to: tip); chev.addLine(to: right)
            context.stroke(
                chev,
                with: .color(color.opacity(0.45 + 0.55 * pulse)),
                style: StrokeStyle(lineWidth: 2.8 * scale, lineCap: .round, lineJoin: .round)
            )
            context.stroke(
                chev,
                with: .color(Color.white.opacity(0.50 * pulse)),
                style: StrokeStyle(lineWidth: 1.1 * scale, lineCap: .round, lineJoin: .round)
            )
        }
    }

    static func drawObstacle(
        context: GraphicsContext,
        obstacle: TrackObstacle,
        scale: CGFloat,
        toScreen: (Vec2) -> CGPoint,
        red: Color,
        gold: Color
    ) {
        let p = toScreen(obstacle.position)
        let r = CGFloat(obstacle.radius) * scale

        // Outer warning halo.
        let haloR = r * 1.45
        context.fill(
            Path(ellipseIn: CGRect(x: p.x - haloR, y: p.y - haloR, width: haloR * 2, height: haloR * 2)),
            with: .color(red.opacity(0.24))
        )

        // Core barrier body.
        let bodyRect = CGRect(x: p.x - r, y: p.y - r, width: r * 2, height: r * 2)
        let bodyPath = Path(ellipseIn: bodyRect)
        context.fill(bodyPath, with: .color(red))
        context.stroke(bodyPath, with: .color(gold), lineWidth: 2.0 * scale)

        // High-contrast white X hazard mark inside.
        let arm = r * 0.46
        var cross = Path()
        cross.move(to: CGPoint(x: p.x - arm, y: p.y - arm))
        cross.addLine(to: CGPoint(x: p.x + arm, y: p.y + arm))
        cross.move(to: CGPoint(x: p.x + arm, y: p.y - arm))
        cross.addLine(to: CGPoint(x: p.x - arm, y: p.y + arm))
        context.stroke(
            cross,
            with: .color(Color.white.opacity(0.92)),
            style: StrokeStyle(lineWidth: 1.8 * scale, lineCap: .round)
        )
    }
}
