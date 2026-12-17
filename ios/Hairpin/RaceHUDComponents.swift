import HairpinKit
import SwiftUI

/// Custom irregular polygonal rock-cluster icon matching Prototype 05 `GRAVEL` badge (`helpers.js:17`).
struct GravelClusterIcon: Shape {
    func path(in rect: CGRect) -> Path {
        let sx = rect.width / 16.0
        let sy = rect.height / 16.0
        var path = Path()
        // Large left stone
        path.move(to: CGPoint(x: 2 * sx, y: 11 * sy))
        path.addLine(to: CGPoint(x: 4.5 * sx, y: 6.5 * sy))
        path.addLine(to: CGPoint(x: 8.5 * sx, y: 7.5 * sy))
        path.addLine(to: CGPoint(x: 9 * sx, y: 12.5 * sy))
        path.addLine(to: CGPoint(x: 3.5 * sx, y: 13.5 * sy))
        path.closeSubpath()
        // Top-right stone
        path.move(to: CGPoint(x: 8 * sx, y: 5.5 * sy))
        path.addLine(to: CGPoint(x: 10.5 * sx, y: 2.5 * sy))
        path.addLine(to: CGPoint(x: 13.8 * sx, y: 4.5 * sy))
        path.addLine(to: CGPoint(x: 12.2 * sx, y: 7.8 * sy))
        path.closeSubpath()
        // Bottom-right pebble
        path.move(to: CGPoint(x: 10.5 * sx, y: 9.8 * sy))
        path.addLine(to: CGPoint(x: 13.5 * sx, y: 9 * sy))
        path.addLine(to: CGPoint(x: 14.8 * sx, y: 12.2 * sy))
        path.addLine(to: CGPoint(x: 11.2 * sx, y: 13.2 * sy))
        path.closeSubpath()
        return path
    }
}

/// Unified landscape top floating HUD:
/// - Top-left: pause icon button (+ compact camera toggle while running)
/// - Top-center: countdown / score / combo (or Time Trial elapsed time) + contextual surface badge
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
            if phase != .countdown {
                HStack(spacing: 8) {
                    centerTelemetryCapsule
                    if phase == .running, engine.activeSurface != .asphalt {
                        SurfaceStatusBadge(surface: engine.activeSurface)
                            .transition(.opacity.combined(with: .scale(scale: 0.9)))
                    }
                }
                .animation(.easeOut(duration: 0.16), value: engine.activeSurface)
            }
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

    private var centerTelemetryCapsule: some View {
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
                Text(formatRaceClock(engine.remainingTime))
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

    private var centerStrokeColor: Color? {
        if engine.isNitroActive || engine.isBoostPadActive || engine.isApexBoostActive {
            return palette.accentCyan.opacity(0.78)
        }
        if isHandbrakeActive { return palette.accentRed.opacity(0.75) }
        if engine.isInSweetSpot { return palette.accentGold.opacity(0.65) }
        return nil
    }

    @ViewBuilder
    private var statusOrProgressView: some View {
        if engine.isNitroActive || engine.isBoostPadActive {
            Text("⚡ BOOST")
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
        if engine.isNitroActive || engine.isBoostPadActive {
            Text("⚡ BOOST")
                .font(.system(size: 12, weight: .black, design: .monospaced))
                .foregroundStyle(palette.accentCyan)
        } else if engine.isApexBoostActive {
            Text("APEX+")
                .font(.system(size: 12, weight: .black, design: .monospaced))
                .foregroundStyle(palette.accentCyan)
        } else {
            Text(engine.score.formatted(.number.grouping(.automatic)))
                .font(.system(size: 14, weight: .heavy, design: .monospaced))
                .monospacedDigit()
                .foregroundStyle(.white)
            if engine.combo > 1 {
                Divider()
                    .frame(height: 14)
                    .overlay(Color.white.opacity(0.24))
                Text("×\(engine.combo)")
                    .font(.system(size: 13, weight: .black, design: .monospaced))
                    .foregroundStyle(palette.accentGold)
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

/// Formats seconds as `m:ss.d` matching Prototype 04 (`0:18.4`).
func formatRaceClock(_ seconds: Double) -> String {
    let clamped = max(0, seconds)
    let mins = Int(clamped) / 60
    let rem = clamped - Double(mins * 60)
    return String(format: "%d:%04.1f", mins, rem)
}

/// Contextual surface grip badge (`WATER` / `GRAVEL` / `ICE`) matching Prototype 05.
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
        if let code = surface.hudShortCode {
            PhoneGlassCapsule(forceDarkSurface: true, strokeColor: tint.opacity(0.75)) {
                if surface == .gravel {
                    GravelClusterIcon()
                        .fill(tint)
                        .frame(width: 12, height: 12)
                } else if let symbol = surface.sfSymbol {
                    Image(systemName: symbol)
                        .font(.system(size: 10.5, weight: .bold))
                        .foregroundStyle(tint)
                }
                Text(code)
                    .font(.system(size: 11, weight: .black, design: .monospaced))
                    .foregroundStyle(tint)
                    .lineLimit(1)
            }
        }
    }
}

// Bottom Brake/Telemetry/Nitro dock moved to sibling file: RaceBottomDockHUD.swift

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
