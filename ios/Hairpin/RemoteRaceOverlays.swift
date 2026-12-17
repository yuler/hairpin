import HairpinKit
import SwiftUI

/// Landscape Watch Remote lobby, Liquid Glass Pause & Disconnect overlay (with Touch/Tilt quick-switch),
/// and Landscape Result overlay for the unified race screen.
struct RemoteLobbyView: View {
    let slot: TrackSlot
    let track: DailyTouge
    let palette: CompanionPalette
    let isReachable: Bool
    let isWatchReady: Bool
    let onExit: () -> Void
    let onStartRemote: () -> Void
    let onStartPhoneTouch: () -> Void

    var body: some View {
        VStack(spacing: 12) {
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
                    Text(
                        isReachable
                            ? (isWatchReady ? "remote_watch_ready_short" : "remote_watch_connected_short")
                            : "remote_watch_waiting_short"
                    )
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundStyle(isReachable ? palette.accentGreen : palette.accentGold)
                }
            }

            HStack(spacing: 16) {
                Canvas { context, size in
                    let pts = track.normalizedMiniPoints(count: 64)
                    guard pts.count >= 2 else { return }
                    let pad: CGFloat = 18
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
                .padding(14)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color(red: 8 / 255, green: 8 / 255, blue: 12 / 255), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(palette.cardStroke, lineWidth: 1))

                VStack(spacing: 12) {
                    Spacer()

                    Text("remote_controls_hint")
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundStyle(palette.secondaryText)
                        .multilineTextAlignment(.center)

                    Button(action: onStartRemote) {
                        Text("remote_start_cta")
                            .font(.system(size: 15, weight: .heavy, design: .rounded))
                            .foregroundStyle(Color.black)
                            .frame(maxWidth: .infinity)
                            .frame(height: 46)
                            .background(palette.accentGold, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .disabled(!isReachable)
                    .opacity(isReachable ? 1.0 : 0.45)

                    Button(action: onStartPhoneTouch) {
                        HStack(spacing: 6) {
                            Image(systemName: "hand.tap.fill")
                                .font(.system(size: 13, weight: .bold))
                            Text("remote_switch_to_touch_start")
                                .font(.system(size: 13, weight: .bold, design: .rounded))
                        }
                        .foregroundStyle(palette.accentCyan)
                        .frame(maxWidth: .infinity)
                        .frame(height: 40)
                        .background(palette.accentCyan.opacity(0.14), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                    .buttonStyle(.plain)

                    Spacer()
                }
                .frame(width: 240)
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
    }
}

/// Landscape 3-2-1 countdown overlay with automatic Tilt `(0, 0)` neutral calibration indicator.
struct RaceCountdownOverlay: View {
    let countdownValue: Int
    let inputSource: InputSource
    let palette: CompanionPalette

    var body: some View {
        ZStack {
            Color.black.opacity(0.42).ignoresSafeArea()

            HStack(spacing: 36) {
                if inputSource == .phoneTilt {
                    VStack(spacing: 8) {
                        ZStack {
                            Circle()
                                .fill(Color.white.opacity(0.08))
                                .frame(width: 52, height: 52)
                                .overlay(Circle().stroke(Color.white.opacity(0.24), lineWidth: 1.2))
                            Image(systemName: "gyroscope")
                                .font(.system(size: 24, weight: .semibold))
                                .foregroundStyle(palette.accentGreen)
                        }
                        Text("race_tilt_hold_posture")
                            .font(.system(size: 15, weight: .heavy, design: .rounded))
                            .foregroundStyle(.white)
                        Text("race_tilt_neutral_locked")
                            .font(.system(size: 12, weight: .semibold, design: .rounded))
                            .foregroundStyle(.white.opacity(0.75))
                    }
                }

                VStack(spacing: 6) {
                    Text("\(countdownValue)")
                        .font(.system(size: 84, weight: .black, design: .monospaced))
                        .foregroundStyle(palette.accentGold)
                    if inputSource != .phoneTilt {
                        Text(inputSource == .watchRemote ? "remote_countdown_hint" : "race_ready_badge")
                            .font(.system(size: 14, weight: .bold, design: .rounded))
                            .foregroundStyle(.white.opacity(0.9))
                    }
                }
            }
        }
        .allowsHitTesting(false)
    }
}

/// Pure-icon Liquid Glass Pause & Disconnect overlay with bottom `触屏 / 重力` quick-switch capsule.
struct RemotePausedOverlay: View {
    let palette: CompanionPalette
    let inputSource: InputSource
    let isDisconnectedPause: Bool
    let onResume: () -> Void
    let onSwitchToPhoneMode: (PhoneControlMode) -> Void
    let onFallbackToTouch: () -> Void
    let onRestart: () -> Void
    let onExit: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.74).ignoresSafeArea()

            VStack(spacing: 18) {
                if isDisconnectedPause {
                    // Prototype 04 Row 05 `disconnected`: single horizontal row with pure-icon glass circles
                    HStack(spacing: 24) {
                        HStack(spacing: 12) {
                            ZStack {
                                Circle()
                                    .fill(palette.accentRed.opacity(0.16))
                                    .frame(width: 48, height: 48)
                                    .overlay(Circle().stroke(palette.accentRed.opacity(0.75), lineWidth: 1.4))
                                Image(systemName: "applewatch.slash")
                                    .font(.system(size: 20, weight: .semibold))
                                    .foregroundStyle(palette.accentRed)
                            }
                            Text("remote_disconnected_short")
                                .font(.system(size: 16, weight: .heavy, design: .rounded))
                                .foregroundStyle(.white)
                        }

                        PhoneGlassActionIconButton(
                            systemName: "hand.tap.fill",
                            iconSize: 22,
                            diameter: 58,
                            style: .primary(tint: palette.accentCyan, iconColor: palette.accentCyan),
                            accessibilityKey: "remote_fallback_touch_cta",
                            action: onFallbackToTouch
                        )

                        PhoneGlassActionIconButton(
                            systemName: "xmark",
                            iconSize: 20,
                            diameter: 54,
                            style: .glass(tint: palette.accentRed, iconColor: palette.accentRed),
                            accessibilityKey: "remote_exit",
                            action: onExit
                        )
                    }
                } else {
                    // Prototype 04 Row 05 `paused`: pure icons only (no title)
                    HStack(spacing: 32) {
                        PhoneGlassActionIconButton(
                            systemName: "xmark",
                            iconSize: 22,
                            diameter: 58,
                            style: .glass(tint: palette.accentRed, iconColor: palette.accentRed),
                            accessibilityKey: "remote_exit",
                            action: onExit
                        )

                        PhoneGlassActionIconButton(
                            systemName: "play",
                            iconSize: 28,
                            diameter: 74,
                            style: .primary(tint: palette.accentGold, iconColor: palette.accentGold),
                            accessibilityKey: "remote_resume",
                            action: onResume
                        )

                        PhoneGlassActionIconButton(
                            systemName: "arrow.counterclockwise",
                            iconSize: 22,
                            diameter: 58,
                            style: .glass(tint: nil, iconColor: .white),
                            accessibilityKey: "remote_restart",
                            action: onRestart
                        )
                    }
                }
            }

            if !isDisconnectedPause && inputSource.isPhoneNative {
                VStack {
                    Spacer()
                    phoneModeSwitchChips
                        .padding(.bottom, 22)
                }
            }
        }
    }

    private var phoneModeSwitchChips: some View {
        HStack(spacing: 10) {
            modeChip(
                mode: .touch,
                titleKey: "phone_mode_touch_short",
                icon: "hand.tap.fill",
                isActive: inputSource == .phoneTouch
            )
            modeChip(
                mode: .tilt,
                titleKey: "phone_mode_tilt_short",
                icon: "gyroscope",
                isActive: inputSource == .phoneTilt
            )
        }
    }

    private func modeChip(mode: PhoneControlMode, titleKey: LocalizedStringKey, icon: String, isActive: Bool) -> some View {
        let tint = mode == .tilt ? palette.accentGold : palette.accentCyan
        return Button {
            onSwitchToPhoneMode(mode)
        } label: {
            HStack(spacing: 5) {
                Image(systemName: icon)
                    .font(.system(size: 12, weight: .bold))
                Text(titleKey)
                    .font(.system(size: 12.5, weight: .bold, design: .rounded))
            }
            .foregroundStyle(isActive ? tint : .white.opacity(0.76))
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(isActive ? tint.opacity(0.16) : Color.white.opacity(0.08), in: Capsule())
            .overlay(Capsule().stroke(isActive ? tint.opacity(0.75) : Color.white.opacity(0.22), lineWidth: 1.1))
        }
        .buttonStyle(.plain)
    }
}

/// Landscape-first Result screen displaying score/time, stars, stats, and active `InputSource` badge.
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
        ZStack {
            Color.black.opacity(0.68).ignoresSafeArea()

            HStack(alignment: .center, spacing: 28) {
                if let summary {
                    VStack(alignment: .leading, spacing: 10) {
                        if isNewRemoteBest {
                            HStack(spacing: 5) {
                                Text("🏆")
                                    .font(.system(size: 12))
                                Text("remote_new_best_short")
                                    .font(.system(size: 12, weight: .heavy, design: .rounded))
                                    .foregroundStyle(palette.accentGold)
                            }
                            .padding(.horizontal, 11)
                            .padding(.vertical, 5)
                            .background(palette.accentGold.opacity(0.18), in: Capsule())
                            .overlay(Capsule().stroke(palette.accentGold.opacity(0.65), lineWidth: 1))
                        }

                        if summary.runMode == .timeTrial {
                            HStack(alignment: .firstTextBaseline, spacing: 14) {
                                Text(String(format: "%.2fs", summary.elapsedTime))
                                    .font(.system(size: 48, weight: .black, design: .monospaced))
                                    .monospacedDigit()
                                    .foregroundStyle(.white)

                                HStack(spacing: 5) {
                                    ForEach(1...3, id: \.self) { idx in
                                        Image(systemName: idx <= summary.starsEarned ? "star.fill" : "star")
                                            .font(.system(size: 20, weight: .bold))
                                            .foregroundStyle(idx <= summary.starsEarned ? palette.accentGold : .white.opacity(0.32))
                                    }
                                }
                            }
                        } else {
                            Text(summary.score.formatted(.number.grouping(.automatic)))
                                .font(.system(size: 52, weight: .black, design: .monospaced))
                                .monospacedDigit()
                                .foregroundStyle(.white)
                        }

                        // Compact Prototype 04 summary line: 最高 ×5 · 擦弯心 9 · 连漂 4 · 撞墙 1
                        Text(summaryMetricsLine(for: summary))
                            .font(.system(size: 13.5, weight: .semibold, design: .rounded))
                            .foregroundStyle(.white.opacity(0.82))

                        HStack(spacing: 8) {
                            sourceBadge(summary.inputSource)
                            Text("result_source_tagged_note")
                                .font(.system(size: 11.5, weight: .medium, design: .rounded))
                                .foregroundStyle(.white.opacity(0.55))
                        }
                        .padding(.top, 2)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }

                // Right column: stacked pure-icon Liquid Glass circles (Prototype 04 Row 05)
                VStack(spacing: 14) {
                    if let onNextLevel, summary?.runMode == .timeTrial {
                        PhoneGlassActionIconButton(
                            systemName: "play.fill",
                            iconSize: 22,
                            diameter: 60,
                            style: .primary(tint: palette.accentGreen, iconColor: palette.accentGreen),
                            accessibilityKey: "campaign_next_level",
                            action: onNextLevel
                        )
                    }

                    PhoneGlassActionIconButton(
                        systemName: "arrow.counterclockwise",
                        iconSize: 22,
                        diameter: 62,
                        style: .primary(tint: palette.accentGold, iconColor: palette.accentGold),
                        accessibilityKey: "remote_play_again",
                        action: onPlayAgain
                    )

                    PhoneGlassActionIconButton(
                        systemName: "chevron.left",
                        iconSize: 20,
                        diameter: 54,
                        style: .glass(tint: nil, iconColor: .white),
                        accessibilityKey: "remote_back",
                        action: onExit
                    )
                }
            }
            .padding(.horizontal, 36)
            .padding(.vertical, 20)
        }
    }

    private func summaryMetricsLine(for summary: RunSummary) -> String {
        let comboStr = "\(String(localized: "result_metric_max_combo")) ×\(summary.maxCombo)"
        let apexStr = "\(String(localized: "result_metric_apex")) \(summary.apexCount)"
        let chainStr = "\(String(localized: "result_metric_chain")) \(summary.driftChainCount)"
        let wallStr = "\(String(localized: "result_metric_wall")) \(summary.wallHitCount)"
        return "\(comboStr) · \(apexStr) · \(chainStr) · \(wallStr)"
    }

    private func sourceBadge(_ source: InputSource) -> some View {
        PhoneGlassCapsule(forceDarkSurface: true) {
            Image(systemName: source.iconName)
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(source == .phoneTilt ? palette.accentGold : palette.accentCyan)
            Text(source.badgeTitleKey)
                .font(.system(size: 11.5, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
        }
    }
}
