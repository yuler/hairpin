import HairpinKit
import SwiftUI

/// Custom brake pedal glyph matching Prototype 05 `BRAKE` FAB (`helpers.js:89`).
struct BrakePedalIcon: Shape {
    func path(in rect: CGRect) -> Path {
        let sx = rect.width / 24.0
        let sy = rect.height / 24.0
        var path = Path()
        path.addRoundedRect(
            in: CGRect(x: 10.5 * sx, y: 3 * sy, width: 3 * sx, height: 6.5 * sy),
            cornerSize: CGSize(width: 1.5 * sx, height: 1.5 * sy)
        )
        path.addRoundedRect(
            in: CGRect(x: 4.5 * sx, y: 9 * sy, width: 15 * sx, height: 11.5 * sy),
            cornerSize: CGSize(width: 3 * sx, height: 3 * sy)
        )
        return path
    }
}

/// Prototype 05 Bottom Telemetry Dock (`l-bottom-dock`):
/// - Phone Touch / Tilt: `[58×58 BRAKE FAB]` + `[Compact Telemetry / Tilt Arc Card]` + `[58×58 ⚡ NITRO FAB]`
/// - Watch Remote: center telemetry card only
struct RaceBottomTelemetryHUD: View {
    let engine: RunEngine
    let inputSource: InputSource
    let steering: Double
    let tiltDegrees: Double?
    let maxTiltDegrees: Double
    let isHandbrakeActive: Bool
    let palette: CompanionPalette
    let onBrakeChanged: ((Bool) -> Void)?
    let onTriggerNitro: (() -> Void)?

    @State private var isBrakeFabPressed: Bool = false

    private var showPhoneFABs: Bool {
        inputSource.isPhoneNative
    }

    var body: some View {
        HStack(alignment: .center, spacing: 10) {
            if showPhoneFABs {
                brakeFAB
            }

            if inputSource == .phoneTilt {
                tiltArcCard
            } else {
                linearSteeringCard
            }

            if showPhoneFABs {
                nitroFAB
            }
        }
    }

    // MARK: - 58×58pt Floating BRAKE Pedal Button (Prototype 05)

