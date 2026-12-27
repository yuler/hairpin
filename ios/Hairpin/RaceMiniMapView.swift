import HairpinKit
import SwiftUI

/// Vertical bottom-to-top live mini-map dark-glass card for iPhone landscape solo & 1v1 PK races.
/// Placed in the upper-right peripheral zone above touch steering hot zones (`allowsHitTesting(false)`).
struct RaceMiniMapView: View {
    let data: LiveMiniMapData
    let playerWorldPosition: Vec2
    let progress: Double
    let isCountdown: Bool
    var ghostWorldPosition: Vec2? = nil
    var opponentWorldPosition: Vec2? = nil

    var body: some View {
        VStack(spacing: 2) {
            Canvas { context, size in
                let samples = data.samples
                guard samples.count >= 2 else { return }

                let padX: CGFloat = 9
                let padY: CGFloat = 9
                let drawW = max(8, size.width - padX * 2)
                let drawH = max(8, size.height - padY * 2)

                func toCanvas(_ p: Vec2) -> CGPoint {
                    CGPoint(
                        x: padX + CGFloat(p.x) * drawW,
                        y: padY + CGFloat(p.y) * drawH
                    )
                }

                // 1. Soft full-track outer silhouette for visual continuity.
                var fullPath = Path()
                fullPath.move(to: toCanvas(samples[0].point))
                for s in samples.dropFirst() {
                    fullPath.addLine(to: toCanvas(s.point))
                }
                context.stroke(
                    fullPath,
                    with: .color(Color.white.opacity(0.11)),
                    style: StrokeStyle(lineWidth: 7.5, lineCap: .round, lineJoin: .round)
                )

                // 2. Per-segment driven (dimmed) vs upcoming (surface-colored) strokes.
                let clampedProgress = isCountdown ? -0.01 : Math2D.clamp(progress, min: 0, max: 1)
                for idx in 1..<samples.count {
                    let a = samples[idx - 1]
                    let b = samples[idx]
                    var seg = Path()
                    seg.move(to: toCanvas(a.point))
                    seg.addLine(to: toCanvas(b.point))

                    let isDriven = b.progress <= clampedProgress
                    let segColor: Color = isDriven
                        ? Color.white.opacity(0.22)
                        : surfaceColor(for: b.surface)

                    context.stroke(
                        seg,
                        with: .color(segColor),
                        style: StrokeStyle(lineWidth: 4.0, lineCap: .round, lineJoin: .round)
                    )

                    // 3. Sharp hairpin highlight glow + core stroke on upcoming bends.
                    if !isDriven && (a.isSharpHairpin || b.isSharpHairpin) {
                        context.stroke(
                            seg,
                            with: .color(Color(red: 251 / 255, green: 146 / 255, blue: 60 / 255).opacity(0.32)),
                            style: StrokeStyle(lineWidth: 7.0, lineCap: .round)
                        )
                        context.stroke(
                            seg,
                            with: .color(Color(red: 249 / 255, green: 115 / 255, blue: 22 / 255)),
                            style: StrokeStyle(lineWidth: 2.4, lineCap: .round)
                        )
                    }
                }

                // 4. Boost pad markers (cyan dots with pale rim).
                let cyan = Color(red: 56 / 255, green: 189 / 255, blue: 248 / 255)
                let iceRim = Color(red: 224 / 255, green: 242 / 255, blue: 254 / 255)
                for pad in data.boostPadPoints {
                    let pt = toCanvas(pad)
                    let rect = CGRect(x: pt.x - 2.2, y: pt.y - 2.2, width: 4.4, height: 4.4)
                    context.fill(Path(ellipseIn: rect), with: .color(cyan))
                    context.stroke(Path(ellipseIn: rect), with: .color(iceRim), lineWidth: 0.7)
                }

                // 5. Start (green) & finish (red) endpoint markers.
                let startPt = toCanvas(samples[0].point)
                let endPt = toCanvas(samples[samples.count - 1].point)
                context.fill(
                    Path(ellipseIn: CGRect(x: startPt.x - 2.7, y: startPt.y - 2.7, width: 5.4, height: 5.4)),
                    with: .color(Color(red: 48 / 255, green: 209 / 255, blue: 88 / 255))
                )
                let endRect = CGRect(x: endPt.x - 2.9, y: endPt.y - 2.9, width: 5.8, height: 5.8)
                context.fill(Path(ellipseIn: endRect), with: .color(Color(red: 1.0, green: 69 / 255, blue: 58 / 255)))
                context.stroke(Path(ellipseIn: endRect), with: .color(.white.opacity(0.9)), lineWidth: 0.8)

                // 6. Campaign Ghost dot (translucent cyan).
                if let ghostWorldPosition, !isCountdown {
                    let gp = toCanvas(data.mapWorldPoint(ghostWorldPosition))
                    let rect = CGRect(x: gp.x - 3.3, y: gp.y - 3.3, width: 6.6, height: 6.6)
                    context.fill(Path(ellipseIn: rect), with: .color(cyan.opacity(0.45)))
                    context.stroke(Path(ellipseIn: rect), with: .color(iceRim.opacity(0.9)), lineWidth: 1.0)
                }

                // 7. 1v1 PK Opponent dot (vivid cyan with halo).
                if let opponentWorldPosition {
                    let op = toCanvas(data.mapWorldPoint(opponentWorldPosition))
                    context.fill(
                        Path(ellipseIn: CGRect(x: op.x - 5.8, y: op.y - 5.8, width: 11.6, height: 11.6)),
                        with: .color(cyan.opacity(0.28))
                    )
                    let rect = CGRect(x: op.x - 3.5, y: op.y - 3.5, width: 7.0, height: 7.0)
                    context.fill(Path(ellipseIn: rect), with: .color(cyan))
                    context.stroke(Path(ellipseIn: rect), with: .color(.white), lineWidth: 1.1)
                }

                // 8. Local player dot (glowing gold with crisp white rim).
                let pp = toCanvas(data.mapWorldPoint(playerWorldPosition))
                let gold = Color(red: 251 / 255, green: 191 / 255, blue: 36 / 255)
                context.fill(
                    Path(ellipseIn: CGRect(x: pp.x - 6.6, y: pp.y - 6.6, width: 13.2, height: 13.2)),
                    with: .color(gold.opacity(0.34))
                )
                let pRect = CGRect(x: pp.x - 3.8, y: pp.y - 3.8, width: 7.6, height: 7.6)
                context.fill(Path(ellipseIn: pRect), with: .color(gold))
                context.stroke(Path(ellipseIn: pRect), with: .color(.white), lineWidth: 1.2)
            }
            .frame(width: 52, height: 142)

            Text(isCountdown ? "READY" : "\(Int((Math2D.clamp(progress, min: 0, max: 1) * 100.0).rounded()))%")
                .font(.system(size: 8.5, weight: .black, design: .monospaced))
                .monospacedDigit()
                .foregroundStyle(Color(red: 251 / 255, green: 191 / 255, blue: 36 / 255).opacity(0.94))
        }
        .padding(.horizontal, 5)
        .padding(.top, 6)
        .padding(.bottom, 5)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color(red: 10 / 255, green: 12 / 255, blue: 18 / 255).opacity(0.72))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(Color.white.opacity(0.16), lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(0.42), radius: 12, y: 6)
        .allowsHitTesting(false)
    }

    private func surfaceColor(for surface: SurfaceType) -> Color {
        switch surface {
        case .asphalt:
            Color.white.opacity(0.74)
        case .wet:
            Color(red: 87 / 255, green: 199 / 255, blue: 1.0).opacity(0.90)
        case .gravel:
            Color(red: 245 / 255, green: 194 / 255, blue: 112 / 255).opacity(0.90)
        case .ice:
            Color(red: 184 / 255, green: 242 / 255, blue: 1.0).opacity(0.92)
        }
    }
}
