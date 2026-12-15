#if canImport(SwiftUI)
import SwiftUI

/// Unified Wrist Roll vector icon shared 1:1 between Apple Watch and iPhone Companion:
/// a slightly tilted Apple Watch face silhouette flanked by curved left/right tilt arrows.
/// Geometry mirrors `wristRollIconSvg()` in `prototypes/01-mvp/screens/helpers.js` (24×24 viewBox).
public struct WristRollIcon: View {
    public var lineWidth: CGFloat

    public init(lineWidth: CGFloat = 1.75) {
        self.lineWidth = lineWidth
    }

    public var body: some View {
        GeometryReader { geo in
            let side = min(geo.size.width, geo.size.height)
            let scale = max(0.1, side / 24.0)

            ZStack {
                WristRollStrapShape()
                    .stroke(
                        style: StrokeStyle(
                            lineWidth: lineWidth * 0.95 * scale,
                            lineCap: .round,
                            lineJoin: .round
                        )
                    )
                    .opacity(0.7)

                WristRollMainShape()
                    .stroke(
                        style: StrokeStyle(
                            lineWidth: lineWidth * scale,
                            lineCap: .round,
                            lineJoin: .round
                        )
                    )
            }
            .frame(width: side, height: side)
            .position(x: geo.size.width * 0.5, y: geo.size.height * 0.5)
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
    }
}

private struct WristRollStrapShape: Shape {
    func path(in rect: CGRect) -> Path {
        let sx = rect.width / 24.0
        let sy = rect.height / 24.0
        let transform = wristTiltTransform(in: rect)

        var path = Path()
        path.move(to: CGPoint(x: 10.2 * sx, y: 5.4 * sy))
        path.addLine(to: CGPoint(x: 13.8 * sx, y: 5.4 * sy))
        path.move(to: CGPoint(x: 10.2 * sx, y: 18.6 * sy))
        path.addLine(to: CGPoint(x: 13.8 * sx, y: 18.6 * sy))
        return path.applying(transform)
    }
}

private struct WristRollMainShape: Shape {
    func path(in rect: CGRect) -> Path {
        let sx = rect.width / 24.0
        let sy = rect.height / 24.0

        func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: rect.minX + x * sx, y: rect.minY + y * sy)
        }

        // Slightly tilted Apple Watch face
        let faceRect = CGRect(
            x: rect.minX + 8.2 * sx,
            y: rect.minY + 7.4 * sy,
            width: 7.6 * sx,
            height: 9.2 * sy
        )
        var watchPath = Path(roundedRect: faceRect, cornerRadius: 2.1 * min(sx, sy))
        watchPath = watchPath.applying(wristTiltTransform(in: rect))

        // Left & right curved tilt arcs + arrowheads indicating wrist roll
        var arrows = Path()

        // Left arc from (5.4, 8.6) to (5.4, 15.4) curving outward to the left
        arrows.move(to: pt(5.4, 8.6))
        arrows.addQuadCurve(to: pt(5.4, 15.4), control: pt(3.5, 12.0))
        // Left top arrowhead
        arrows.move(to: pt(3.6, 10.1))
        arrows.addLine(to: pt(5.4, 8.3))
        arrows.addLine(to: pt(6.9, 10.3))

        // Right arc from (18.6, 15.4) to (18.6, 8.6) curving outward to the right
        arrows.move(to: pt(18.6, 15.4))
        arrows.addQuadCurve(to: pt(18.6, 8.6), control: pt(20.5, 12.0))
        // Right bottom arrowhead
        arrows.move(to: pt(20.4, 13.9))
        arrows.addLine(to: pt(18.6, 15.7))
        arrows.addLine(to: pt(17.1, 13.7))

        watchPath.addPath(arrows)
        return watchPath
    }
}

private func wristTiltTransform(in rect: CGRect) -> CGAffineTransform {
    let cx = rect.midX
    let cy = rect.midY
    let radians = -14.0 * CGFloat.pi / 180.0
    return CGAffineTransform(translationX: cx, y: cy)
        .rotated(by: radians)
        .translatedBy(x: -cx, y: -cy)
}
#endif
