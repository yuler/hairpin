import HairpinKit
import SwiftUI

/// Shared 60fps Canvas drawing helpers for track backdrop, Prototype 05 figurative surface zones
/// (organic puddles WATER / faceted polygonal stones GRAVEL / snow banks & snowflakes ICE),
/// animated boost pads, and hazard road obstacles.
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

    /// Renders dynamic multi-lane dashed dividers (2–5 lanes) with smooth fade-out in transition zones
    /// and inward merge chevrons along narrowing throats.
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

        let centerBaseColor: Color = chapterTheme.map {
            Color(red: $0.accent.r, green: $0.accent.g, blue: $0.accent.b, opacity: 0.28)
        } ?? Color.white.opacity(0.20)
        let sideBaseColor: Color = chapterTheme.map {
            Color(red: $0.accent.r, green: $0.accent.g, blue: $0.accent.b, opacity: 0.18)
        } ?? Color.white.opacity(0.13)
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

            // Narrowing throat merge chevrons along both outer shoulders.
            let widthDrop = pt0.halfWidth - pt1.halfWidth
            if widthDrop > 0.25 && i % 2 == 0 {
                let inset = max(6.0, pt0.halfWidth - 6.5)
                let fwd = pt0.tangent
                let norm = pt0.normal
                for side in [-1.0, 1.0] {
                    let base = pt0.position + norm * (side * inset)
                    let tip = base + fwd * 8.0 - norm * (side * 4.5)
                    let outerTail = base - fwd * 4.0 + norm * (side * 1.5)
                    let innerTail = base - fwd * 4.0 - norm * (side * 5.0)
                    mergeCues.move(to: toScreen(outerTail))
                    mergeCues.addLine(to: toScreen(tip))
                    mergeCues.addLine(to: toScreen(innerTail))
                }
            }

            // World-locked dashed cadence (~12u dash, ~14u gap) prevents swimming dash phase.
            guard pt0.distance.truncatingRemainder(dividingBy: 26.0) < 12.0 else { continue }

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
            context.stroke(sideFull, with: .color(sideBaseColor), style: StrokeStyle(lineWidth: 1.15 * scale, lineCap: .round))
        }
        if !centerFull.isEmpty {
            context.stroke(centerFull, with: .color(centerBaseColor), style: StrokeStyle(lineWidth: 1.5 * scale, lineCap: .round))
        }
        if !sideFade.isEmpty {
            context.stroke(sideFade, with: .color(sideBaseColor.opacity(0.45)), style: StrokeStyle(lineWidth: 1.05 * scale, lineCap: .round))
        }
        if !centerFade.isEmpty {
            context.stroke(centerFade, with: .color(centerBaseColor.opacity(0.45)), style: StrokeStyle(lineWidth: 1.3 * scale, lineCap: .round))
        }
        if !mergeCues.isEmpty {
            context.stroke(
                mergeCues,
                with: .color(mergeCueColor.opacity(0.55)),
                style: StrokeStyle(lineWidth: 1.5 * scale, lineCap: .round, lineJoin: .round)
            )
        }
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
                baseTint = Color(red: 19 / 255, green: 102 / 255, blue: 168 / 255).opacity(0.48)
                edgeAccent = Color(red: 125 / 255, green: 211 / 255, blue: 252 / 255)
            case .gravel:
                baseTint = Color(red: 166 / 255, green: 118 / 255, blue: 62 / 255).opacity(0.54)
                edgeAccent = Color(red: 245 / 255, green: 194 / 255, blue: 112 / 255)
            case .ice:
                baseTint = Color(red: 125 / 255, green: 211 / 255, blue: 252 / 255).opacity(0.46)
                edgeAccent = Color.white
            }

            context.fill(quad, with: .color(baseTint))

            // Prototype 05 figurative deterministic surface details
            switch pt0.surface {
            case .asphalt:
                break
            case .wet:
                drawWetSegmentDetails(context: context, i: i, pt0: pt0, pt1: pt1, scale: scale, toScreen: toScreen)
            case .gravel:
                drawGravelSegmentDetails(context: context, i: i, pt0: pt0, pt1: pt1, scale: scale, toScreen: toScreen)
            case .ice:
                drawIceSegmentDetails(context: context, i: i, pt0: pt0, pt1: pt1, scale: scale, toScreen: toScreen)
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

    // MARK: - Prototype 05 Figurative Surface Textures

    private static func drawWetSegmentDetails(
        context: GraphicsContext,
        i: Int,
        pt0: TrackPoint,
        pt1: TrackPoint,
        scale: CGFloat,
        toScreen: (Vec2) -> CGPoint
    ) {
        // Dual subtle wet-tire tracks along the lanes
        for lane in [-0.34, 0.34] {
            var trackLine = Path()
            trackLine.move(to: toScreen(pt0.position + pt0.normal * (pt0.halfWidth * lane)))
            trackLine.addLine(to: toScreen(pt1.position + pt1.normal * (pt1.halfWidth * lane)))
            context.stroke(
                trackLine,
                with: .color(Color(red: 186 / 255, green: 230 / 255, blue: 253 / 255).opacity(0.20)),
                style: StrokeStyle(lineWidth: 2.2 * scale, lineCap: .round)
            )
        }

        // Organic irregular puddles with rim, curved white meniscus highlight & inner ripple
        if i % 2 == 0 {
            let latFrac = [Double(-0.46), 0.38, -0.14, 0.52, -0.32][i % 5]
            let rx = (i % 4 == 0 ? 7.4 : 5.2) * Double(scale)
            let ry = (i % 4 == 0 ? 4.8 : 3.5) * Double(scale)
            let center = toScreen((pt0.position + pt1.position) * 0.5 + pt0.normal * (pt0.halfWidth * latFrac))

            var puddle = Path()
            let lobes = 8
            for step in 0...lobes {
                let angle = (Double(step) / Double(lobes)) * .pi * 2.0
                let wobble = 1.0 + 0.18 * sin(angle * 3.0 + Double(i))
                let px = center.x + CGFloat(cos(angle) * rx * wobble)
                let py = center.y + CGFloat(sin(angle) * ry * wobble)
                if step == 0 { puddle.move(to: CGPoint(x: px, y: py)) }
                else { puddle.addLine(to: CGPoint(x: px, y: py)) }
            }
            puddle.closeSubpath()

            context.fill(puddle, with: .color(Color(red: 2 / 255, green: 132 / 255, blue: 199 / 255).opacity(0.62)))
            context.stroke(puddle, with: .color(Color(red: 125 / 255, green: 211 / 255, blue: 252 / 255).opacity(0.68)), lineWidth: 1.0 * scale)

            // Meniscus highlight arc
            var highlight = Path()
            highlight.addArc(
                center: CGPoint(x: center.x - CGFloat(rx * 0.15), y: center.y - CGFloat(ry * 0.12)),
                radius: CGFloat(min(rx, ry) * 0.58),
                startAngle: .degrees(205),
                endAngle: .degrees(320),
                clockwise: false
            )
            context.stroke(highlight, with: .color(Color.white.opacity(0.58)), style: StrokeStyle(lineWidth: 1.1 * scale, lineCap: .round))
        }
    }

    private static func drawGravelSegmentDetails(
        context: GraphicsContext,
        i: Int,
        pt0: TrackPoint,
        pt1: TrackPoint,
        scale: CGFloat,
        toScreen: (Vec2) -> CGPoint
    ) {
        // Dual lighter wheel ruts
        for lane in [-0.32, 0.32] {
            var rut = Path()
            rut.move(to: toScreen(pt0.position + pt0.normal * (pt0.halfWidth * lane)))
            rut.addLine(to: toScreen(pt1.position + pt1.normal * (pt1.halfWidth * lane)))
            context.stroke(
                rut,
                with: .color(Color(red: 235 / 255, green: 198 / 255, blue: 140 / 255).opacity(0.24)),
                style: StrokeStyle(lineWidth: 3.0 * scale, lineCap: .round)
            )
        }

        // Irregular 3D-faceted polygonal stones in 3 earthy shades
        let shades: [Color] = [
            Color(red: 231 / 255, green: 200 / 255, blue: 148 / 255),
            Color(red: 184 / 255, green: 137 / 255, blue: 82 / 255),
            Color(red: 120 / 255, green: 82 / 255, blue: 43 / 255)
        ]
        let offsets: [Double] = [-0.66, -0.22, 0.18, 0.62]
        for (k, frac) in offsets.enumerated() {
            let jitter = Double(((i * 7 + k * 13) % 9) - 4) * 0.04
            let lat = (frac + jitter) * pt0.halfWidth
            let along = Double(((i + k * 3) % 5) - 2) * 1.4
            let c = toScreen(pt0.position + pt0.normal * lat + pt0.tangent * along)
            let r = CGFloat((k % 2 == 0 ? 2.8 : 2.1)) * scale

            var poly = Path()
            let sides = 5
            for s in 0..<sides {
                let ang = Double(s) * (.pi * 2.0 / Double(sides)) + Double((i + k) % 4) * 0.4
                let rad = r * CGFloat(0.75 + Double((s * 3 + k) % 4) * 0.12)
                let p = CGPoint(x: c.x + CGFloat(cos(ang)) * rad, y: c.y + CGFloat(sin(ang)) * rad)
                if s == 0 { poly.move(to: p) } else { poly.addLine(to: p) }
            }
            poly.closeSubpath()

            context.fill(poly, with: .color(shades[(i + k) % shades.count].opacity(0.85)))
            context.stroke(poly, with: .color(Color(red: 42 / 255, green: 26 / 255, blue: 10 / 255).opacity(0.65)), lineWidth: 0.75 * scale)
        }
    }

    private static func drawIceSegmentDetails(
        context: GraphicsContext,
        i: Int,
        pt0: TrackPoint,
        pt1: TrackPoint,
        scale: CGFloat,
        toScreen: (Vec2) -> CGPoint
    ) {
        // Scalloped snow banks hugging both guardrails (Prototype 05: no ice cracks!)
        for side in [-1.0, 1.0] {
            let b0 = toScreen(pt0.position + pt0.normal * (side * pt0.halfWidth * 0.90))
            let b1 = toScreen(pt1.position + pt1.normal * (side * pt1.halfWidth * 0.90))
            var bank = Path()
            bank.move(to: b0)
            bank.addLine(to: b1)
            context.stroke(
                bank,
                with: .color(Color(red: 240 / 255, green: 249 / 255, blue: 255 / 255).opacity(0.82)),
                style: StrokeStyle(lineWidth: (i % 2 == 0 ? 4.2 : 3.2) * scale, lineCap: .round)
            )
        }

        // 6-point branched snowflakes
        if i % 2 == 0 {
            let latFrac = [Double(-0.42), 0.35, -0.10, 0.48][i % 4]
            let center = toScreen((pt0.position + pt1.position) * 0.5 + pt0.normal * (pt0.halfWidth * latFrac))
            let arm = (i % 4 == 0 ? 4.2 : 3.0) * scale
            var flake = Path()
            for branch in 0..<3 {
                let ang = Double(branch) * (.pi / 3.0) + Double(i % 3) * 0.2
                let dx = CGFloat(cos(ang)) * arm
                let dy = CGFloat(sin(ang)) * arm
                flake.move(to: CGPoint(x: center.x - dx, y: center.y - dy))
                flake.addLine(to: CGPoint(x: center.x + dx, y: center.y + dy))
            }
            context.stroke(flake, with: .color(Color.white.opacity(0.76)), style: StrokeStyle(lineWidth: 1.0 * scale, lineCap: .round))
        }

        // Fine white snow specks
        let speckOffsets: [Double] = [-0.55, 0.05, 0.50]
        for (k, frac) in speckOffsets.enumerated() {
            let speck = toScreen(pt0.position + pt0.normal * (pt0.halfWidth * frac))
            let sr = 1.0 * scale
            context.fill(
                Path(ellipseIn: CGRect(x: speck.x - sr, y: speck.y - sr, width: sr * 2, height: sr * 2)),
                with: .color(Color.white.opacity(k == 1 ? 0.65 : 0.45))
            )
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

        let fl = toScreen(pad.centerPoint - norm * halfW + pad.tangent * halfL)
        let fr = toScreen(pad.centerPoint + norm * halfW + pad.tangent * halfL)
        let br = toScreen(pad.centerPoint + norm * halfW - pad.tangent * halfL)
        let bl = toScreen(pad.centerPoint - norm * halfW - pad.tangent * halfL)
        var deck = Path()
        deck.move(to: fl); deck.addLine(to: fr); deck.addLine(to: br); deck.addLine(to: bl)
        deck.closeSubpath()
        context.fill(deck, with: .color(color.opacity(0.24)))
        context.stroke(deck, with: .color(color.opacity(0.82)), lineWidth: 1.3 * scale)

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
                with: .color(color.opacity(0.55 + 0.45 * pulse)),
                style: StrokeStyle(lineWidth: 2.8 * scale, lineCap: .round, lineJoin: .round)
            )
            context.stroke(
                chev,
                with: .color(Color.white.opacity(0.55 * pulse)),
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

        let haloR = r * 1.45
        context.fill(
            Path(ellipseIn: CGRect(x: p.x - haloR, y: p.y - haloR, width: haloR * 2, height: haloR * 2)),
            with: .color(red.opacity(0.24))
        )

        let bodyRect = CGRect(x: p.x - r, y: p.y - r, width: r * 2, height: r * 2)
        let bodyPath = Path(ellipseIn: bodyRect)
        context.fill(bodyPath, with: .color(red))
        context.stroke(bodyPath, with: .color(gold), lineWidth: 2.0 * scale)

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
