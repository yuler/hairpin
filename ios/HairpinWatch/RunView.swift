import HairpinKit
import SwiftUI

/// Holds mutable 60fps simulation state outside SwiftUI's `@Observable` invalidation graph
/// so `TimelineView(.animation)` + `Canvas` runs smoothly with zero per-frame view warnings.
@MainActor
final class RunSimulationController {
    var engine: RunEngine
    var crownFilter = CrownSteeringFilter()
    var rollFilter = RollSteeringFilter()
    var lastFrameDate: Date?
    var lastCrownValue: Double = 0
    var handbrakeActive: Bool = false
    var didReportFinish: Bool = false

    init(track: DailyTouge, mode: ControlMode, neutralRoll: Double) {
        self.engine = RunEngine(track: track, mode: mode)
        if mode == .roll {
            self.rollFilter.lockNeutral(rollRadians: neutralRoll)
        }
    }

    func advance(
        to now: Date,
        crownValue: Double,
        rollRadians: Double,
        onFinish: @escaping @MainActor (RunSummary) -> Void
    ) {
        let dt: Double
        if let prev = lastFrameDate {
            dt = Math2D.clamp(now.timeIntervalSince(prev), min: 1.0 / 120.0, max: 1.0 / 20.0)
        } else {
            dt = 1.0 / 60.0
        }
        lastFrameDate = now

        guard !engine.isFinished else {
            finishIfNeeded(onFinish: onFinish)
            return
        }

        let input: SteeringFrame
        switch engine.mode {
        case .crown:
            let delta = crownValue - lastCrownValue
            lastCrownValue = crownValue
            input = crownFilter.update(crownDelta: delta, dt: dt, handbrake: handbrakeActive)
        case .roll:
            input = rollFilter.update(rollRadians: rollRadians, dt: dt)
        }

        if let cue = engine.step(input: input, dt: dt) {
            WatchHaptics.play(cue)
        }

        if engine.isFinished {
            finishIfNeeded(onFinish: onFinish)
        }
    }

    private func finishIfNeeded(onFinish: @escaping @MainActor (RunSummary) -> Void) {
        guard !didReportFinish else { return }
        didReportFinish = true
        let summary = engine.makeSummary()
        Task { @MainActor in
            onFinish(summary)
        }
    }
}

struct RunView: View {
    @Environment(\.hpTheme) private var palette

    let track: DailyTouge
    let mode: ControlMode
    let neutralRoll: Double
    let rollMonitor: WristRollMonitor
    let onFinish: @MainActor (RunSummary) -> Void

    @State private var controller: RunSimulationController
    @State private var crownValue: Double = 0
    @State private var keepAwake = RunKeepAwakeSession()

