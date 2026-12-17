import HairpinKit
import SwiftUI

/// Unified landscape top floating HUD:
/// - Top-left: pause icon button (+ compact camera toggle while running)
/// - Top-center: countdown / score / combo (or Time Trial elapsed time)
/// - Top-right: input source capsule (`触屏` / `重力` / `Watch` + connection dot)
struct RaceTopHUD: View {
    let phase: RemoteSessionPhase
    let engine: RunEngine
    let inputSource: InputSource
    let isWatchConnected: Bool
    let isHandbrakeActive: Bool
    let cameraMode: RemoteCameraMode
    let palette: CompanionPalette
    let onToggleCamera: () -> Void
    let onPause: () -> Void
    let onBackFromCountdown: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            leadingControls
            Spacer(minLength: 8)
            HStack(spacing: 8) {
                centerTelemetryCapsule
                if phase == .running, engine.activeSurface != .asphalt {
                    SurfaceStatusBadge(surface: engine.activeSurface)
                        .transition(.opacity.combined(with: .scale(scale: 0.9)))
                }
            }
            .animation(.easeOut(duration: 0.16), value: engine.activeSurface)
            Spacer(minLength: 8)
            inputSourceCapsule
        }
    }

    @ViewBuilder
    private var leadingControls: some View {
        if phase == .countdown {
            PhoneGlassCircleButton(
                systemName: "chevron.left",
                iconSize: 15,
                diameter: 36,
                forceDarkSurface: true,
                accessibilityKey: "remote_back",
                action: onBackFromCountdown
            )
        } else {
            HStack(spacing: 8) {
                PhoneGlassCircleButton(
                    systemName: "pause",
                    iconSize: 14,
                    diameter: 36,
                    forceDarkSurface: true,
                    accessibilityKey: "remote_paused_title",
                    action: onPause
                )

                PhoneGlassCapsuleButton(
                    forceDarkSurface: true,
                    strokeColor: cameraMode == .overview ? palette.accentGold.opacity(0.65) : nil,
                    accessibilityKey: "settings_camera_mode"
                ) {
                    onToggleCamera()
                } content: {
                    Image(
                        systemName: cameraMode == .close
                            ? "arrow.down.right.and.arrow.up.left"
                            : "arrow.up.left.and.arrow.down.right"
                    )
                    .font(.system(size: 11, weight: .bold))
                    Text(cameraMode == .close ? "camera_close_short" : "camera_overview_short")
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .lineLimit(1)
                }
                .foregroundStyle(cameraMode == .overview ? palette.accentGold : .white)
            }
        }
    }

    @ViewBuilder
    private var centerTelemetryCapsule: some View {
        if phase == .countdown {
            PhoneGlassCapsule(forceDarkSurface: true) {
                Circle()
                    .fill(inputSource == .watchRemote ? (isWatchConnected ? palette.accentGreen : palette.accentGold) : palette.accentCyan)
                    .frame(width: 7, height: 7)
                Text(
                    inputSource == .phoneTilt
                        ? "race_tilt_calibrating_badge"
                        : (inputSource == .watchRemote ? "remote_syncing_badge" : "race_ready_badge")
                )
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
            }
        } else {
            PhoneGlassCapsule(
                forceDarkSurface: true,
                strokeColor: centerStrokeColor
            ) {
                if engine.runMode == .timeTrial {
                    Text(String(format: "%.2fs", engine.elapsedTime))
                        .font(.system(size: 15, weight: .heavy, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(
                            engine.isNitroActive || engine.isBoostPadActive || engine.isApexBoostActive
                                ? palette.accentCyan
                                : .white
                        )

                    Divider()
                        .frame(height: 14)
                        .overlay(Color.white.opacity(0.24))

                    statusOrProgressView
                } else {
                    Text(String(format: "%.1fs", engine.remainingTime))
                        .font(.system(size: 15, weight: .heavy, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(engine.remainingTime <= 5.0 ? palette.accentRed : .white)

                    Divider()
                        .frame(height: 14)
                        .overlay(Color.white.opacity(0.24))

                    statusOrScoreView
                }
            }
        }
    }

    private var centerStrokeColor: Color? {
        if engine.isNitroActive || engine.isBoostPadActive || engine.isApexBoostActive {
            return palette.accentCyan.opacity(0.75)
        }
        if isHandbrakeActive { return palette.accentRed.opacity(0.75) }
        if engine.isInSweetSpot { return palette.accentGold.opacity(0.65) }
        return nil
    }

    @ViewBuilder
    private var statusOrProgressView: some View {
        if engine.isNitroActive {
            Text("⚡ BOOST")
                .font(.system(size: 12, weight: .black, design: .monospaced))
                .foregroundStyle(palette.accentCyan)
        } else if engine.isBoostPadActive {
            Text("BOOST+")
                .font(.system(size: 12, weight: .black, design: .monospaced))
                .foregroundStyle(palette.accentCyan)
        } else if engine.isApexBoostActive {
            Text("APEX+")
                .font(.system(size: 12, weight: .black, design: .monospaced))
                .foregroundStyle(palette.accentCyan)
        } else if isHandbrakeActive {
            Text("BRAKE")
                .font(.system(size: 12, weight: .black, design: .monospaced))
                .foregroundStyle(palette.accentRed)
        } else {
            Text("\(Int((engine.lastQuery.progress * 100.0).rounded()))%")
                .font(.system(size: 14, weight: .heavy, design: .monospaced))
                .monospacedDigit()
                .foregroundStyle(palette.accentGold)
        }
    }

    @ViewBuilder
    private var statusOrScoreView: some View {
        if engine.isNitroActive {
            Text("⚡ BOOST")
                .font(.system(size: 12, weight: .black, design: .monospaced))
                .foregroundStyle(palette.accentCyan)
        } else if engine.isBoostPadActive {
            Text("BOOST+")
                .font(.system(size: 12, weight: .black, design: .monospaced))
                .foregroundStyle(palette.accentCyan)
        } else if engine.isApexBoostActive {
            Text("APEX+")
                .font(.system(size: 12, weight: .black, design: .monospaced))
                .foregroundStyle(palette.accentCyan)
        } else if isHandbrakeActive {
            Text("BRAKE")
                .font(.system(size: 12, weight: .black, design: .monospaced))
                .foregroundStyle(palette.accentRed)
        } else {
            HStack(spacing: 5) {
                Text(engine.score.formatted(.number.grouping(.automatic)))
                    .font(.system(size: 14, weight: .heavy, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(palette.accentGold)
                if engine.combo > 1 {
                    Text("×\(engine.combo)")
                        .font(.system(size: 12, weight: .black, design: .monospaced))
                        .foregroundStyle(palette.accentGold)
                }
            }
        }
    }

    private var inputSourceCapsule: some View {
        PhoneGlassCapsule(
            forceDarkSurface: true,
            strokeColor: inputSource == .watchRemote && isWatchConnected ? palette.accentGreen.opacity(0.55) : nil
        ) {
            Image(systemName: inputSource.iconName)
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(inputSource == .phoneTilt ? palette.accentGold : palette.accentCyan)

            Text(inputSource.badgeTitleKey)
                .font(.system(size: 11.5, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .lineLimit(1)

            if inputSource == .watchRemote {
                Circle()
                    .fill(isWatchConnected ? palette.accentGreen : palette.accentRed)
                    .frame(width: 7, height: 7)
            }
        }
    }
}

/// Contextual surface grip badge shown beside the top telemetry capsule when driving on wet, gravel, or ice.
struct SurfaceStatusBadge: View {
    let surface: SurfaceType

    private var tint: Color {
        switch surface {
        case .asphalt: return .white
        case .wet: return Color(red: 0.34, green: 0.78, blue: 1.0)
        case .gravel: return Color(red: 0.96, green: 0.76, blue: 0.44)
        case .ice: return Color(red: 0.72, green: 0.95, blue: 1.0)
        }
    }

    var body: some View {
        if let code = surface.hudShortCode, let symbol = surface.sfSymbol {
            PhoneGlassCapsule(forceDarkSurface: true, strokeColor: tint.opacity(0.75)) {
                Image(systemName: symbol)
                    .font(.system(size: 10.5, weight: .bold))
                    .foregroundStyle(tint)
                Text(code)
                    .font(.system(size: 11, weight: .black, design: .monospaced))
                    .foregroundStyle(tint)
                    .lineLimit(1)
            }
        }
    }
}

/// Unified bottom telemetry bar:
/// - Touch & Watch modes: horizontal steering bar + 20°–55° golden sweet-spot drift zone indicator
/// - Tilt mode: curved tilt angle arc gauge (±maxTiltDegrees, default ±25°)
struct RaceBottomTelemetryHUD: View {
    let engine: RunEngine
    let inputSource: InputSource
    let steering: Double
    let tiltDegrees: Double?
    let maxTiltDegrees: Double
    let isHandbrakeActive: Bool
    let palette: CompanionPalette
    let onTriggerNitro: (() -> Void)?

    var body: some View {
        if inputSource == .phoneTilt {
            tiltArcTelemetry
        } else {
            linearSteeringTelemetry
        }
    }

    private var linearSteeringTelemetry: some View {
        VStack(spacing: 6) {
            HStack(spacing: 8) {
                nitroBadge
                Spacer(minLength: 8)
                slipStatusLabel
            }

            // Horizontal steering bar with 20°–55° golden sweet-spot drift zone markers.
            GeometryReader { geo in
                let w = geo.size.width
                let norm = CGFloat(Math2D.clamp((steering + 1.0) * 0.5, min: 0, max: 1))
                let sweetStartLeft = w * 0.16
                let sweetWidth = w * 0.20
                let sweetStartRight = w - sweetStartLeft - sweetWidth

                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.white.opacity(0.14))
                        .frame(height: 6)

                    // Left & right golden sweet-spot drift zones (20°–55°).
                    Capsule()
                        .fill(palette.accentGold.opacity(engine.isInSweetSpot && steering < 0 ? 0.85 : 0.32))
                        .frame(width: sweetWidth, height: 6)
                        .offset(x: sweetStartLeft)

                    Capsule()
                        .fill(palette.accentGold.opacity(engine.isInSweetSpot && steering > 0 ? 0.85 : 0.32))
                        .frame(width: sweetWidth, height: 6)
                        .offset(x: sweetStartRight)

                    // Center tick.
                    Rectangle()
                        .fill(Color.white.opacity(0.35))
                        .frame(width: 1.5, height: 10)
                        .offset(x: w * 0.5 - 0.75)

                    // Active steering thumb.
                    Circle()
                        .fill(isHandbrakeActive ? palette.accentRed : (engine.isInSweetSpot ? palette.accentGold : .white))
                        .frame(width: 12, height: 12)
                        .shadow(color: (engine.isInSweetSpot ? palette.accentGold : .white).opacity(0.55), radius: 3)
                        .offset(x: max(0, min(w - 12, norm * (w - 12))))
                }
            }
            .frame(height: 12)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .frame(maxWidth: 320)
        .background(Color.black.opacity(0.68), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(
                    engine.isNitroActive
                        ? palette.accentCyan.opacity(0.8)
                        : (isHandbrakeActive ? palette.accentRed.opacity(0.75) : Color.white.opacity(0.16)),
                    lineWidth: 1.1
                )
        )
    }

    private var tiltArcTelemetry: some View {
        let deg = tiltDegrees ?? 0
        let maxDeg = max(10.0, maxTiltDegrees)
        let ratio = Math2D.clamp(deg / maxDeg, min: -1.0, max: 1.0)
        let needleAngle = Angle.degrees(ratio * 68.0)

        return HStack(spacing: 14) {
            nitroBadge

            ZStack(alignment: .bottom) {
                Canvas { context, size in
                    let center = CGPoint(x: size.width * 0.5, y: size.height - 6)
                    let radius = min(size.width * 0.44, size.height - 10)

                    var baseArc = Path()
                    baseArc.addArc(
                        center: center,
                        radius: radius,
                        startAngle: .degrees(202),
                        endAngle: .degrees(338),
                        clockwise: false
                    )
                    context.stroke(baseArc, with: .color(Color.white.opacity(0.18)), style: StrokeStyle(lineWidth: 5, lineCap: .round))

                    var leftSweet = Path()
                    leftSweet.addArc(
                        center: center,
                        radius: radius,
                        startAngle: .degrees(212),
                        endAngle: .degrees(246),
                        clockwise: false
                    )
                    var rightSweet = Path()
                    rightSweet.addArc(
                        center: center,
                        radius: radius,
                        startAngle: .degrees(294),
                        endAngle: .degrees(328),
                        clockwise: false
                    )
                    let sweetColor = palette.accentGold.opacity(engine.isInSweetSpot ? 0.92 : 0.45)
                    context.stroke(leftSweet, with: .color(sweetColor), style: StrokeStyle(lineWidth: 5, lineCap: .round))
                    context.stroke(rightSweet, with: .color(sweetColor), style: StrokeStyle(lineWidth: 5, lineCap: .round))
                }
                .frame(width: 148, height: 54)

                // Rotating steering needle
                VStack(spacing: 0) {
                    Circle()
                        .fill(isHandbrakeActive ? palette.accentRed : (engine.isInSweetSpot ? palette.accentGold : .white))
                        .frame(width: 8, height: 8)
                    Rectangle()
                        .fill(Color.white.opacity(0.9))
                        .frame(width: 2, height: 34)
                }
                .offset(y: -4)
                .rotationEffect(needleAngle, anchor: .bottom)

                Text(String(format: "%+.0f°", deg))
                    .font(.system(size: 11, weight: .heavy, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(engine.isInSweetSpot ? palette.accentGold : .white)
                    .padding(.bottom, 2)
            }
            .frame(width: 148, height: 54)

            slipStatusLabel
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 6)
        .background(Color.black.opacity(0.68), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(
                    isHandbrakeActive ? palette.accentRed.opacity(0.75) : Color.white.opacity(0.16),
                    lineWidth: 1.1
                )
        )
    }

    @ViewBuilder
    private var nitroBadge: some View {
        let fillRatio = engine.isNitroActive
            ? (engine.nitroRemaining / RunEngine.nitroDuration)
            : engine.nitroCharge
        let canTrigger = engine.isNitroReady && onTriggerNitro != nil

        let label = HStack(spacing: 5) {
            Image(systemName: "bolt.fill")
                .font(.system(size: 10, weight: .bold))
            ZStack(alignment: .leading) {
                Capsule().fill(Color.white.opacity(0.16))
                Capsule()
                    .fill(engine.isNitroActive || engine.isNitroReady ? palette.accentCyan : palette.accentGold)
                    .frame(width: 44 * CGFloat(Math2D.clamp(fillRatio, min: 0, max: 1)))
            }
            .frame(width: 44, height: 5)
        }
        .foregroundStyle(engine.isNitroActive || engine.isNitroReady ? palette.accentCyan : .white.opacity(0.75))
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(
            (canTrigger ? palette.accentCyan.opacity(0.22) : Color.white.opacity(0.08)),
            in: Capsule()
        )
        .overlay(
            Capsule().stroke(canTrigger ? palette.accentCyan.opacity(0.8) : Color.clear, lineWidth: 1)
        )

        if let onTriggerNitro, engine.isNitroReady {
            Button(action: onTriggerNitro) {
                label
            }
            .buttonStyle(.plain)
        } else {
            label
        }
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
                    : (engine.isInSweetSpot ? palette.accentGold : .white.opacity(0.75))
            )
            .frame(minWidth: 56, alignment: .trailing)
    }
}

extension InputSource {
    var badgeTitleKey: LocalizedStringKey {
        switch self {
        case .phoneTouch: return "input_source_touch"
        case .phoneTilt: return "input_source_tilt"
        case .watchRemote: return "input_source_watch_remote"
        case .watchCrown: return "input_source_watch_crown"
        case .watchRoll: return "input_source_watch_roll"
        }
    }

    var iconName: String {
        switch self {
        case .phoneTouch: return "hand.tap.fill"
        case .phoneTilt: return "gyroscope"
        case .watchRemote, .watchCrown, .watchRoll: return "applewatch"
        }
    }

    var isPhoneNative: Bool {
        self == .phoneTouch || self == .phoneTilt
    }
}