    private var brakeFAB: some View {
        let pressed = isBrakeFabPressed || isHandbrakeActive
        let red = Color(red: 248 / 255, green: 113 / 255, blue: 113 / 255)

        return ZStack {
            Circle()
                .fill(
                    pressed
                        ? AnyShapeStyle(RadialGradient(colors: [red.opacity(0.45), Color.black.opacity(0.78)], center: .center, startRadius: 4, endRadius: 30))
                        : AnyShapeStyle(Color(red: 12 / 255, green: 14 / 255, blue: 20 / 255).opacity(0.76))
                )
            Circle()
                .stroke(pressed ? red : red.opacity(0.48), lineWidth: pressed ? 2.0 : 1.3)

            VStack(spacing: 3) {
                BrakePedalIcon()
                    .fill(pressed ? .white : red)
                    .frame(width: 20, height: 20)
                    .offset(y: pressed ? 1.5 : 0)
                    .scaleEffect(pressed ? 0.92 : 1.0)
                Text("BRAKE")
                    .font(.system(size: 8, weight: .black, design: .monospaced))
                    .foregroundStyle(pressed ? .white : red.opacity(0.95))
            }
        }
        .frame(width: 58, height: 58)
        .shadow(color: pressed ? red.opacity(0.55) : .clear, radius: 12)
        .scaleEffect(pressed ? 0.94 : 1.0)
        .animation(.easeOut(duration: 0.1), value: pressed)
        .contentShape(Circle())
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in
                    if !isBrakeFabPressed {
                        isBrakeFabPressed = true
                        onBrakeChanged?(true)
                    }
                }
                .onEnded { _ in
                    if isBrakeFabPressed {
                        isBrakeFabPressed = false
                        onBrakeChanged?(false)
                    }
                }
        )
        .accessibilityLabel(Text("touch_handbrake_badge"))
    }

    // MARK: - 58×58pt Floating NITRO Ring Button (Prototype 05)

    private var nitroFAB: some View {
        let cyan = Color(red: 56 / 255, green: 189 / 255, blue: 248 / 255)
        let iceBlue = Color(red: 186 / 255, green: 230 / 255, blue: 253 / 255)
        let gold = palette.accentGold
        let isActive = engine.isNitroActive
        let isReady = engine.isNitroReady
        let progress = isActive
            ? Math2D.clamp(engine.nitroRemaining / RunEngine.nitroDuration, min: 0, max: 1)
            : Math2D.clamp(engine.nitroCharge, min: 0, max: 1)
        let pct = Int((engine.nitroCharge * 100.0).rounded())

        let buttonBody = ZStack {
            Circle()
                .fill(
                    isActive
                        ? AnyShapeStyle(LinearGradient(colors: [cyan.opacity(0.85), Color(red: 2 / 255, green: 132 / 255, blue: 199 / 255).opacity(0.88)], startPoint: .topLeading, endPoint: .bottomTrailing))
                        : (isReady
                            ? AnyShapeStyle(RadialGradient(colors: [cyan.opacity(0.38), Color(red: 12 / 255, green: 14 / 255, blue: 20 / 255).opacity(0.85)], center: .center, startRadius: 4, endRadius: 30))
                            : AnyShapeStyle(Color(red: 12 / 255, green: 14 / 255, blue: 20 / 255).opacity(0.76)))
                )

            Circle()
                .stroke(Color.white.opacity(0.14), lineWidth: 3.2)
                .padding(3)

            Circle()
                .trim(from: 0, to: CGFloat(progress))
                .stroke(
                    isActive ? iceBlue : (isReady ? cyan : gold),
                    style: StrokeStyle(lineWidth: 3.2, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .padding(3)

            Circle()
                .stroke(
                    isActive ? iceBlue : (isReady ? cyan : Color.white.opacity(0.16)),
                    lineWidth: isReady || isActive ? 1.8 : 1.0
                )

            VStack(spacing: 1) {
                Image(systemName: "bolt.fill")
                    .font(.system(size: 14, weight: .black))
                    .foregroundStyle(isActive ? .white : (isReady ? cyan : gold))
                Text(isActive ? "BOOST" : (isReady ? "NITRO" : "\(pct)%"))
                    .font(.system(size: 8.5, weight: .black, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(isActive ? .white : (isReady ? cyan : .white.opacity(0.82)))
            }
        }
        .frame(width: 58, height: 58)
        .shadow(color: isActive ? cyan.opacity(0.75) : (isReady ? cyan.opacity(0.55) : .clear), radius: isActive ? 16 : 12)
        .opacity(isReady || isActive ? 1.0 : 0.84)

        return Button {
            if isReady {
                onTriggerNitro?()
            }
        } label: {
            buttonBody
        }
        .buttonStyle(.plain)
        .disabled(!isReady)
        .accessibilityLabel(Text("remote_stat_nitro"))
    }

    // MARK: - Center Compact Telemetry Card (Touch & Watch)

    private var linearSteeringCard: some View {
        let pct = Int((engine.nitroCharge * 100.0).rounded())
        return VStack(spacing: 6) {
            HStack(spacing: 8) {
                HStack(spacing: 3) {
                    Image(systemName: "bolt.fill")
                        .font(.system(size: 9.5, weight: .bold))
                    Text(engine.isNitroActive ? "BOOST" : "\(pct)%")
                        .font(.system(size: 10.5, weight: .heavy, design: .monospaced))
                        .monospacedDigit()
                }
                .foregroundStyle(engine.isNitroActive || engine.isNitroReady ? palette.accentCyan : palette.accentGold)

                Spacer(minLength: 6)

                slipStatusLabel
            }

            GeometryReader { geo in
                let w = geo.size.width
                let norm = CGFloat(Math2D.clamp((steering + 1.0) * 0.5, min: 0, max: 1))
                let sweetStartLeft = w * 0.16
                let sweetWidth = w * 0.20
                let sweetStartRight = w - sweetStartLeft - sweetWidth

                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(engine.isNitroActive ? palette.accentCyan.opacity(0.24) : Color.white.opacity(0.14))
                        .frame(height: 6)

                    Capsule()
                        .fill(palette.accentGold.opacity(engine.isInSweetSpot && steering < 0 ? 0.88 : 0.34))
                        .frame(width: sweetWidth, height: 6)
                        .offset(x: sweetStartLeft)

                    Capsule()
                        .fill(palette.accentGold.opacity(engine.isInSweetSpot && steering > 0 ? 0.88 : 0.34))
                        .frame(width: sweetWidth, height: 6)
                        .offset(x: sweetStartRight)

                    Rectangle()
                        .fill(Color.white.opacity(0.35))
                        .frame(width: 1.5, height: 10)
                        .offset(x: w * 0.5 - 0.75)

                    Circle()
                        .fill(isHandbrakeActive ? palette.accentRed : (engine.isInSweetSpot ? palette.accentGold : .white))
                        .frame(width: 12, height: 12)
                        .overlay(Circle().stroke(engine.isNitroActive ? palette.accentCyan : palette.accentGold.opacity(0.75), lineWidth: 1.4))
                        .offset(x: max(0, min(w - 12, norm * (w - 12))))
                }
            }
            .frame(height: 12)
        }
        .padding(.horizontal, 13)
        .padding(.vertical, 9)
        .frame(width: 224)
        .background(Color(red: 10 / 255, green: 12 / 255, blue: 18 / 255).opacity(0.72), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(
                    engine.isNitroActive
                        ? palette.accentCyan.opacity(0.85)
                        : (isHandbrakeActive ? palette.accentRed.opacity(0.75) : Color.white.opacity(0.16)),
                    lineWidth: 1.1
                )
        )
    }

    // MARK: - Center Compact Tilt Arc Card (Tilt)

    private var tiltArcCard: some View {
        let deg = tiltDegrees ?? 0
        let maxDeg = max(10.0, maxTiltDegrees)
        let ratio = Math2D.clamp(deg / maxDeg, min: -1.0, max: 1.0)
        let needleAngle = Angle.degrees(ratio * 68.0)

        return HStack(spacing: 10) {
            ZStack(alignment: .bottom) {
                Canvas { context, size in
                    let center = CGPoint(x: size.width * 0.5, y: size.height - 5)
                    let radius = min(size.width * 0.44, size.height - 9)

                    var baseArc = Path()
                    baseArc.addArc(center: center, radius: radius, startAngle: .degrees(202), endAngle: .degrees(338), clockwise: false)
                    context.stroke(baseArc, with: .color(Color.white.opacity(0.18)), style: StrokeStyle(lineWidth: 5, lineCap: .round))

                    var leftSweet = Path()
                    leftSweet.addArc(center: center, radius: radius, startAngle: .degrees(212), endAngle: .degrees(246), clockwise: false)
                    var rightSweet = Path()
                    rightSweet.addArc(center: center, radius: radius, startAngle: .degrees(294), endAngle: .degrees(328), clockwise: false)
                    let sweetColor = palette.accentGold.opacity(engine.isInSweetSpot ? 0.92 : 0.45)
                    context.stroke(leftSweet, with: .color(sweetColor), style: StrokeStyle(lineWidth: 5, lineCap: .round))
                    context.stroke(rightSweet, with: .color(sweetColor), style: StrokeStyle(lineWidth: 5, lineCap: .round))
                }
                .frame(width: 136, height: 48)

                VStack(spacing: 0) {
                    Circle()
                        .fill(isHandbrakeActive ? palette.accentRed : (engine.isInSweetSpot ? palette.accentGold : .white))
                        .frame(width: 7, height: 7)
                    Rectangle()
                        .fill(Color.white.opacity(0.9))
                        .frame(width: 2, height: 30)
                }
                .offset(y: -4)
                .rotationEffect(needleAngle, anchor: .bottom)

                Text(String(format: "%+.0f°", deg))
                    .font(.system(size: 10.5, weight: .heavy, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(engine.isInSweetSpot ? palette.accentGold : .white)
                    .padding(.bottom, 1)
            }
            .frame(width: 136, height: 48)

            slipStatusLabel
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(Color(red: 10 / 255, green: 12 / 255, blue: 18 / 255).opacity(0.72), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(
                    engine.isNitroActive
                        ? palette.accentCyan.opacity(0.85)
                        : (isHandbrakeActive ? palette.accentRed.opacity(0.75) : Color.white.opacity(0.16)),
                    lineWidth: 1.1
                )
        )
    }

    private var slipStatusLabel: some View {
        let text = isHandbrakeActive
            ? "BRAKE"
            : (engine.isInSweetSpot ? "SWEET \(Int(engine.car.absSlipDegrees))°" : "\(Int(engine.car.absSlipDegrees))°")
        return Text(text)
            .font(.system(size: 11, weight: .heavy, design: .monospaced))
            .monospacedDigit()
            .foregroundStyle(
                isHandbrakeActive
                    ? palette.accentRed
                    : (engine.isInSweetSpot ? palette.accentGold : .white.opacity(0.78))
            )
            .frame(minWidth: 56, alignment: .trailing)
    }
}
