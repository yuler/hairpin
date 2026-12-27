import HairpinKit
import SwiftUI
import UIKit

/// Landscape top HUD for 1v1 real-time PK:
/// - Top-left: exit room button + camera mode toggle
/// - Top-center: timer + local score/progress (white) vs opponent score/progress (cyan)
/// - Top-right: live RTT badge (`< 100ms` green, `100–200ms` yellow, `> 200ms` red)
struct PKTopHUD: View {
    let isCountingDown: Bool
    let winMode: PKWinMode
    let localEngine: RunEngine
    let opponentEngine: RunEngine
    let opponentName: String
    let opponentPhoto: UIImage?
    let transportKind: PKTransportKind?
    let rttMs: Double?
    let connectionQuality: PKConnectionQuality
    let cameraMode: RemoteCameraMode
    let palette: CompanionPalette
    let onToggleCamera: () -> Void
    let onExit: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            HStack(spacing: 8) {
                PhoneGlassCircleButton(
                    systemName: "xmark",
                    iconSize: 13,
                    diameter: 36,
                    tint: palette.accentRed,
                    forceDarkSurface: true,
                    accessibilityKey: "pk_exit_room",
                    action: onExit
                )

                if !isCountingDown {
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

            Spacer(minLength: 6)

            HStack(spacing: 8) {
                centerPKCapsule
                if !isCountingDown, localEngine.activeSurface != .asphalt {
                    SurfaceStatusBadge(surface: localEngine.activeSurface)
                        .transition(.opacity.combined(with: .scale(scale: 0.9)))
                }
            }
            .animation(.easeOut(duration: 0.16), value: localEngine.activeSurface)

            Spacer(minLength: 6)

            rttBadgeCapsule
        }
    }

