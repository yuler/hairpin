import HairpinKit
import SwiftUI

// MARK: - PK Track & Mode Display Helpers

/// Concise display name for PK track slots (`每日山道 #1217`, `S1`, `L3`).
func pkSlotDisplayName(_ slot: TrackSlot) -> String {
    switch slot {
    case .daily(let seed):
        return "\(String(localized: "pk_stage_daily")) \(seed.shortTag)"
    case .curated(let stage):
        return stage.badgeTag
    case .campaign(let num):
        return "L\(num)"
    }
}

/// Full readable title for hero cards and picker rows (`每日山道 #1217`, `S1 · 宽道热身`, `L3 · 关卡 3`).
func pkSlotFullTitle(_ slot: TrackSlot) -> String {
    switch slot {
    case .daily(let seed):
        return "\(String(localized: "pk_stage_daily")) \(seed.shortTag)"
    case .curated(let stage):
        let name = String(localized: String.LocalizationValue(stage.titleKey))
        return "\(stage.badgeTag) · \(name)"
    case .campaign(let num):
        return String(localized: "pk_level_title \(num)")
    }
}

/// Short badge text inside picker rows (`今日`, `S1`–`S4`, `L1`–`L10`).
func pkSlotBadgeTag(_ slot: TrackSlot) -> String {
    switch slot {
    case .daily:
        return String(localized: "pk_badge_today")
    case .curated(let stage):
        return stage.badgeTag
    case .campaign(let num):
        return "L\(num)"
    }
}

/// Descriptive subtitle for track cards (lane stages, rhythm, or finish rule).
func pkSlotSubtitle(_ slot: TrackSlot) -> String {
    switch slot {
    case .daily:
        return String(localized: "pk_stage_daily_desc")
    case .curated(let stage):
        switch stage {
        case .warmupFlow: return String(localized: "pk_stage_s1_desc")
        case .classicTouge: return String(localized: "pk_stage_s2_desc")
        case .hairpinRush: return String(localized: "pk_stage_s3_desc")
        case .razorGorge: return String(localized: "pk_stage_s4_desc")
        case .mistRidge: return String(localized: "pk_stage_s5_desc")
        case .gravelPass: return String(localized: "pk_stage_s6_desc")
        case .twinSwitchback: return String(localized: "pk_stage_s7_desc")
        case .frostCrest: return String(localized: "pk_stage_s8_desc")
        case .midnightAbyss: return String(localized: "pk_stage_s9_desc")
        }
    case .campaign(let num):
        let level = CampaignCatalog.level(num)
        let target = String(format: "%.1fs", level.starThresholds.threeStar)
        return String(localized: "pk_stage_level_desc \(target)")
    }
}

/// Compact map legend tag (corner count or 3-star target pace).
func pkSlotMapTag(_ slot: TrackSlot) -> String {
    switch slot {
    case .daily:
        return String(localized: "pk_map_corners \(TrackProfile.dailyStandard.cornerCount)")
    case .curated(let stage):
        return String(localized: "pk_map_corners \(stage.profile.cornerCount)")
    case .campaign(let num):
        let target = String(format: "%.1fs", CampaignCatalog.level(num).starThresholds.threeStar)
        return "3★ \(target)"
    }
}

// MARK: - Miniature Track Silhouette Preview

struct PKMiniTrackPreview: View {
    let slot: TrackSlot
    let accentColor: Color
    let isDark: Bool
    let palette: CompanionPalette

    private var miniPoints: [Vec2] {
        slot.generateTrack(durationSeconds: RunEngine.runDuration).normalizedMiniPoints(count: 64)
    }

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            Canvas { context, size in
                let pts = miniPoints
                guard pts.count >= 2 else { return }

                let padX: CGFloat = 14
                let padY: CGFloat = 12
                let drawW = max(12, size.width - padX * 2)
                let drawH = max(12, size.height - padY * 2)

                func mapPoint(_ p: Vec2) -> CGPoint {
                    CGPoint(
                        x: padX + CGFloat(p.x) * drawW,
                        y: padY + CGFloat(p.y) * drawH
                    )
                }

                var path = Path()
                path.move(to: mapPoint(pts[0]))
                for pt in pts.dropFirst() {
                    path.addLine(to: mapPoint(pt))
                }

                context.stroke(
                    path,
                    with: .color(isDark ? Color.white.opacity(0.20) : Color.black.opacity(0.13)),
                    style: StrokeStyle(lineWidth: 9, lineCap: .round, lineJoin: .round)
                )
                context.stroke(
                    path,
                    with: .color(accentColor),
                    style: StrokeStyle(lineWidth: 2.4, lineCap: .round, lineJoin: .round)
                )

                let start = mapPoint(pts[0])
                let end = mapPoint(pts[pts.count - 1])
                let r: CGFloat = 3.6
                context.fill(
                    Path(ellipseIn: CGRect(x: start.x - r, y: start.y - r, width: r * 2, height: r * 2)),
                    with: .color(palette.accentGreen)
                )
                context.fill(
                    Path(ellipseIn: CGRect(x: end.x - r, y: end.y - r, width: r * 2, height: r * 2)),
                    with: .color(palette.accentRed)
                )
            }
            .frame(height: 78)

