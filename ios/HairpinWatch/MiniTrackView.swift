import HairpinKit
import SwiftUI

/// Renders the Daily Touge miniature silhouette with optional golden best/apex trace,
/// green start dot, and red finish dot.
struct MiniTrackView: View {
    @Environment(\.hpTheme) private var palette

    let track: DailyTouge
    let trace: [TraceSample]?
    let goldHighlight: Bool
    let borderless: Bool
    var compact: Bool = false

    var body: some View {
        Canvas { context, size in
            let pts = track.normalizedMiniPoints(count: compact ? 44 : 64)
            guard pts.count >= 2 else { return }

            let padX: CGFloat = compact ? 6 : 14
            let padY: CGFloat = compact ? 5 : 12
            let drawW = max(10, size.width - padX * 2)
            let drawH = max(10, size.height - padY * 2)

            func mapPoint(_ p: Vec2) -> CGPoint {
                CGPoint(
                    x: padX + CGFloat(p.x) * drawW,
                    y: padY + CGFloat(p.y) * drawH
                )
            }

            var basePath = Path()
            basePath.move(to: mapPoint(pts[0]))
            for p in pts.dropFirst() {
                basePath.addLine(to: mapPoint(p))
            }

            // Wide translucent road silhouette.
            context.stroke(
                basePath,
                with: .color(palette.miniRoadBase),
                style: StrokeStyle(lineWidth: compact ? 5.5 : 10, lineCap: .round, lineJoin: .round)
            )

            if let trace, trace.count >= 2 {
                // Draw actual recorded run trace, highlighting apex sections in gold.
                for idx in 1..<trace.count {
                    let a = trace[idx - 1]
                    let b = trace[idx]
                    var seg = Path()
                    seg.move(to: mapPoint(Vec2(x: a.x, y: a.y)))
                    seg.addLine(to: mapPoint(Vec2(x: b.x, y: b.y)))
                    let color = (a.isApex || b.isApex) ? palette.gold : palette.miniTraceDefault
                    context.stroke(
                        seg,
                        with: .color(color),
                        style: StrokeStyle(
                            lineWidth: compact ? ((a.isApex || b.isApex) ? 1.8 : 1.3) : ((a.isApex || b.isApex) ? 2.6 : 1.8),
                            lineCap: .round
                        )
                    )
                }
            } else {
                // Default golden or contrast centerline trace.
                context.stroke(
                    basePath,
                    with: .color(goldHighlight ? palette.gold : palette.miniTraceDefault),
                    style: StrokeStyle(
                        lineWidth: compact ? (goldHighlight ? 1.8 : 1.4) : (goldHighlight ? 2.5 : 2.0),
                        lineCap: .round,
                        lineJoin: .round,
                        dash: goldHighlight ? [120, 10] : []
                    )
                )
            }

            // Start (green) & finish (red) markers.
            let startPt = mapPoint(pts[0])
            let endPt = mapPoint(pts[pts.count - 1])
            let r: CGFloat = compact ? 2.0 : 3.5
            context.fill(
                Path(ellipseIn: CGRect(x: startPt.x - r, y: startPt.y - r, width: r * 2, height: r * 2)),
                with: .color(palette.green)
            )
            context.fill(
                Path(ellipseIn: CGRect(x: endPt.x - r, y: endPt.y - r, width: r * 2, height: r * 2)),
                with: .color(palette.red)
            )
        }
        .background {
            if !borderless {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(
                        RadialGradient(
                            colors: [palette.miniCardTop, palette.miniCardBottom],
                            center: .center,
                            startRadius: 4,
                            endRadius: 90
                        )
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .stroke(palette.cardStroke, lineWidth: 1)
                    )
            }
        }
    }
}