    private var centerPKCapsule: some View {
        let isLocalBoost = localEngine.isNitroActive || localEngine.isBoostPadActive || localEngine.isApexBoostActive
        return PhoneGlassCapsule(
            forceDarkSurface: true,
            strokeColor: isLocalBoost ? palette.accentCyan.opacity(0.75) : Color.white.opacity(0.24)
        ) {
            if isCountingDown {
                Circle().fill(palette.accentCyan).frame(width: 7, height: 7)
                Text("pk_hud_ready_vs \(opponentName)")
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .lineLimit(1)
            } else {
                // Prototype 04 `pk-race` center HUD order: Clock | Local Score | Opponent Initial + Score
                if winMode == .driftScore30s {
                    Text(formatRaceClock(localEngine.remainingTime))
                        .font(.system(size: 14, weight: .black, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(localEngine.remainingTime <= 5.0 ? palette.accentRed : .white)
                } else {
                    Text(String(format: "%.2fs", localEngine.elapsedTime))
                        .font(.system(size: 14, weight: .black, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(.white)
                }

                Divider().frame(height: 14).overlay(Color.white.opacity(0.24))

                Text(metricString(for: localEngine))
                    .font(.system(size: 14, weight: .heavy, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(.white)

                Divider().frame(height: 14).overlay(Color.white.opacity(0.24))

                HStack(spacing: 4) {
                    PKPlayerAvatar(
                        photo: opponentPhoto,
                        initial: PKPlayerAvatar.initial(of: opponentName, fallback: "P"),
                        tint: palette.accentCyan,
                        size: 18
                    )
                    Text(metricString(for: opponentEngine))
                        .font(.system(size: 13.5, weight: .heavy, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(palette.accentCyan)
                }
            }
        }
    }

    private var rttBadgeCapsule: some View {
        let color = rttColor
        return PhoneGlassCapsule(forceDarkSurface: true, strokeColor: color.opacity(0.65)) {
            Image(systemName: transportKind == .lan ? "dot.radiowaves.left.and.right" : "wifi")
                .font(.system(size: 10.5, weight: .bold))
                .foregroundStyle(color)
            if transportKind == .lan {
                Text("LAN")
                    .font(.system(size: 10, weight: .black, design: .rounded))
                    .foregroundStyle(color)
            }
            if let rttMs {
                Text("\(Int(rttMs.rounded()))ms")
                    .font(.system(size: 11.5, weight: .heavy, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(color)
            } else {
                Text("--ms")
                    .font(.system(size: 11.5, weight: .bold, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.75))
            }
        }
    }

    private var rttColor: Color {
        guard rttMs != nil else { return palette.secondaryText }
        switch connectionQuality {
        case .good: return palette.accentGreen
        case .warning: return palette.accentGold
        case .poor: return palette.accentRed
        }
    }

    private func metricString(for engine: RunEngine) -> String {
        switch winMode {
        case .driftScore30s:
            return engine.score.formatted(.number.grouping(.automatic))
        case .timeTrial:
            return "\(Int((engine.lastQuery.progress * 100.0).rounded()))%"
        }
    }
}

/// Overlay shown when sustained RTT exceeds 300ms or the opponent disconnects mid-match.
struct PKDisconnectProtectionOverlay: View {
    let isOpponentDisconnected: Bool
    let rttMs: Double?
    let palette: CompanionPalette
    let onExit: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.72).ignoresSafeArea()

            VStack(spacing: 14) {
                Image(systemName: isOpponentDisconnected ? "wifi.slash" : "exclamationmark.triangle.fill")
                    .font(.system(size: 32, weight: .bold))
                    .foregroundStyle(palette.accentRed)

                Text(isOpponentDisconnected ? "pk_disconnect_opponent_left" : "pk_disconnect_high_latency")
                    .font(.system(size: 18, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)

                if let rttMs, !isOpponentDisconnected {
                    Text("RTT \(Int(rttMs.rounded())) ms (> 300 ms)")
                        .font(.system(size: 13, weight: .bold, design: .monospaced))
                        .foregroundStyle(palette.accentGold)
                }

                Text(isOpponentDisconnected ? "pk_disconnect_opponent_left_sub" : "pk_disconnect_waiting_recovery")
                    .font(.system(size: 12.5, weight: .medium, design: .rounded))
                    .foregroundStyle(.white.opacity(0.76))
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 320)

                Button(action: onExit) {
                    Text("pk_exit_room")
                        .font(.system(size: 14, weight: .heavy, design: .rounded))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 24)
                        .padding(.vertical, 10)
                        .background(palette.accentRed.opacity(0.88), in: Capsule())
                }
                .buttonStyle(.plain)
                .padding(.top, 4)
            }
            .padding(24)
            .background(Color(red: 18 / 255, green: 18 / 255, blue: 22 / 255).opacity(0.95), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).stroke(palette.accentRed.opacity(0.55), lineWidth: 1.2))
        }
    }
}

/// Post-race 1v1 PK result overlay with Win/Lose/Draw banner, scores/times, rollback telemetry, and live Rematch.
struct PKResultOverlay: View {
    let result: PKMatchResult?
    let opponentForfeited: Bool
    let localSlot: PKPlayerSlot
    let opponentName: String
    let localDisplayName: String
    let localPhoto: UIImage?
    let opponentPhoto: UIImage?
    let localRematchReady: Bool
    let remoteRematchReady: Bool
    let isOpponentDisconnected: Bool
    let palette: CompanionPalette
    let onRematch: () -> Void
    let onExit: () -> Void

    private enum Outcome {
        case win, lose, draw
    }

    private var outcome: Outcome {
        if opponentForfeited { return .win }
        guard let result else { return .draw }
        guard let winner = result.winner else { return .draw }
        return winner == localSlot ? .win : .lose
    }

    private var bannerTitleKey: LocalizedStringKey {
        switch outcome {
        case .win: return "pk_result_win"
        case .lose: return "pk_result_lose"
        case .draw: return "pk_result_draw"
        }
    }

    private var bannerTint: Color {
        switch outcome {
        case .win: return palette.accentGold
        case .lose: return palette.accentRed
        case .draw: return palette.accentCyan
        }
    }

    var body: some View {
        ZStack {
            Color.black.opacity(0.72).ignoresSafeArea()

            HStack(alignment: .center, spacing: 28) {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 6) {
                        if outcome == .win {
                            Text("🏆").font(.system(size: 13))
                        }
                        Text(bannerTitleKey)
                            .font(.system(size: 13, weight: .heavy, design: .rounded))
                            .foregroundStyle(bannerTint)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 5)
                    .background(bannerTint.opacity(0.18), in: Capsule())
                    .overlay(Capsule().stroke(bannerTint.opacity(0.65), lineWidth: 1))

                    if opponentForfeited {
                        Text("pk_result_opponent_forfeited")
                            .font(.system(size: 13, weight: .semibold, design: .rounded))
                            .foregroundStyle(.white.opacity(0.78))
                    }

                    if let result {
                        let localScore = localSlot == .host ? result.hostScore : result.guestScore
                        let oppScore = localSlot == .host ? result.guestScore : result.hostScore
                        let localTime = localSlot == .host ? result.hostElapsedTime : result.guestElapsedTime
                        let oppTime = localSlot == .host ? result.guestElapsedTime : result.hostElapsedTime
                        let localApex = localSlot == .host ? result.hostApexCount : result.guestApexCount
                        let oppApex = localSlot == .host ? result.guestApexCount : result.hostApexCount

                        // Side-by-side bare scores matching Prototype 04 `pk-result`
                        HStack(alignment: .firstTextBaseline, spacing: 24) {
                            VStack(alignment: .leading, spacing: 2) {
                                HStack(spacing: 5) {
                                    PKPlayerAvatar(
                                        photo: localPhoto,
                                        initial: PKPlayerAvatar.initial(of: localDisplayName, fallback: "Y"),
                                        tint: palette.accentGold,
                                        size: 18
                                    )
                                    Text("pk_you_label")
                                        .font(.system(size: 12, weight: .bold, design: .rounded))
                                        .foregroundStyle(.white.opacity(0.72))
                                }
                                Text(
                                    result.winMode == .driftScore30s
                                        ? localScore.formatted(.number.grouping(.automatic))
                                        : String(format: "%.2fs", localTime)
                                )
                                .font(.system(size: 46, weight: .black, design: .monospaced))
                                .monospacedDigit()
                                .foregroundStyle(.white)
                            }

                            VStack(alignment: .leading, spacing: 2) {
                                HStack(spacing: 5) {
                                    PKPlayerAvatar(
                                        photo: opponentPhoto,
                                        initial: PKPlayerAvatar.initial(of: opponentName, fallback: "P"),
                                        tint: palette.accentCyan,
                                        size: 18
                                    )
                                    Text(opponentName)
                                        .font(.system(size: 12, weight: .bold, design: .rounded))
                                        .foregroundStyle(palette.accentCyan.opacity(0.85))
                                        .lineLimit(1)
                                }
                                Text(
                                    result.winMode == .driftScore30s
                                        ? oppScore.formatted(.number.grouping(.automatic))
                                        : String(format: "%.2fs", oppTime)
                                )
                                .font(.system(size: 30, weight: .heavy, design: .monospaced))
                                .monospacedDigit()
                                .foregroundStyle(palette.accentCyan)
                            }
                        }

                        // Compact collision & apex line: 碰撞 3 次 · 擦弯心 9 vs 7
                        Text("\(String(localized: "pk_result_collisions")) \(result.collisionCount) · \(String(localized: "result_metric_apex")) \(localApex) vs \(oppApex)")
                            .font(.system(size: 13.5, weight: .semibold, design: .rounded))
                            .foregroundStyle(.white.opacity(0.82))
                    }

                    if localRematchReady || remoteRematchReady {
                        Text(localRematchReady ? "pk_rematch_waiting" : "pk_rematch_opponent_ready")
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                            .foregroundStyle(palette.accentGold)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                // Right column: 2 stacked pure-icon Liquid Glass circles (Rematch + Exit)
                VStack(spacing: 16) {
                    if !isOpponentDisconnected {
                        PhoneGlassActionIconButton(
                            systemName: "arrow.counterclockwise",
                            iconSize: 22,
                            diameter: 62,
                            style: .primary(tint: palette.accentGold, iconColor: palette.accentGold),
                            accessibilityKey: "pk_rematch_action",
                            action: {
                                // Tapping again while waiting resends the rematch request in case it was lost.
                                onRematch()
                            }
                        )
                        .opacity(localRematchReady ? 0.5 : 1.0)
                    }

                    PhoneGlassActionIconButton(
                        systemName: "xmark",
                        iconSize: 20,
                        diameter: 54,
                        style: .glass(tint: nil, iconColor: .white),
                        accessibilityKey: "pk_exit_room",
                        action: onExit
                    )
                }
            }
            .padding(.horizontal, 36)
            .padding(.vertical, 20)
        }
    }
}
