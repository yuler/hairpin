import HairpinKit
import SwiftUI

/// Lightweight 60fps watchOS Canvas drawing helpers for Prototype 05 figurative road elements
/// (organic puddles WATER / faceted polygonal stones GRAVEL / snow banks & snowflakes ICE),
/// animated boost pads, and hazard obstacles.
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

    /// Renders dynamic multi-lane dashed dividers (2–5 lanes) with smooth fade-out in transition zones
    /// and inward merge chevrons along narrowing throats.
    static func drawCenterDash(
        context: GraphicsContext,
        points: [TrackPoint],
        startIdx: Int,
        endIdx: Int,
        chapterTheme: ChapterTheme?,
        toScreen: (Vec2) -> CGPoint
    ) {
        guard endIdx > startIdx else { return }

        let centerBaseColor: Color = chapterTheme.map {
            Color(red: $0.accent.r, green: $0.accent.g, blue: $0.accent.b, opacity: 0.28)
        } ?? Color.white.opacity(0.20)
        let sideBaseColor: Color = chapterTheme.map {
            Color(red: $0.accent.r, green: $0.accent.g, blue: $0.accent.b, opacity: 0.17)
        } ?? Color.white.opacity(0.12)
        let mergeCueColor = Color(red: 251 / 255, green: 191 / 255, blue: 36 / 255)

        var centerFull = Path()
        var sideFull = Path()
        var centerFade = Path()
        var sideFade = Path()
        var mergeCues = Path()

        for i in startIdx..<endIdx {
            let pt0 = points[i]
            let pt1 = points[i + 1]
            let midHW = (pt0.halfWidth + pt1.halfWidth) * 0.5
            let minHW = min(pt0.halfWidth, pt1.halfWidth)

            let widthDrop = pt0.halfWidth - pt1.halfWidth
            if widthDrop > 0.25 && i % 2 == 0 {
                let inset = max(6.0, pt0.halfWidth - 6.0)
                let fwd = pt0.tangent
                let norm = pt0.normal
                for side in [-1.0, 1.0] {
                    let base = pt0.position + norm * (side * inset)
                    let tip = base + fwd * 7.0 - norm * (side * 4.0)
                    let outerTail = base - fwd * 3.5 + norm * (side * 1.2)
                    let innerTail = base - fwd * 3.5 - norm * (side * 4.5)
                    mergeCues.move(to: toScreen(outerTail))
                    mergeCues.addLine(to: toScreen(tip))
                    mergeCues.addLine(to: toScreen(innerTail))
                }
            }

            guard pt0.distance.truncatingRemainder(dividingBy: 24.0) < 11.0 else { continue }

            let lanes = TrackLaneMetrics.continuousLanes(forHalfWidth: midHW)
            let nearest = max(TrackLaneMetrics.minLanes, min(TrackLaneMetrics.maxLanes, Int(lanes.rounded())))
            let distFromInt = abs(lanes - Double(nearest))
            guard distFromInt < 0.42 else { continue }

            let isFading = distFromInt >= 0.22
            let offsets = TrackLaneMetrics.dividerOffsets(forLanes: nearest)
            for offset in offsets {
                guard abs(offset) < minHW - 4.0 else { continue }
                let p0 = toScreen(pt0.position + pt0.normal * offset)
                let p1 = toScreen(pt1.position + pt1.normal * offset)
                let isCenter = abs(offset) < 0.5
                if isFading {
                    if isCenter {
                        centerFade.move(to: p0); centerFade.addLine(to: p1)
                    } else {
                        sideFade.move(to: p0); sideFade.addLine(to: p1)
                    }
                } else {
                    if isCenter {
                        centerFull.move(to: p0); centerFull.addLine(to: p1)
                    } else {
                        sideFull.move(to: p0); sideFull.addLine(to: p1)
                    }
                }
            }
        }

        if !sideFull.isEmpty {
            context.stroke(sideFull, with: .color(sideBaseColor), style: StrokeStyle(lineWidth: 1.0, lineCap: .round))
        }
        if !centerFull.isEmpty {
            context.stroke(centerFull, with: .color(centerBaseColor), style: StrokeStyle(lineWidth: 1.3, lineCap: .round))
        }
        if !sideFade.isEmpty {
            context.stroke(sideFade, with: .color(sideBaseColor.opacity(0.45)), style: StrokeStyle(lineWidth: 0.9, lineCap: .round))
        }
        if !centerFade.isEmpty {
            context.stroke(centerFade, with: .color(centerBaseColor.opacity(0.45)), style: StrokeStyle(lineWidth: 1.15, lineCap: .round))
        }
        if !mergeCues.isEmpty {
            context.stroke(
                mergeCues,
                with: .color(mergeCueColor.opacity(0.55)),
                style: StrokeStyle(lineWidth: 1.3, lineCap: .round, lineJoin: .round)
            )
        }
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
                tint = Color(red: 19 / 255, green: 102 / 255, blue: 168 / 255).opacity(0.46)
                edgeAccent = Color(red: 125 / 255, green: 211 / 255, blue: 252 / 255)
            case .gravel:
                tint = Color(red: 166 / 255, green: 118 / 255, blue: 62 / 255).opacity(0.52)
                edgeAccent = Color(red: 245 / 255, green: 194 / 255, blue: 112 / 255)
            case .ice:
                tint = Color(red: 125 / 255, green: 211 / 255, blue: 252 / 255).opacity(0.46)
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
                    let latFrac = [Double(-0.42), 0.34, -0.14, 0.46][i % 4]
                    let c = toScreen((pt0.position + pt1.position) * 0.5 + pt0.normal * (pt0.halfWidth * latFrac))
                    let rx: CGFloat = i % 4 == 0 ? 5.6 : 4.2
                    let ry: CGFloat = i % 4 == 0 ? 3.8 : 2.8
                    let puddle = Path(ellipseIn: CGRect(x: c.x - rx, y: c.y - ry, width: rx * 2, height: ry * 2))
                    context.fill(puddle, with: .color(Color(red: 2 / 255, green: 132 / 255, blue: 199 / 255).opacity(0.62)))
                    context.stroke(puddle, with: .color(Color(red: 125 / 255, green: 211 / 255, blue: 252 / 255).opacity(0.65)), lineWidth: 0.9)
                    var glint = Path()
                    glint.addArc(center: CGPoint(x: c.x - rx * 0.15, y: c.y - ry * 0.1), radius: ry * 0.6, startAngle: .degrees(205), endAngle: .degrees(320), clockwise: false)
                    context.stroke(glint, with: .color(Color.white.opacity(0.55)), style: StrokeStyle(lineWidth: 0.9, lineCap: .round))
                }
            case .gravel:
                let shades: [Color] = [
                    Color(red: 231 / 255, green: 200 / 255, blue: 148 / 255),
                    Color(red: 184 / 255, green: 137 / 255, blue: 82 / 255),
                    Color(red: 120 / 255, green: 82 / 255, blue: 43 / 255)
                ]
                for (k, frac) in [-0.54, 0.04, 0.52].enumerated() {
                    let c = toScreen(pt0.position + pt0.normal * (frac * pt0.halfWidth))
                    let r: CGFloat = k == 1 ? 2.2 : 1.7
                    var poly = Path()
                    for s in 0..<5 {
                        let ang = Double(s) * (.pi * 2.0 / 5.0) + Double((i + k) % 3) * 0.5
                        let p = CGPoint(x: c.x + CGFloat(cos(ang)) * r, y: c.y + CGFloat(sin(ang)) * r)
                        if s == 0 { poly.move(to: p) } else { poly.addLine(to: p) }
                    }
                    poly.closeSubpath()
                    context.fill(poly, with: .color(shades[(i + k) % shades.count].opacity(0.85)))
                }
            case .ice:
                // Scalloped snow banks + 6-point snowflakes (no ice cracks!)
                for side in [-1.0, 1.0] {
                    var bank = Path()
                    bank.move(to: toScreen(pt0.position + pt0.normal * (side * pt0.halfWidth * 0.88)))
                    bank.addLine(to: toScreen(pt1.position + pt1.normal * (side * pt1.halfWidth * 0.88)))
                    context.stroke(bank, with: .color(Color(red: 240 / 255, green: 249 / 255, blue: 255 / 255).opacity(0.82)), style: StrokeStyle(lineWidth: 3.0, lineCap: .round))
                }
                if i % 2 == 0 {
                    let latFrac = [Double(-0.38), 0.34, 0.0][i % 3]
                    let c = toScreen((pt0.position + pt1.position) * 0.5 + pt0.normal * (pt0.halfWidth * latFrac))
                    let arm: CGFloat = 2.8
                    var flake = Path()
                    for branch in 0..<3 {
                        let ang = Double(branch) * (.pi / 3.0)
                        let dx = CGFloat(cos(ang)) * arm
                        let dy = CGFloat(sin(ang)) * arm
                        flake.move(to: CGPoint(x: c.x - dx, y: c.y - dy))
                        flake.addLine(to: CGPoint(x: c.x + dx, y: c.y + dy))
                    }
                    context.stroke(flake, with: .color(Color.white.opacity(0.75)), style: StrokeStyle(lineWidth: 0.9, lineCap: .round))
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
        context.stroke(deck, with: .color(color.opacity(0.82)), lineWidth: 1.1)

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
                with: .color(color.opacity(0.55 + 0.45 * pulse)),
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

    /// Vertical cyan speed lines along the left & right Watch screen edges during Nitro / Boost Pad (Prototype 05).
    static func drawNitroSpeedLines(
        context: GraphicsContext,
        size: CGSize,
        elapsed: Double,
        color: Color
    ) {
        let phase = (elapsed * 9.0).truncatingRemainder(dividingBy: 1.0)
        let xs: [CGFloat] = [5, 11, size.width - 11, size.width - 5]
        for (idx, x) in xs.enumerated() {
            let yStart = CGFloat(((phase + Double(idx) * 0.27).truncatingRemainder(dividingBy: 1.0))) * size.height
            let len: CGFloat = idx % 2 == 0 ? 28 : 20
            var streak = Path()
            streak.move(to: CGPoint(x: x, y: yStart))
            streak.addLine(to: CGPoint(x: x, y: yStart + len))
            context.stroke(
                streak,
                with: .color(color.opacity(idx % 2 == 0 ? 0.65 : 0.42)),
                style: StrokeStyle(lineWidth: 1.5, lineCap: .round)
            )
        }
    }
}
