import Foundation
import Testing
@testable import HairpinKit

@Suite("ScreenWakePolicy & Roll Handbrake")
struct ScreenWakePolicyTests {
    @Test("Shows keep-awake nudge after 11s without touch and resets on tap")
    func keepAwakeNudgeLifecycle() {
        var policy = ScreenWakePolicy()
        let start = Date(timeIntervalSince1970: 1_000)
        policy.markRunStarted(now: start)

        #expect(!policy.shouldShowKeepAwakeNudge(now: start.addingTimeInterval(10.5)))
        #expect(policy.shouldShowKeepAwakeNudge(now: start.addingTimeInterval(11.0)))

        policy.markTouchActivity(now: start.addingTimeInterval(11.2))
        #expect(!policy.shouldShowKeepAwakeNudge(now: start.addingTimeInterval(15.0)))
        #expect(policy.shouldShowKeepAwakeNudge(now: start.addingTimeInterval(22.3)))
    }

    @Test("Short dim preserves neutral roll, pauses until explicit tap after wake guard")
    func shortDimPauseAndResume() {
        var policy = ScreenWakePolicy()
        let t0 = Date(timeIntervalSince1970: 2_000)
        policy.markRunStarted(now: t0)

        policy.markPaused(isBackground: false, now: t0.addingTimeInterval(5))
        #expect(policy.isSimulationPaused)
        #expect(policy.isDimmedOrBackgrounded)
        #expect(!policy.isAwaitingResumeTap)

        // Wake after 6s (<= 15s shortDimThreshold): should NOT recalibrate neutral roll.
        let litAt = t0.addingTimeInterval(11)
        let shouldRecalibrate = policy.markScreenLit(now: litAt)
        #expect(!shouldRecalibrate)
        #expect(policy.isSimulationPaused)
        #expect(policy.isAwaitingResumeTap)

        // Tap inside wake guard window is ignored.
        let resumedEarly = policy.confirmResumeTap(now: litAt.addingTimeInterval(0.10))
        #expect(!resumedEarly)
        #expect(policy.isSimulationPaused)

        // Tap after wake guard resumes simulation and resets touch activity timer.
        let resumedAt = litAt.addingTimeInterval(0.30)
        let resumedAfterGuard = policy.confirmResumeTap(now: resumedAt)
        #expect(resumedAfterGuard)
        #expect(!policy.isSimulationPaused)
        #expect(!policy.shouldShowKeepAwakeNudge(now: resumedAt.addingTimeInterval(5)))
    }

    @Test("Long dim or background pause requests neutral roll recalibration on resume")
    func longDimAndBackgroundRecalibrate() {
        var longDim = ScreenWakePolicy()
        let t0 = Date(timeIntervalSince1970: 3_000)
        longDim.markRunStarted(now: t0)
        longDim.markPaused(isBackground: false, now: t0)
        let longDimShouldRecalibrate = longDim.markScreenLit(now: t0.addingTimeInterval(16.0))
        #expect(longDimShouldRecalibrate)

        var bg = ScreenWakePolicy()
        bg.markRunStarted(now: t0)
        bg.markPaused(isBackground: true, now: t0)
        let bgShouldRecalibrate = bg.markScreenLit(now: t0.addingTimeInterval(2.0))
        #expect(bgShouldRecalibrate)
    }

    @Test("Manual pause enters resume overlay immediately without wake-tap guard")
    func manualPauseAndImmediateResume() {
        var policy = ScreenWakePolicy()
        let t0 = Date(timeIntervalSince1970: 4_000)
        policy.markRunStarted(now: t0)

        policy.markManualPause()
        #expect(policy.isSimulationPaused)
        #expect(policy.isAwaitingResumeTap)
        #expect(!policy.isDimmedOrBackgrounded)
        #expect(!policy.isWakeTapGuarded(now: t0))

        let resumed = policy.confirmResumeTap(now: t0)
        #expect(resumed)
        #expect(!policy.isSimulationPaused)
    }

    @Test("RollSteeringFilter forwards handbrake state in SteeringFrame")
    func rollFilterHandbrakePassthrough() {
        var filter = RollSteeringFilter()
        filter.lockNeutral(rollRadians: 0)

        let normal = filter.update(rollRadians: Math2D.degreesToRadians(12), dt: 1.0 / 60.0)
        #expect(!normal.handbrake)

        let braked = filter.update(rollRadians: Math2D.degreesToRadians(12), dt: 1.0 / 60.0, handbrake: true)
        #expect(braked.handbrake)
        #expect(braked.steering > 0)
    }
}
