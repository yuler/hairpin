import Foundation

/// Tracks watchOS Always-On dim / background transitions and touch activity during a run so:
/// - hands-free Wrist Roll streaks show a gentle keep-awake / handbrake nudge before watchOS's 15s default sleep,
/// - accidental dim or backgrounding pauses the simulation cleanly,
/// - waking the watch displays a "Tap to Resume" gate with a short wake-tap guard, and
/// - short dims preserve the player's calibrated neutral wrist roll angle.
public struct ScreenWakePolicy: Sendable, Equatable {
    public let shortDimThreshold: TimeInterval
    public let wakeTapGuardDuration: TimeInterval
    public let keepAwakeNudgeThreshold: TimeInterval

    public private(set) var isDimmedOrBackgrounded: Bool = false
    public private(set) var isAwaitingResumeTap: Bool = false

    private var pausedAt: Date?
    private var pausedFromBackground: Bool = false
    private var wakeGuardUntil: Date = .distantPast
    private var lastTouchActivityAt: Date?

    public init(
        shortDimThreshold: TimeInterval = 15.0,
        wakeTapGuardDuration: TimeInterval = 0.25,
        keepAwakeNudgeThreshold: TimeInterval = 11.0
    ) {
        self.shortDimThreshold = shortDimThreshold
        self.wakeTapGuardDuration = wakeTapGuardDuration
        self.keepAwakeNudgeThreshold = keepAwakeNudgeThreshold
    }

    public var isSimulationPaused: Bool {
        isDimmedOrBackgrounded || isAwaitingResumeTap
    }

    /// Initializes touch activity tracking when a run starts.
    public mutating func markRunStarted(now: Date = Date()) {
        isDimmedOrBackgrounded = false
        isAwaitingResumeTap = false
        pausedAt = nil
        pausedFromBackground = false
        wakeGuardUntil = .distantPast
        lastTouchActivityAt = now
    }

    /// Records a transition into dimmed (Always-On) or non-active/background state.
    public mutating func markPaused(isBackground: Bool, now: Date = Date()) {
        if !isDimmedOrBackgrounded {
            isDimmedOrBackgrounded = true
            pausedAt = now
            pausedFromBackground = isBackground
        } else if isBackground {
            pausedFromBackground = true
        }
        isAwaitingResumeTap = false
        lastTouchActivityAt = nil
    }

    /// Records return to full-brightness foreground after a dim/background pause.
    /// Keeps simulation paused until `confirmResumeTap` is called, and returns whether
    /// the wrist neutral roll should be re-anchored on resume.
    @discardableResult
    public mutating func markScreenLit(now: Date = Date()) -> Bool {
        guard isDimmedOrBackgrounded else { return false }

        let elapsed = pausedAt.map { now.timeIntervalSince($0) } ?? .infinity
        let shouldRecalibrate = pausedFromBackground || elapsed > shortDimThreshold

        isDimmedOrBackgrounded = false
        isAwaitingResumeTap = true
        pausedAt = nil
        pausedFromBackground = false
        wakeGuardUntil = now.addingTimeInterval(wakeTapGuardDuration)
        return shouldRecalibrate
    }

    /// Records an explicit in-run manual pause (e.g. tapping the top-left pause button).
    /// Immediately shows the pause overlay without a wake-tap guard so Resume responds instantly.
    public mutating func markManualPause() {
        isDimmedOrBackgrounded = false
        isAwaitingResumeTap = true
        pausedAt = nil
        pausedFromBackground = false
        wakeGuardUntil = .distantPast
        lastTouchActivityAt = nil
    }

    /// Confirms an explicit tap on the "Tap to Resume" overlay.
    /// Returns `false` if still inside the post-wake tap guard window.
    @discardableResult
    public mutating func confirmResumeTap(now: Date = Date()) -> Bool {
        guard isAwaitingResumeTap, !isWakeTapGuarded(now: now) else {
            return false
        }
        isAwaitingResumeTap = false
        lastTouchActivityAt = now
        return true
    }

    /// Records direct touch / Digital Crown interaction that resets the watchOS display wake timer.
    public mutating func markTouchActivity(now: Date = Date()) {
        guard !isSimulationPaused else { return }
        lastTouchActivityAt = now
    }

    public func isWakeTapGuarded(now: Date = Date()) -> Bool {
        now < wakeGuardUntil
    }

    public func shouldShowKeepAwakeNudge(now: Date = Date()) -> Bool {
        guard !isSimulationPaused, let lastTouchActivityAt else { return false }
        return now.timeIntervalSince(lastTouchActivityAt) >= keepAwakeNudgeThreshold
    }
}
