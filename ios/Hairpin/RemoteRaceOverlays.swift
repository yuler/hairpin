import HairpinKit
import SwiftUI

/// Lobby, Pause/Disconnect overlay, and Result views for iPhone Remote Control sessions.
struct RemoteLobbyView: View {
    let slot: TrackSlot
    let track: DailyTouge
    let palette: CompanionPalette
    let isReachable: Bool
    let isWatchReady: Bool
    let onExit: () -> Void
    let onStartRemote: () -> Void
    let onStartDebug: () -> Void

    var body: some View {
        VStack(spacing: 18) {
            HStack {
                Button(action: onExit) {
                    HStack(spacing: 4) {
                        Image(systemName: "chevron.left")
                        Text("remote_back")
                    }
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundStyle(palette.primaryText)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(palette.cardBg, in: Capsule())
                }
                .buttonStyle(.plain)

                Spacer()

                HStack(spacing: 6) {
                    Circle()
                        .fill(isReachable ? palette.accentGreen : palette.accentGold)
                        .frame(width: 8, height: 8)
                    Text(isReachable
                         ? (isWatchReady ? "remote_watch_ready" : "remote_watch_connected")
                         : "remote_watch_waiting")
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(isReachable ? palette.accentGreen : palette.accentGold)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(palette.cardBg, in: Capsule())
            }

            VStack(spacing: 4) {
                Text(slot.shortTag)
                    .font(.system(size: 13, weight: .bold, design: .monospaced))
                    .foregroundStyle(palette.accentCyan)
                Text("remote_lobby_title")
                    .font(.system(size: 24, weight: .heavy, design: .rounded))
                    .foregroundStyle(palette.primaryText)
                Text("remote_lobby_subtitle")
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundStyle(palette.secondaryText)
            }

            VStack(spacing: 14) {
                Canvas { context, size in
                    let pts = track.normalizedMiniPoints(count: 64)
                    guard pts.count >= 2 else { return }
                    let pad: CGFloat = 20
                    let w = max(10, size.width - pad * 2)
                    let h = max(10, size.height - pad * 2)
                    var path = Path()
                    path.move(to: CGPoint(x: pad + CGFloat(pts[0].x) * w, y: pad + CGFloat(pts[0].y) * h))
                    for p in pts.dropFirst() {
                        path.addLine(to: CGPoint(x: pad + CGFloat(p.x) * w, y: pad + CGFloat(p.y) * h))
                    }
                    context.stroke(path, with: .color(Color.white.opacity(0.18)), style: StrokeStyle(lineWidth: 14, lineCap: .round, lineJoin: .round))
                    context.stroke(path, with: .color(palette.accentGold), style: StrokeStyle(lineWidth: 3.5, lineCap: .round, lineJoin: .round))
                }
                .frame(height: 170)

                Text("remote_controls_hint")
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(Color.white.opacity(0.75))
                    .multilineTextAlignment(.center)
            }
            .padding(18)
            .frame(maxWidth: .infinity)
            .background(Color(red: 10 / 255, green: 10 / 255, blue: 14 / 255), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(palette.cardStroke, lineWidth: 1)
            )

            Spacer()

            Button(action: onStartRemote) {
                Text("remote_start_cta")
                    .font(.system(size: 16, weight: .heavy, design: .rounded))
                    .foregroundStyle(Color.black)
                    .frame(maxWidth: .infinity)
                    .frame(height: 52)
                    .background(palette.accentGold, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
            .buttonStyle(.plain)
            .disabled(!isReachable)
            .opacity(isReachable ? 1.0 : 0.45)

            #if DEBUG
            Button(action: onStartDebug) {
                Text("remote_debug_start_cta")
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(palette.accentCyan)
                    .frame(maxWidth: .infinity)
                    .frame(height: 42)
                    .background(palette.accentCyan.opacity(0.14), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
            .buttonStyle(.plain)
            #endif
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 14)
    }
}

struct RemotePausedOverlay: View {
    let palette: CompanionPalette
    let isDisconnectedPause: Bool
    let onResume: () -> Void
    let onDebugContinue: () -> Void
    let onRestart: () -> Void
    let onExit: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.76).ignoresSafeArea()
            VStack(spacing: 14) {
                if isDisconnectedPause {
                    Text("remote_disconnected_badge")
                        .font(.system(size: 12, weight: .heavy, design: .rounded))
                        .foregroundStyle(palette.accentRed)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(palette.accentRed.opacity(0.2), in: Capsule())
                }

                Text(isDisconnectedPause ? "remote_disconnected_title" : "remote_paused_title")
                    .font(.system(size: 22, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)

                if isDisconnectedPause {
                    Text("remote_disconnected_sub")
                        .font(.system(size: 13, weight: .medium, design: .rounded))
                        .foregroundStyle(.white.opacity(0.75))
                        .multilineTextAlignment(.center)
                }

                Button(action: onResume) {
                    Text("remote_resume")
                        .font(.system(size: 15, weight: .heavy, design: .rounded))
                        .foregroundStyle(.black)
                        .frame(maxWidth: 240)
                        .frame(height: 46)
                        .background(palette.accentCyan, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .buttonStyle(.plain)

                #if DEBUG
                if isDisconnectedPause {
                    Button(action: onDebugContinue) {
                        Text("remote_debug_continue")
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                            .foregroundStyle(palette.accentCyan)
                            .frame(maxWidth: 240)
                            .frame(height: 42)
                            .background(palette.accentCyan.opacity(0.16), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
                #endif

                Button(action: onRestart) {
                    Text("remote_restart")
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .frame(maxWidth: 240)
                        .frame(height: 44)
                        .background(Color.white.opacity(0.14), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .buttonStyle(.plain)

                Button(action: onExit) {
                    Text("remote_exit")
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundStyle(palette.accentRed)
                        .frame(maxWidth: 240)
                        .frame(height: 44)
                        .background(palette.accentRed.opacity(0.16), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .buttonStyle(.plain)
            }
            .padding(24)
        }
    }
}

struct RemoteResultView: View {
    let palette: CompanionPalette
    let summary: RunSummary?
    let isNewRemoteBest: Bool
    let onExit: () -> Void
    let onPlayAgain: () -> Void

    var body: some View {
        VStack(spacing: 18) {
            HStack {
                Button(action: onExit) {
                    HStack(spacing: 4) {
                        Image(systemName: "chevron.left")
                        Text("remote_back")
                    }
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundStyle(palette.primaryText)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(palette.cardBg, in: Capsule())
                }
                .buttonStyle(.plain)

                Spacer()

                if isNewRemoteBest {
                    Text("remote_new_best")
                        .font(.system(size: 12, weight: .heavy, design: .rounded))
                        .foregroundStyle(palette.accentGold)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(palette.accentGold.opacity(0.18), in: Capsule())
                }
            }

            if let summary {
                VStack(spacing: 4) {
                    Text(summary.score.formatted(.number.grouping(.automatic)))
                        .font(.system(size: 46, weight: .black, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(palette.accentGold)
                    Text("remote_score_isolated_note")
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundStyle(palette.secondaryText)
                }

                HStack(spacing: 12) {
                    statBox(value: "x\(summary.maxCombo)", labelKey: "remote_stat_combo", tint: palette.accentGold)
                    statBox(value: "\(summary.nitroCount)", labelKey: "remote_stat_nitro", tint: palette.accentCyan)
                    statBox(value: "\(summary.maxSlipDegrees)°", labelKey: "remote_stat_slip", tint: palette.accentGreen)
                }
            }

            Spacer()

            Button(action: onPlayAgain) {
                Text("remote_play_again")
                    .font(.system(size: 16, weight: .heavy, design: .rounded))
                    .foregroundStyle(.black)
                    .frame(maxWidth: .infinity)
                    .frame(height: 52)
                    .background(palette.accentCyan, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 14)
    }

    private func statBox(value: String, labelKey: LocalizedStringKey, tint: Color) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.system(size: 20, weight: .heavy, design: .monospaced))
                .foregroundStyle(tint)
            Text(labelKey)
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .foregroundStyle(palette.secondaryText)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .background(palette.cardBg, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(palette.cardStroke, lineWidth: 1))
    }
}
