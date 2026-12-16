import HairpinKit
import SwiftUI

enum WatchHomePage: Hashable {
    case daily
    case settings
}

struct HomeView: View {
    @Environment(\.hpTheme) private var palette

    let dailySlot: TrackSlot
    let dailyTrack: DailyTouge
    let dailyBestRecord: TrackBestRecord?
    let curatedStageCount: Int
    @Binding var selectedPage: WatchHomePage
    let preferences: HairpinPreferences
    let isPhoneReachable: Bool
    let onStartDaily: () -> Void
    let onSelectLanguage: (AppLanguage) -> Void
    let onSelectMode: (ControlMode) -> Void
    let onOpenOnboarding: () -> Void
    let onOpenCuratedStages: () -> Void
    let onOpenRemoteControl: () -> Void

    @State private var crownSpin: Double = 0
    @State private var didTriggerCrownStart: Bool = false

    private var isOnDailyPage: Bool {
        selectedPage == .daily
    }

    var body: some View {
        TabView(selection: $selectedPage) {
            dailyStageCard
                .tag(WatchHomePage.daily)

            WatchSettingsView(
                preferences: preferences,
                isPhoneReachable: isPhoneReachable,
                curatedStageCount: curatedStageCount,
                onSelectLanguage: onSelectLanguage,
                onSelectMode: onSelectMode,
                onOpenOnboarding: onOpenOnboarding,
                onOpenCuratedStages: onOpenCuratedStages
            )
            .tag(WatchHomePage.settings)
        }
        .tabViewStyle(.page(indexDisplayMode: .automatic))
        .background(palette.background)
        .focusable(isOnDailyPage)
        .digitalCrownRotation(
            $crownSpin,
            from: -100,
            through: 100,
            sensitivity: .medium,
            isContinuous: true,
            isHapticFeedbackEnabled: false
        )
        .onChange(of: crownSpin) { _, newValue in
            guard isOnDailyPage, !didTriggerCrownStart, abs(newValue) >= 0.45 else { return }
            didTriggerCrownStart = true
            WatchHaptics.play(.driftStart)
            onStartDaily()
        }
        .onChange(of: selectedPage) { _, _ in
            crownSpin = 0
            didTriggerCrownStart = false
        }
        .onAppear {
            crownSpin = 0
            didTriggerCrownStart = false
        }
    }

    private var dailyStageCard: some View {
        let mode = preferences.controlMode

        return NavigationStack {
            VStack(spacing: 6) {
                // Compact metadata row below native watchOS top-left title + clock bar
                HStack(spacing: 4) {
                    Text(dailySlot.shortTag)
                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                        .foregroundStyle(palette.dim)

                    Spacer(minLength: 4)

                    Text(dailyBestRecord.map { HPFormat.score($0.bestScore) } ?? "--")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(palette.gold)
                }

                // Borderless mini-track silhouette with golden best trace
                MiniTrackView(
                    track: dailyTrack,
                    trace: dailyBestRecord?.bestTrace,
                    goldHighlight: true,
                    borderless: true
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .contentShape(Rectangle())
                .onTapGesture(perform: onStartDaily)

                // Primary cyan CTA button (mode-aware copy) + compact outlined Liquid Glass Remote Control button
                HStack(spacing: 8) {
                    Button(action: onStartDaily) {
                        Text(mode == .crown ? "start_cta_crown" : "start_cta_roll")
                            .font(.system(size: 12, weight: .heavy, design: .rounded))
                            .foregroundStyle(palette.cyanButtonInk)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                            .frame(maxWidth: .infinity)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 8)
                            .background(palette.cyan, in: Capsule())
                    }
                    .buttonStyle(.plain)

                    Button(action: onOpenRemoteControl) {
                        Image(systemName: "iphone.radiowaves.left.and.right")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(isPhoneReachable ? palette.green : palette.primaryText)
                            .frame(width: 32, height: 32)
                            .modifier(
                                WatchLiquidGlassCircleModifier(
                                    strokeColor: isPhoneReachable ? palette.green : Color.white.opacity(0.32)
                                )
                            )
                            .overlay(
                                Circle()
                                    .stroke(isPhoneReachable ? palette.green : Color.white.opacity(0.32), lineWidth: 1.4)
                                    .allowsHitTesting(false)
                            )
                    }
                    .buttonStyle(.plain)
                    .fixedSize()
                    .accessibilityLabel(Text("remote_open_a11y"))
                }

                // Bottom mode badge + quick mode toggle
                HStack(spacing: 8) {
                    Text(mode == .crown ? "mode_crown_badge" : "mode_roll_badge")
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                        .foregroundStyle(mode == .crown ? palette.cyan : palette.gold)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(
                            (mode == .crown ? palette.cyan : palette.gold).opacity(0.18),
                            in: Capsule()
                        )

                    Button {
                        onSelectMode(mode.toggled)
                    } label: {
                        Text(mode == .crown ? "switch_to_roll" : "switch_to_crown")
                            .font(.system(size: 10, weight: .semibold, design: .rounded))
                            .foregroundStyle(palette.dim)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.top, 1)
            }
            .padding(.horizontal, 12)
            .padding(.top, 2)
            .padding(.bottom, 14)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(palette.background)
            .toolbar {
                WatchTopLeadingTitleToolbar(
                    title: "daily_touge_nav_title",
                    color: palette.primaryText
                )
            }
        }
    }
}