            HStack(spacing: 7) {
                HStack(spacing: 3) {
                    Circle().fill(palette.accentGreen).frame(width: 6, height: 6)
                    Text("pk_map_start")
                }
                HStack(spacing: 3) {
                    Circle().fill(palette.accentRed).frame(width: 6, height: 6)
                    Text("pk_map_finish")
                }
                Text(pkSlotMapTag(slot))
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
            }
            .font(.system(size: 10, weight: .bold, design: .rounded))
            .foregroundStyle(palette.secondaryText)
            .padding(.trailing, 9)
            .padding(.bottom, 6)
        }
        .background(
            isDark ? Color.white.opacity(0.05) : Color.black.opacity(0.04),
            in: RoundedRectangle(cornerRadius: 15, style: .continuous)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 15, style: .continuous)
                .stroke(isDark ? Color.white.opacity(0.10) : Color.black.opacity(0.08), lineWidth: 1)
        )
    }
}

// MARK: - Enlarged Mode & Track Entry / Summary Card

struct PKStageSummaryCard: View {
    let winMode: PKWinMode
    let stageSlot: TrackSlot
    let isLocked: Bool
    let isDark: Bool
    let palette: CompanionPalette
    var onTapChange: (() -> Void)? = nil

    private var isTimeTrial: Bool { winMode == .timeTrial }
    private var accent: Color { isTimeTrial ? palette.accentGold : palette.accentCyan }

    var body: some View {
        let content = PhoneGlassCard(
            isDark: isDark,
            cornerRadius: 22,
            accentStroke: isLocked ? nil : accent.opacity(0.48),
            padding: 15
        ) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    HStack(spacing: 5) {
                        Image(systemName: isTimeTrial ? "flag.checkered" : "flame.fill")
                            .font(.system(size: 11, weight: .bold))
                        Text(isTimeTrial ? "pk_mode_time_trial_short" : "pk_mode_drift_30s_short")
                            .font(.system(size: 11.5, weight: .heavy, design: .rounded))
                    }
                    .foregroundStyle(accent)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4.5)
                    .background(accent.opacity(0.18), in: Capsule())
                    .overlay(Capsule().stroke(accent.opacity(0.48), lineWidth: 1))

                    Spacer(minLength: 6)

                    if isLocked {
                        HStack(spacing: 4) {
                            Image(systemName: "lock.fill")
                                .font(.system(size: 10, weight: .bold))
                            Text("pk_host_locked_tag")
                                .font(.system(size: 11, weight: .bold, design: .rounded))
                        }
                        .foregroundStyle(palette.secondaryText)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(
                            isDark ? Color.white.opacity(0.08) : Color.black.opacity(0.06),
                            in: Capsule()
                        )
                    } else {
                        Text("1v1 · \(String(localized: "pk_collision_tag"))")
                            .font(.system(size: 11.5, weight: .bold, design: .rounded))
                            .foregroundStyle(palette.secondaryText)
                    }
                }

                PKMiniTrackPreview(
                    slot: stageSlot,
                    accentColor: accent,
                    isDark: isDark,
                    palette: palette
                )

                HStack(alignment: .center, spacing: 12) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(pkSlotFullTitle(stageSlot))
                            .font(.system(size: 19, weight: .black, design: .rounded))
                            .foregroundStyle(palette.primaryText)
                            .lineLimit(1)

                        Text(isLocked
                            ? "\(String(localized: "pk_same_seed_tag")) · \(pkSlotSubtitle(stageSlot))"
                            : pkSlotSubtitle(stageSlot))
                            .font(.system(size: 12.5, weight: .semibold, design: .rounded))
                            .foregroundStyle(palette.secondaryText)
                            .lineLimit(1)
                    }

                    Spacer(minLength: 6)

                    if !isLocked {
                        HStack(spacing: 3) {
                            Text("pk_change_stage_cta")
                                .font(.system(size: 13, weight: .black, design: .rounded))
                            Image(systemName: "chevron.right")
                                .font(.system(size: 11.5, weight: .black))
                        }
                        .foregroundStyle(isTimeTrial ? Color.black : (isDark ? Color.black : Color.white))
                        .padding(.horizontal, 13)
                        .frame(height: 36)
                        .background(accent, in: Capsule())
                        .shadow(color: accent.opacity(0.32), radius: 8, y: 3)
                    }
                }
            }
        }

        if let onTapChange, !isLocked {
            Button(action: onTapChange) {
                content
            }
            .buttonStyle(.plain)
        } else {
            content
        }
    }
}
