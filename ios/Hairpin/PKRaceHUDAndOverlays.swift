import HairpinKit
import SwiftUI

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
                // Local metric (white dot)
                HStack(spacing: 5) {
                    Circle().fill(Color.white).frame(width: 7, height: 7)
                    Text(metricString(for: localEngine))
                        .font(.system(size: 13.5, weight: .heavy, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(.white)
                }

                Divider().frame(height: 14).overlay(Color.white.opacity(0.24))

                // Clock
                if winMode == .driftScore30s {
                    Text(String(format: "%.1fs", localEngine.remainingTime))
                        .font(.system(size: 14, weight: .black, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(localEngine.remainingTime <= 5.0 ? palette.accentRed : palette.accentGold)
                } else {
                    Text(String(format: "%.2fs", localEngine.elapsedTime))
                        .font(.system(size: 14, weight: .black, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(.white)
                }

                Divider().frame(height: 14).overlay(Color.white.opacity(0.24))

                // Opponent metric (cyan dot)
                HStack(spacing: 5) {
                    Text(metricString(for: opponentEngine))
                        .font(.system(size: 13.5, weight: .heavy, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(palette.accentCyan)
                    Circle().fill(palette.accentCyan).frame(width: 7, height: 7)
                }
            }
        }
    }

    private var rttBadgeCapsule: some View {
        let color = rttColor
        return PhoneGlassCapsule(forceDarkSurface: true, strokeColor: color.opacity(0.65)) {
            Circle()
                .fill(color)
                .frame(width: 7, height: 7)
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
    let rollbackCount: Int
    let maxRollbackDepth: Int
    let desyncCount: Int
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
            Color.black.opacity(0.76).ignoresSafeArea()

            VStack(spacing: 14) {
                VStack(spacing: 4) {
                    Text(bannerTitleKey)
                        .font(.system(size: 32, weight: .black, design: .rounded))
                        .foregroundStyle(bannerTint)

                    if opponentForfeited {
                        Text("pk_result_opponent_forfeited")
                            .font(.system(size: 12, weight: .semibold, design: .rounded))
                            .foregroundStyle(.white.opacity(0.78))
                    }
                }

                if let result {
                    HStack(spacing: 12) {
                        playerScoreCard(
                            titleKey: "pk_you_label",
                            tint: .white,
                            score: localSlot == .host ? result.hostScore : result.guestScore,
                            maxCombo: localSlot == .host ? result.hostMaxCombo : result.guestMaxCombo,
                            elapsedTime: localSlot == .host ? result.hostElapsedTime : result.guestElapsedTime,
                            progress: localSlot == .host ? result.hostProgress : result.guestProgress,
                            finishedTrack: localSlot == .host ? result.hostFinishedTrack : result.guestFinishedTrack,
                            winMode: result.winMode,
                            isWinner: result.winner == localSlot
                        )

                        playerScoreCard(
                            titleText: opponentName,
                            tint: palette.accentCyan,
                            score: localSlot == .host ? result.guestScore : result.hostScore,
                            maxCombo: localSlot == .host ? result.guestMaxCombo : result.hostMaxCombo,
                            elapsedTime: localSlot == .host ? result.guestElapsedTime : result.hostElapsedTime,
                            progress: localSlot == .host ? result.guestProgress : result.hostProgress,
                            finishedTrack: localSlot == .host ? result.guestFinishedTrack : result.hostFinishedTrack,
                            winMode: result.winMode,
                            isWinner: result.winner == localSlot.opponent
                        )
                    }
                }

                // Subtle rollback / determinism telemetry line.
                Text("Rollback: \(rollbackCount) (max \(maxRollbackDepth)f) · \(desyncCount == 0 ? "Sync OK" : "Desync \(desyncCount)")")
                    .font(.system(size: 10.5, weight: .medium, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.5))

                HStack(spacing: 12) {
                    Button(action: onExit) {
                        Text("pk_exit_room")
                            .font(.system(size: 14, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 20)
                            .padding(.vertical, 12)
                            .background(Color.white.opacity(0.12), in: Capsule())
                            .overlay(Capsule().stroke(Color.white.opacity(0.24), lineWidth: 1))
                    }
                    .buttonStyle(.plain)

                    if !isOpponentDisconnected {
                        Button(action: onRematch) {
                            HStack(spacing: 8) {
                                if localRematchReady {
                                    ProgressView().controlSize(.small).tint(.black)
                                    Text("pk_rematch_waiting")
                                } else {
                                    Image(systemName: "arrow.clockwise")
                                    Text(remoteRematchReady ? "pk_rematch_opponent_ready" : "pk_rematch_action")
                                }
                            }
                            .font(.system(size: 14, weight: .heavy, design: .rounded))
                            .foregroundStyle(.black)
                            .padding(.horizontal, 22)
                            .padding(.vertical, 12)
                            .background(palette.accentCyan, in: Capsule())
                        }
                        .buttonStyle(.plain)
                        .disabled(localRematchReady)
                    }
                }
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 20)
            .frame(maxWidth: 460)
            .background(Color(red: 16 / 255, green: 16 / 255, blue: 20 / 255).opacity(0.95), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).stroke(bannerTint.opacity(0.45), lineWidth: 1.2))
        }
    }

    private func playerScoreCard(
        titleKey: LocalizedStringKey? = nil,
        titleText: String? = nil,
        tint: Color,
        score: Int,
        maxCombo: Int,
        elapsedTime: Double,
        progress: Double,
        finishedTrack: Bool,
        winMode: PKWinMode,
        isWinner: Bool
    ) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Circle().fill(tint).frame(width: 8, height: 8)
                if let titleKey {
                    Text(titleKey)
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(tint)
                        .lineLimit(1)
                } else if let titleText {
                    Text(titleText)
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(tint)
                        .lineLimit(1)
                }
                Spacer(minLength: 2)
                if isWinner {
                    Image(systemName: "crown.fill")
                        .font(.system(size: 11))
                        .foregroundStyle(palette.accentGold)
                }
            }

            if winMode == .driftScore30s {
                Text(score.formatted(.number.grouping(.automatic)))
                    .font(.system(size: 22, weight: .black, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(.white)
                Text("MAX ×\(maxCombo)")
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.65))
            } else {
                Text(finishedTrack ? String(format: "%.2fs", elapsedTime) : "\(Int((progress * 100.0).rounded()))%")
                    .font(.system(size: 22, weight: .black, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(.white)
                Text(finishedTrack ? "FINISH" : "DNF")
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundStyle(finishedTrack ? palette.accentGreen : palette.accentGold)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(isWinner ? palette.accentGold.opacity(0.65) : Color.white.opacity(0.14), lineWidth: 1)
        )
    }
}
