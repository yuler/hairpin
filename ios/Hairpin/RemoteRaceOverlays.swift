import HairpinKit
import SwiftUI

/// Lobby, Pure-Icon Liquid Glass Pause/Disconnect overlay, and Result views for iPhone Remote Control.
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
            // iOS 26 Liquid Glass Navigation Bar
            HStack {
                PhoneGlassCircleButton(
                    systemName: "chevron.left",
                    iconSize: 15,
                    diameter: 36,
                    accessibilityKey: "remote_back",
                    action: onExit
                )

                Spacer()

                Text(slot.shortTag)
                    .font(.system(size: 15, weight: .heavy, design: .rounded))
                    .foregroundStyle(palette.primaryText)

                Spacer()

                PhoneGlassCapsule {
                    Circle()
                        .fill(isReachable ? palette.accentGreen : palette.accentGold)
                        .frame(width: 7, height: 7)
                    Text(isReachable
                         ? (isWatchReady ? "remote_watch_ready_short" : "remote_watch_connected_short")
                         : "remote_watch_waiting_short")
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundStyle(isReachable ? palette.accentGreen : palette.accentGold)
                }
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
                .frame(maxHeight: .infinity)

                Text("remote_controls_hint")
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(Color.white.opacity(0.75))
                    .multilineTextAlignment(.center)
            }
            .padding(18)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color(red: 8 / 255, green: 8 / 255, blue: 12 / 255), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(palette.cardStroke, lineWidth: 1))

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
                    .frame(height: 40)
                    .background(palette.accentCyan.opacity(0.14), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
            .buttonStyle(.plain)
            #endif
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }
}

/// Pure-icon Liquid Glass Pause & Disconnect overlay aligned 1:1 with Watch `01-mvp` & `03-remote-control` B04a/b.
struct RemotePausedOverlay: View {
    let palette: CompanionPalette
    let isDisconnectedPause: Bool
    let onResume: () -> Void
    let onDebugContinue: () -> Void
    let onRestart: () -> Void
    let onExit: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.74).ignoresSafeArea()

            VStack(spacing: 20) {
                if isDisconnectedPause {
                    Image(systemName: "applewatch.slash")
                        .font(.system(size: 40, weight: .semibold))
                        .foregroundStyle(palette.accentRed)

                    Text("remote_disconnected_short")
                        .font(.system(size: 18, weight: .heavy, design: .rounded))
                        .foregroundStyle(palette.accentRed)

                    HStack(spacing: 28) {
                        PhoneGlassActionIconButton(
                            systemName: "arrow.counterclockwise",
                            iconSize: 22,
                            diameter: 56,
                            style: .glass(tint: nil, iconColor: .white),
                            accessibilityKey: "remote_restart",
                            action: onRestart
                        )

                        PhoneGlassActionIconButton(
                            systemName: "xmark",
                            iconSize: 22,
                            diameter: 56,
                            style: .glass(tint: palette.accentRed, iconColor: palette.accentRed),
                            accessibilityKey: "remote_exit",
                            action: onExit
                        )
                    }
                    .padding(.top, 4)
                } else {
                    Text("remote_paused_title")
                        .font(.system(size: 20, weight: .heavy, design: .rounded))
                        .foregroundStyle(.white)

                    PhoneGlassActionIconButton(
                        systemName: "play",
                        iconSize: 28,
                        diameter: 72,
                        style: .primary(tint: palette.accentGold, iconColor: palette.accentGold),
                        accessibilityKey: "remote_resume",
                        action: onResume
                    )

                    HStack(spacing: 28) {
                        PhoneGlassActionIconButton(
                            systemName: "arrow.counterclockwise",
                            iconSize: 22,
                            diameter: 56,
                            style: .glass(tint: nil, iconColor: .white),
                            accessibilityKey: "remote_restart",
                            action: onRestart
                        )

                        PhoneGlassActionIconButton(
                            systemName: "xmark",
                            iconSize: 22,
                            diameter: 56,
                            style: .glass(tint: palette.accentRed, iconColor: palette.accentRed),
                            accessibilityKey: "remote_exit",
                            action: onExit
                        )
                    }
                }
            }

            #if DEBUG
            if isDisconnectedPause {
                VStack {
                    Spacer()
                    HStack {
                        Spacer()
                        PhoneGlassCircleButton(
                            systemName: "gamecontroller",
                            iconSize: 16,
                            diameter: 42,
                            tint: palette.accentCyan,
                            forceDarkSurface: true,
                            accessibilityKey: "remote_debug_continue",
                            action: onDebugContinue
                        )
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 26)
            }
            #endif
        }
    }
}