    init(
        track: DailyTouge,
        mode: ControlMode,
        neutralRoll: Double,
        rollMonitor: WristRollMonitor,
        onFinish: @escaping @MainActor (RunSummary) -> Void
    ) {
        self.track = track
        self.mode = mode
        self.neutralRoll = neutralRoll
        self.rollMonitor = rollMonitor
        self.onFinish = onFinish
        self._controller = State(
            initialValue: RunSimulationController(track: track, mode: mode, neutralRoll: neutralRoll)
        )
    }

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 60.0, paused: false)) { timeline in
            let _ = controller.advance(
                to: timeline.date,
                crownValue: crownValue,
                rollRadians: rollMonitor.currentRollRadians,
                onFinish: onFinish
            )
            let eng = controller.engine
            let isWallAlert = eng.wallAlertTimer > 0

            VStack(spacing: 0) {
                // Top Minimal Arcade Bar HUD
                HStack {
                    Text(HPFormat.seconds(eng.remainingTime))
                        .foregroundStyle(palette.cyan)
                    Spacer()
                    Text(HPFormat.score(eng.score))
                        .foregroundStyle(palette.primaryText)
                    Spacer()
                    Text("x\(eng.combo)")
                        .foregroundStyle(isWallAlert ? palette.red : palette.gold)
                }
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .monospacedDigit()
                .padding(.horizontal, 18)
                .padding(.top, 6)
                .padding(.bottom, 5)
                .background(palette.barBackground)
                .overlay(alignment: .bottom) {
                    Rectangle().fill(palette.hairline).frame(height: 1)
                }

                // 60fps Canvas stage (OLED Dark or High-Contrast Daylight Light)
                Canvas { context, size in
                    drawStage(context: context, size: size, engine: eng, palette: palette)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(palette.background)
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { _ in
                            if mode == .crown {
                                controller.handbrakeActive = true
                            }
                        }
                        .onEnded { _ in
                            controller.handbrakeActive = false
                        }
                )

                // Bottom Steering / Roll Gauge with 20°-55° golden sweet spot
                steeringBar(steering: eng.lastSteering, isWallAlert: isWallAlert, isSweet: eng.isInSweetSpot)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(palette.background)
        .focusable(mode == .crown)
        .digitalCrownRotation(
            $crownValue,
            from: -10_000,
            through: 10_000,
            sensitivity: .high,
            isContinuous: true,
            isHapticFeedbackEnabled: false
        )
        .onAppear {
            keepAwake.begin()
            if mode == .roll {
                rollMonitor.start()
            }
        }
        .onDisappear {
            keepAwake.end()
            if mode == .roll {
                rollMonitor.stop()
            }
        }
    }

    private func steeringBar(steering: Double, isWallAlert: Bool, isSweet: Bool) -> some View {
        HStack(spacing: 6) {
            Text("L")
            GeometryReader { geo in
                let w = max(20, geo.size.width)
                let thumbX = w * CGFloat((steering + 1.0) * 0.5)
                let sweetWidth = w * 0.24
                let sweetOffset = steering >= 0 ? w * 0.62 : w * 0.14

                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(palette.trackTrackBg)
                        .frame(height: 5)

                    // Golden 20°-55° sweet-spot highlight zone
                    Capsule()
                        .fill(palette.gold.opacity(isSweet ? 0.70 : 0.40))
                        .frame(width: sweetWidth, height: 5)
                        .offset(x: sweetOffset)

                    Circle()
                        .fill(isWallAlert ? palette.red : palette.gold)
                        .shadow(color: isWallAlert ? palette.red : palette.gold, radius: 4)
                        .frame(width: 9, height: 9)
                        .offset(x: min(max(0, thumbX - 4.5), w - 9))
                }
                .frame(maxHeight: .infinity)
            }
            .frame(height: 12)
            Text("R")
        }
        .font(.system(size: 9, weight: .bold, design: .monospaced))
        .foregroundStyle(palette.sub)
        .padding(.horizontal, 20)
        .padding(.top, 3)
        .padding(.bottom, 6)
        .background(palette.barBackground)
        .overlay(alignment: .top) {
            Rectangle().fill(palette.hairline).frame(height: 1)
        }
    }

    // MARK: - 60fps Canvas Renderer

    private func drawStage(context: GraphicsContext, size: CGSize, engine: RunEngine, palette: HPThemePalette) {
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

        // 6. Minimal top-down sports car with contrast cabin & neon red tail lights.
        drawCar(context: context, position: toScreen(engine.car.position), heading: engine.car.carHeading, palette: palette)
    }

    private func drawCornerChevrons(context: GraphicsContext, size: CGSize, turnDirection: Double, palette: HPThemePalette) {
        let isLeft = turnDirection < 0
        let baseX: CGFloat = isLeft ? size.width * 0.34 : size.width * 0.66
        let baseY: CGFloat = 24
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

    private func drawCar(context: GraphicsContext, position: CGPoint, heading: Double, palette: HPThemePalette) {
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

        let leftTail = CGRect(x: -6.5, y: 12, width: 4.2, height: 2.4)
        let rightTail = CGRect(x: 2.3, y: 12, width: 4.2, height: 2.4)
        carCtx.fill(Path(roundedRect: leftTail, cornerRadius: 1), with: .color(palette.tailLight))
        carCtx.fill(Path(roundedRect: rightTail, cornerRadius: 1), with: .color(palette.tailLight))
    }
}
