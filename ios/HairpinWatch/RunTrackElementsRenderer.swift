import HairpinKit
import SwiftUI

/// Lightweight 60fps watchOS Canvas drawing helpers for chapter backdrop, centerline dash,
/// procedural surface grip zones (wet / gravel / ice), animated boost pads, and hazard obstacles.
enum RunTrackElementsRenderer {
    static func drawBackdrop(
        context: GraphicsContext,
        size: CGSize,
        chapterTheme: ChapterTheme?
    ) {
        guard let theme = chapterTheme else { return }
        let bg = Color(red: theme.background.r, green: theme.background.g, blue: theme.background.b, opacity: theme.background.a)
        context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(bg))
    }

    static func drawCenterDash(
        context: GraphicsContext,
        points: [TrackPoint],
        startIdx: Int,
        endIdx: Int,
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
        } ?? Color.white.opacity(0.12)
        context.stroke(
            centerPath,
            with: .color(dashColor),
            style: StrokeStyle(lineWidth: 1.2, lineCap: .round, dash: [6, 8])
        )
    }

    static func drawSurfaceZones(
        context: GraphicsContext,
        points: [TrackPoint],
        startIdx: Int,
        endIdx: Int,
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

            let tint: Color
            let edgeAccent: Color
            switch pt0.surface {
            case .asphalt: continue
            case .wet:
                tint = Color(red: 0.12, green: 0.56, blue: 0.98).opacity(0.44)
                edgeAccent = Color(red: 0.42, green: 0.84, blue: 1.0)
            case .gravel:
                tint = Color(red: 0.78, green: 0.56, blue: 0.28).opacity(0.46)
                edgeAccent = Color(red: 0.96, green: 0.78, blue: 0.46)
            case .ice:
                tint = Color(red: 0.60, green: 0.91, blue: 1.0).opacity(0.52)
                edgeAccent = Color.white
            }

            var quad = Path()
            quad.move(to: l0); quad.addLine(to: l1); quad.addLine(to: r1); quad.addLine(to: r0)
            quad.closeSubpath()
            context.fill(quad, with: .color(tint))

            switch pt0.surface {
            case .asphalt: break
            case .wet:
                if i % 2 == 0 {
                    let shift = (i % 4 == 0 ? -0.32 : 0.24) * pt0.halfWidth
                    var sheen = Path()
                    sheen.move(to: toScreen(pt0.position + pt0.normal * (shift - pt0.halfWidth * 0.2)))
                    sheen.addLine(to: toScreen(pt1.position + pt1.normal * (shift + pt1.halfWidth * 0.25)))
                    context.stroke(sheen, with: .color(Color.white.opacity(0.26)), style: StrokeStyle(lineWidth: 1.3, lineCap: .round))
                }
            case .gravel:
                for (k, frac) in [-0.55, 0.0, 0.55].enumerated() {
                    let dot = toScreen(pt0.position + pt0.normal * (frac * pt0.halfWidth))
                    let dotR: CGFloat = k == 1 ? 1.3 : 1.0
                    context.fill(
                        Path(ellipseIn: CGRect(x: dot.x - dotR, y: dot.y - dotR, width: dotR * 2, height: dotR * 2)),
                        with: .color(Color(red: 0.95, green: 0.83, blue: 0.62).opacity(0.55))
                    )
                }
            case .ice:
                if i % 2 == 0 {
                    var crack = Path()
                    crack.move(to: toScreen(pt0.position - pt0.normal * (pt0.halfWidth * 0.52)))
                    crack.addLine(to: toScreen(pt1.position + pt1.normal * (pt1.halfWidth * 0.50)))
                    context.stroke(crack, with: .color(Color.white.opacity(0.42)), style: StrokeStyle(lineWidth: 1.1, lineCap: .round))
                }
            }

            let prevSurface = i > 0 ? points[i - 1].surface : .asphalt
            if prevSurface != pt0.surface {
                var entry = Path()
                entry.move(to: l0); entry.addLine(to: r0)
                context.stroke(entry, with: .color(edgeAccent.opacity(0.85)), style: StrokeStyle(lineWidth: 1.8, dash: [4, 3]))
            }
            if pt1.surface != pt0.surface {
                var exit = Path()
                exit.move(to: l1); exit.addLine(to: r1)
                context.stroke(exit, with: .color(edgeAccent.opacity(0.68)), style: StrokeStyle(lineWidth: 1.5, dash: [4, 3]))
            }
        }
    }

    static func drawBoostPad(
        context: GraphicsContext,
        pad: BoostPad,
        elapsed: Double,
        toScreen: (Vec2) -> CGPoint,
        color: Color
    ) {
        let norm = pad.tangent.rightNormal
        let halfW = pad.width * 0.46
        let halfL = pad.length * 0.50

        let fl = toScreen(pad.centerPoint - norm * halfW + pad.tangent * halfL)
        let fr = toScreen(pad.centerPoint + norm * halfW + pad.tangent * halfL)
        let br = toScreen(pad.centerPoint + norm * halfW - pad.tangent * halfL)
        let bl = toScreen(pad.centerPoint - norm * halfW - pad.tangent * halfL)
        var deck = Path()
        deck.move(to: fl); deck.addLine(to: fr); deck.addLine(to: br); deck.addLine(to: bl)
        deck.closeSubpath()
        context.fill(deck, with: .color(color.opacity(0.24)))
        context.stroke(deck, with: .color(color.opacity(0.75)), lineWidth: 1.1)

        let phase = (elapsed * 3.0).truncatingRemainder(dividingBy: 1.0)
        for (idx, step) in [-8.5, 0.0, 8.5].enumerated() {
            let pulse = 0.55 + 0.45 * sin((phase + Double(idx) * 0.33) * .pi * 2.0)
            let base = pad.centerPoint + pad.tangent * step
            let left = toScreen(base - norm * (halfW * 0.78) - pad.tangent * 3.5)
            let tip = toScreen(base + pad.tangent * 4.5)
            let right = toScreen(base + norm * (halfW * 0.78) - pad.tangent * 3.5)
            var chev = Path()
            chev.move(to: left); chev.addLine(to: tip); chev.addLine(to: right)
            context.stroke(
                chev,
                with: .color(color.opacity(0.45 + 0.55 * pulse)),
                style: StrokeStyle(lineWidth: 2.3, lineCap: .round, lineJoin: .round)
            )
        }
    }

    static func drawObstacle(
        context: GraphicsContext,
        obstacle: TrackObstacle,
        toScreen: (Vec2) -> CGPoint,
        red: Color,
        gold: Color
    ) {
        let p = toScreen(obstacle.position)
        let r = CGFloat(obstacle.radius)
        let haloR = r * 1.4
        context.fill(
            Path(ellipseIn: CGRect(x: p.x - haloR, y: p.y - haloR, width: haloR * 2, height: haloR * 2)),
            with: .color(red.opacity(0.24))
        )
        let circle = Path(ellipseIn: CGRect(x: p.x - r, y: p.y - r, width: r * 2, height: r * 2))
        context.fill(circle, with: .color(red))
        context.stroke(circle, with: .color(gold), lineWidth: 1.6)
        let arm = r * 0.46
        var cross = Path()
        cross.move(to: CGPoint(x: p.x - arm, y: p.y - arm)); cross.addLine(to: CGPoint(x: p.x + arm, y: p.y + arm))
        cross.move(to: CGPoint(x: p.x + arm, y: p.y - arm)); cross.addLine(to: CGPoint(x: p.x - arm, y: p.y + arm))
        context.stroke(cross, with: .color(Color.white.opacity(0.92)), style: StrokeStyle(lineWidth: 1.5, lineCap: .round))
    }
}
