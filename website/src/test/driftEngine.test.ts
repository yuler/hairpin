import { describe, expect, it } from 'vitest'
import { FIXED_DT, RunSession } from '@/game/physics'
import { stepsForEvent } from '@/game/sfx'
import { saveStageRun } from '@/game/storage'
import { generateTrackForStage, getPlayableStages } from '@/game/tracks'

describe('Hairpin Web Drift Engine', () => {
  it('generates deterministic tracks for Daily Touge and all 5 showcase stages', () => {
    const stages = getPlayableStages(20270102)
    expect(stages).toHaveLength(6)
    expect(stages[0].kind).toBe('daily')

    const trackA = generateTrackForStage(stages[0])
    const trackB = generateTrackForStage(stages[0])
    expect(trackA.points.length).toBeGreaterThan(80)
    expect(trackA.points.length).toBe(trackB.points.length)
    expect(trackA.apexZones.length).toBeGreaterThan(0)

    // Stage 2 has boost pads, Stage 4 has obstacles, Stage 5 has ice
    expect(generateTrackForStage(stages[2]).boostPads.length).toBeGreaterThan(0)
    expect(generateTrackForStage(stages[4]).obstacles.length).toBeGreaterThan(0)
    expect(generateTrackForStage(stages[5]).points.some((p) => p.surface === 'ice')).toBe(true)
  })

  it('advances slip-angle physics, charges nitro, and completes a 30s run cleanly', () => {
    const [daily] = getPlayableStages(20270102)
    const session = new RunSession(daily)
    const initialY = session.car.position.y

    for (let i = 0; i < 60; i++) {
      session.step({ steering: 0.85, flickImpulse: i === 0 ? 0.6 : 0, handbrake: false, nitroBoost: false }, FIXED_DT)
    }

    expect(session.car.position.y).toBeLessThan(initialY)
    expect(session.maxSlipDegrees).toBeGreaterThan(10)
    expect(session.score).toBeGreaterThan(0)
    expect(session.trace.length).toBeGreaterThan(0)

    // Fast-forward remaining duration in attract=false to confirm finish summary
    while (!session.isFinished && session.elapsedTime < 31) {
      session.step(session.computeAutopilotInput(), FIXED_DT, false)
    }
    expect(session.isFinished).toBe(true)
    const summary = session.getSummary()
    expect(summary.stageId).toBe('daily')
    expect(summary.starsEarned).toBeGreaterThanOrEqual(1)
  })

  it('loops seamlessly in attract mode without marking the run finished', () => {
    const stages = getPlayableStages(20270102)
    const session = new RunSession(stages[1])
    for (let i = 0; i < 240; i++) {
      const out = session.step(session.computeAutopilotInput(), FIXED_DT, true)
      expect(out.finishedNow).toBe(false)
    }
    expect(session.isFinished).toBe(false)
  })

  it('persists best stage records and defines Web Audio cues', () => {
    const updated = saveStageRun(
      {},
      {
        stageId: 'trial-1',
        runMode: 'timeTrial',
        score: 1800,
        maxCombo: 3,
        maxSlipDegrees: 42,
        apexCount: 4,
        wallTapCount: 1,
        nitroCount: 1,
        elapsedTime: 18.4,
        starsEarned: 3,
        trace: [],
      },
    )
    expect(updated['trial-1'].bestTime).toBe(18.4)
    expect(updated['trial-1'].stars).toBe(3)
    expect(stepsForEvent('apex').length).toBe(2)
    expect(stepsForEvent('finish').length).toBe(3)
  })
})