struct RemoteResultView: View {
    let palette: CompanionPalette
    let summary: RunSummary?
    let isNewRemoteBest: Bool
    let onExit: () -> Void
    let onNextLevel: (() -> Void)?
    let onPlayAgain: () -> Void

    init(
        palette: CompanionPalette,
        summary: RunSummary?,
        isNewRemoteBest: Bool,
        onExit: @escaping () -> Void,
        onNextLevel: (() -> Void)? = nil,
        onPlayAgain: @escaping () -> Void
    ) {
        self.palette = palette
        self.summary = summary
        self.isNewRemoteBest = isNewRemoteBest
        self.onExit = onExit
        self.onNextLevel = onNextLevel
        self.onPlayAgain = onPlayAgain
    }

    var body: some View {
        VStack(spacing: 18) {
            HStack {
                PhoneGlassCircleButton(
                    systemName: "chevron.left",
                    iconSize: 15,
                    diameter: 36,
                    accessibilityKey: "remote_back",
                    action: onExit
                )

                Spacer()

                Text("remote_result_nav_title")
                    .font(.system(size: 15, weight: .heavy, design: .rounded))
                    .foregroundStyle(palette.primaryText)

                Spacer()

                if isNewRemoteBest {
                    PhoneGlassCapsule {
                        Text("remote_new_best_short")
                            .font(.system(size: 11, weight: .heavy, design: .rounded))
                            .foregroundStyle(palette.accentGold)
                    }
                } else {
                    Color.clear.frame(width: 36, height: 36)
                }
            }

            if let summary {
                if summary.runMode == .timeTrial {
                    VStack(spacing: 8) {
                        Text(String(format: "%.2fs", summary.elapsedTime))
                            .font(.system(size: 46, weight: .black, design: .monospaced))
                            .monospacedDigit()
                            .foregroundStyle(palette.accentGold)

                        HStack(spacing: 8) {
                            ForEach(1...3, id: \.self) { idx in
                                Image(systemName: idx <= summary.starsEarned ? "star.fill" : "star")
                                    .font(.system(size: 22, weight: .bold))
                                    .foregroundStyle(idx <= summary.starsEarned ? palette.accentGold : palette.secondaryText.opacity(0.4))
                            }
                        }
                    }
                } else {
                    VStack(spacing: 4) {
                        Text(summary.score.formatted(.number.grouping(.automatic)))
                            .font(.system(size: 46, weight: .black, design: .monospaced))
                            .monospacedDigit()
                            .foregroundStyle(palette.accentGold)
                        Text("remote_score_isolated_note")
                            .font(.system(size: 12, weight: .medium, design: .rounded))
                            .foregroundStyle(palette.secondaryText)
                    }
                }

                HStack(spacing: 12) {
                    statBox(value: "x\(summary.maxCombo)", labelKey: "remote_stat_combo", tint: palette.accentGold)
                    statBox(value: "\(summary.nitroCount)", labelKey: "remote_stat_nitro", tint: palette.accentCyan)
                    statBox(value: "\(summary.maxSlipDegrees)°", labelKey: "remote_stat_slip", tint: palette.accentGreen)
                }
            }

            Spacer()

            VStack(spacing: 10) {
                if let onNextLevel, summary?.runMode == .timeTrial {
                    Button(action: onNextLevel) {
                        Text("campaign_next_level")
                            .font(.system(size: 16, weight: .heavy, design: .rounded))
                            .foregroundStyle(.black)
                            .frame(maxWidth: .infinity)
                            .frame(height: 52)
                            .background(palette.accentGold, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }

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
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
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
