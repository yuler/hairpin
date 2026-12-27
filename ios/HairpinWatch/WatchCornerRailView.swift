import HairpinKit
import SwiftUI

/// Ultra-thin right-bezel corner progress rail for Apple Watch `RunView`.
/// Occupies only ~14pt along the far-right edge so it never obstructs the main road,
/// showing track progress, left/right directional orange hairpin ticks, and player/ghost dots.
struct WatchCornerRailView: View {
    let ticks: [LiveMiniMapHairpinTick]
    let progress: Double
    var ghostProgress: Double? = nil

    var body: some View {
        Canvas { context, size in
            let cx = size.width * 0.5
            let topY: CGFloat = 6
            let bottomY = max(topY + 12, size.height - 6)
            let span = bottomY - topY

            func y(for p: Double) -> CGFloat {
                let clamped = Math2D.clamp(p, min: 0, max: 1)
                return bottomY - CGFloat(clamped) * span
            }

            let playerY = y(for: progress)

            // 1. Soft dark halo behind the hairline so it reads cleanly over road/backdrop without any box.
            var fullLine = Path()
            fullLine.move(to: CGPoint(x: cx, y: bottomY))
            fullLine.addLine(to: CGPoint(x: cx, y: topY))
            context.stroke(
                fullLine,
                with: .color(Color(red: 5 / 255, green: 5 / 255, blue: 7 / 255).opacity(0.68)),
                style: StrokeStyle(lineWidth: 5.0, lineCap: .round)
            )

            // 2. Driven lower segment (dimmed) + upcoming upper segment (soft bright).
            var driven = Path()
            driven.move(to: CGPoint(x: cx, y: bottomY))
            driven.addLine(to: CGPoint(x: cx, y: playerY))
            context.stroke(
                driven,
                with: .color(Color.white.opacity(0.22)),
                style: StrokeStyle(lineWidth: 2.0, lineCap: .round)
            )

            var upcoming = Path()
            upcoming.move(to: CGPoint(x: cx, y: playerY))
            upcoming.addLine(to: CGPoint(x: cx, y: topY))
            context.stroke(
                upcoming,
                with: .color(Color.white.opacity(0.68)),
                style: StrokeStyle(lineWidth: 2.0, lineCap: .round)
            )

            // 3. Directional left/right orange ticks for sharp hairpins (dimmed once passed).
            let orange = Color(red: 249 / 255, green: 115 / 255, blue: 22 / 255)
            let orangeGlow = Color(red: 251 / 255, green: 146 / 255, blue: 60 / 255)
            for tick in ticks {
                let ty = y(for: tick.progress)
                let passed = tick.progress < progress
                let endX = tick.turnDirection < 0 ? max(1.5, cx - 4.8) : min(size.width - 1.5, cx + 4.8)

                var nub = Path()
                nub.move(to: CGPoint(x: cx, y: ty))
                nub.addLine(to: CGPoint(x: endX, y: ty))

                if !passed {
                    context.stroke(
                        nub,
                        with: .color(orangeGlow.opacity(0.28)),
                        style: StrokeStyle(lineWidth: 4.2, lineCap: .round)
                    )
                }
                context.stroke(
                    nub,
                    with: .color(passed ? Color.white.opacity(0.22) : orange),
                    style: StrokeStyle(lineWidth: 2.0, lineCap: .round)
                )
            }

            // 4. Start (green) & finish (red) micro dots.
            context.fill(
                Path(ellipseIn: CGRect(x: cx - 2.0, y: bottomY - 2.0, width: 4.0, height: 4.0)),
                with: .color(Color(red: 48 / 255, green: 209 / 255, blue: 88 / 255))
            )
            context.fill(
                Path(ellipseIn: CGRect(x: cx - 2.1, y: topY - 2.1, width: 4.2, height: 4.2)),
                with: .color(Color(red: 1.0, green: 69 / 255, blue: 58 / 255))
            )

            // 5. Campaign Ghost dot (translucent cyan).
            if let ghostProgress {
                let gy = y(for: ghostProgress)
                let gRect = CGRect(x: cx - 2.4, y: gy - 2.4, width: 4.8, height: 4.8)
                context.fill(
                    Path(ellipseIn: gRect),
                    with: .color(Color(red: 56 / 255, green: 189 / 255, blue: 248 / 255).opacity(0.50))
                )
                context.stroke(
                    Path(ellipseIn: gRect),
                    with: .color(Color(red: 186 / 255, green: 230 / 255, blue: 253 / 255)),
                    lineWidth: 0.8
                )
            }

            // 6. Player glowing gold dot.
            let gold = Color(red: 251 / 255, green: 191 / 255, blue: 36 / 255)
            context.fill(
                Path(ellipseIn: CGRect(x: cx - 4.8, y: playerY - 4.8, width: 9.6, height: 9.6)),
                with: .color(gold.opacity(0.32))
            )
            let pRect = CGRect(x: cx - 2.7, y: playerY - 2.7, width: 5.4, height: 5.4)
            context.fill(Path(ellipseIn: pRect), with: .color(gold))
            context.stroke(Path(ellipseIn: pRect), with: .color(.white), lineWidth: 0.9)
        }
        .frame(width: 14)
        .opacity(0.88)
        .allowsHitTesting(false)
    }
}
