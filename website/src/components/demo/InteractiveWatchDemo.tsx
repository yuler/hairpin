import { useCallback, useEffect, useMemo, useRef, useState } from 'react'
import { DemoToolbar } from '@/components/demo/DemoToolbar'
import { DriftController } from '@/components/demo/DriftController'
import { TrackPickerOverlay } from '@/components/demo/TrackPickerOverlay'
import { useStageExpanded } from '@/components/demo/useStageExpanded'
import { WatchDriftChassis, type WatchHudSnapshot } from '@/components/demo/WatchDriftChassis'
import { FIXED_DT, RunSession } from '@/game/physics'
import { drawHairpinStage, WATCH_CANVAS_H, WATCH_CANVAS_W } from '@/game/renderer'
import { isSfxMuted, playDriftSfx, setSfxMuted, unlockSfx } from '@/game/sfx'
import { loadStageRecords, saveStageRun, type RecordsMap } from '@/game/storage'
import { getPlayableStages } from '@/game/tracks'
import type { ControlMode, RunSummary } from '@/game/types'
import { useI18n } from '@/i18n/context'
import { cn } from '@/lib/utils'

interface InteractiveWatchDemoProps {
  onOpenInstall: (mode: 'install' | 'unlock') => void
}

function formatTimer(session: RunSession): string {
  const secs = session.stage.runMode === 'scoreAttack30s' ? session.remainingTime : session.elapsedTime
  return `${secs.toFixed(1)}s`
}

export function InteractiveWatchDemo({ onOpenInstall }: InteractiveWatchDemoProps) {
  const { t } = useI18n()
  const stages = useMemo(() => getPlayableStages(), [])
  const [stageIdx, setStageIdx] = useState(0)
  const stage = stages[stageIdx]

  const [attractMode, setAttractMode] = useState(true)
  const [controlMode, setControlMode] = useState<ControlMode>('roll')
  const [pickerOpen, setPickerOpen] = useState(false)
  const [muted, setMuted] = useState(() => isSfxMuted())
  const [isFocused, setIsFocused] = useState(false)
  const [records, setRecords] = useState<RecordsMap>(() => loadStageRecords())
  const [result, setResult] = useState<RunSummary | null>(null)
  const [handbrakeUi, setHandbrakeUi] = useState(false)
  const [crownAngleDeg, setCrownAngleDeg] = useState(0)
  const [hud, setHud] = useState<WatchHudSnapshot>({
    timerText: '30.0s',
    score: 0,
    combo: 1,
    slipDeg: 0,
    inSweetSpot: false,
    steerNormalized: 0,
    nitroCharge: 0.25,
    isNitroReady: false,
    isNitroActive: false,
    surface: 'asphalt',
    banner: null,
    buzz: false,
  })

  const stageRef = useRef<HTMLDivElement | null>(null)
  const canvasRef = useRef<HTMLCanvasElement | null>(null)
  const sessionRef = useRef<RunSession>(new RunSession(stages[0]))
  const attractRef = useRef(true)
  const controlModeRef = useRef<ControlMode>('roll')
  const keysRef = useRef({ left: false, right: false, handbrake: false })
  const pointerSteerRef = useRef(0)
  const dialSteerRef = useRef(0)
  const crownSteerRef = useRef(0)
  const flickRef = useRef(0)
  const nitroQueuedRef = useRef(false)
  const handbrakeBtnRef = useRef(false)
  const bannerRef = useRef<{ text: string | null; until: number }>({ text: null, until: 0 })
  const buzzUntilRef = useRef(0)

  const focusStage = useCallback(() => {
    stageRef.current?.focus({ preventScroll: true })
  }, [])

  const {
    expanded,
    mobileControllerOpen,
    setMobileControllerOpen,
    enterExpanded,
    exitExpanded,
  } = useStageExpanded({
    stageRef,
    pickerOpen,
    setPickerOpen,
    focusStage,
    onEnter: unlockSfx,
  })

  const resetSession = useCallback(
    (nextStageIndex: number, keepAttract: boolean) => {
      const target = stages[nextStageIndex] ?? stages[0]
      sessionRef.current = new RunSession(target)
      attractRef.current = keepAttract
      setAttractMode(keepAttract)
      setResult(null)
      dialSteerRef.current = 0
      crownSteerRef.current = 0
      pointerSteerRef.current = 0
      flickRef.current = 0
      nitroQueuedRef.current = false
      bannerRef.current = { text: null, until: 0 }
      buzzUntilRef.current = 0
      setHud({
        timerText: formatTimer(sessionRef.current),
        score: 0,
        combo: 1,
        slipDeg: 0,
        inSweetSpot: false,
        steerNormalized: 0,
        nitroCharge: sessionRef.current.nitroCharge,
        isNitroReady: false,
        isNitroActive: false,
        surface: 'asphalt',
        banner: null,
        buzz: false,
      })
    },
    [stages],
  )

  const takeOver = useCallback(() => {
    unlockSfx()
    focusStage()
    if (attractRef.current) {
      resetSession(stageIdx, false)
    }
  }, [focusStage, resetSession, stageIdx])

  const selectStage = useCallback(
    (index: number) => {
      if (index >= stages.length) {
        onOpenInstall('unlock')
        return
      }
      setStageIdx(index)
      setPickerOpen(false)
      resetSession(index, false)
      focusStage()
    },
    [focusStage, onOpenInstall, resetSession, stages.length],
  )

  const handleRestart = useCallback(() => {
    unlockSfx()
    resetSession(stageIdx, false)
    focusStage()
  }, [focusStage, resetSession, stageIdx])

  const handleNextStage = useCallback(() => {
    if (stageIdx + 1 >= stages.length) {
      onOpenInstall('unlock')
      return
    }
    selectStage(stageIdx + 1)
  }, [onOpenInstall, selectStage, stageIdx, stages.length])

  const handleToggleMuted = useCallback(() => {
    unlockSfx()
    setMuted((prev) => {
      const next = !prev
      setSfxMuted(next)
      return next
    })
  }, [])

  const handleModeChange = useCallback((next: ControlMode) => {
    controlModeRef.current = next
    setControlMode(next)
    dialSteerRef.current = 0
    crownSteerRef.current = 0
  }, [])

  const handleDialSteer = useCallback(
    (value: number, flick = 0) => {
      if (attractRef.current && Math.abs(value) > 0.08) {
        resetSession(stageIdx, false)
      }
      dialSteerRef.current = value
      if (Math.abs(flick) > 0.05) flickRef.current = flick
    },
    [resetSession, stageIdx],
  )

  const handleCrownDelta = useCallback(
    (delta: number) => {
      if (attractRef.current && Math.abs(delta) > 0.01) {
        resetSession(stageIdx, false)
      }
      crownSteerRef.current = Math.max(-1, Math.min(1, crownSteerRef.current + delta))
      if (Math.abs(delta) > 0.25) {
        flickRef.current = Math.sign(delta) * 0.55
      }
      setCrownAngleDeg((prev) => prev + delta * 120)
    },
    [resetSession, stageIdx],
  )

  const handleHandbrakeChange = useCallback(
    (active: boolean) => {
      if (active && attractRef.current) resetSession(stageIdx, false)
      handbrakeBtnRef.current = active
      setHandbrakeUi(active)
    },
    [resetSession, stageIdx],
  )

  const handleNitroTrigger = useCallback(() => {
    unlockSfx()
    if (attractRef.current) resetSession(stageIdx, false)
    nitroQueuedRef.current = true
  }, [resetSession, stageIdx])

  // Keyboard listener
  useEffect(() => {
    const onKeyDown = (e: KeyboardEvent) => {
      const target = e.target as HTMLElement | null
      if (
        target &&
        (target.tagName === 'INPUT' || target.tagName === 'TEXTAREA' || target.isContentEditable)
      ) {
        return
      }
      if (document.querySelector('[role="dialog"]')) return

      const code = e.code
      if (code === 'ArrowLeft' || code === 'KeyA') {
        if (!isFocused && !expanded) return
        e.preventDefault()
        if (attractRef.current) resetSession(stageIdx, false)
        keysRef.current.left = true
      } else if (code === 'ArrowRight' || code === 'KeyD') {
        if (!isFocused && !expanded) return
        e.preventDefault()
        if (attractRef.current) resetSession(stageIdx, false)
        keysRef.current.right = true
      } else if (code === 'Space') {
        if (!isFocused && !expanded) return
        e.preventDefault()
        if (attractRef.current) resetSession(stageIdx, false)
        keysRef.current.handbrake = true
        setHandbrakeUi(true)
      } else if (code === 'ShiftLeft' || code === 'ShiftRight' || code === 'ArrowUp' || code === 'KeyW') {
        if (!isFocused && !expanded) return
        e.preventDefault()
        if (attractRef.current) resetSession(stageIdx, false)
        nitroQueuedRef.current = true
      } else if (code === 'KeyR' && (isFocused || expanded)) {
        e.preventDefault()
        handleRestart()
      }
    }

    const onKeyUp = (e: KeyboardEvent) => {
      if (e.code === 'ArrowLeft' || e.code === 'KeyA') keysRef.current.left = false
      if (e.code === 'ArrowRight' || e.code === 'KeyD') keysRef.current.right = false
      if (e.code === 'Space') {
        keysRef.current.handbrake = false
        setHandbrakeUi(false)
      }
    }

    window.addEventListener('keydown', onKeyDown)
    window.addEventListener('keyup', onKeyUp)
    return () => {
      window.removeEventListener('keydown', onKeyDown)
      window.removeEventListener('keyup', onKeyUp)
    }
  }, [expanded, handleRestart, isFocused, resetSession, stageIdx])

  // Main 60Hz Fixed-Timestep Simulation + Render Loop
  useEffect(() => {
    let rafId = 0
    let lastTime = performance.now()
    let accumulator = 0
    let uiTimer = 0
    const bannersCopy = t.demo.banners

    const frame = (now: number) => {
      const dt = Math.min(0.08, (now - lastTime) / 1000)
      lastTime = now
      accumulator += dt
      uiTimer += dt

      const session = sessionRef.current
      const isAttract = attractRef.current

      // Crown damped auto-centering
      if (controlModeRef.current === 'crown' && Math.abs(crownSteerRef.current) > 0.002) {
        crownSteerRef.current *= Math.exp(-3.8 * dt)
        if (Math.abs(crownSteerRef.current) < 0.01) crownSteerRef.current = 0
      }

      const keySteer = (keysRef.current.right ? 1 : 0) - (keysRef.current.left ? 1 : 0)
      const activeHandbrake = keysRef.current.handbrake || handbrakeBtnRef.current
      const activeSteer =
        keySteer !== 0
          ? keySteer
          : pointerSteerRef.current !== 0
            ? pointerSteerRef.current
            : controlModeRef.current === 'crown'
              ? crownSteerRef.current
              : dialSteerRef.current

      let steps = 0
      while (accumulator >= FIXED_DT && steps < 4) {
        accumulator -= FIXED_DT
        steps++

        if (!session.isFinished) {
          const input = isAttract
            ? session.computeAutopilotInput()
            : {
                steering: activeSteer,
                flickImpulse: flickRef.current,
                handbrake: activeHandbrake,
                nitroBoost: nitroQueuedRef.current,
              }
          flickRef.current = 0
          nitroQueuedRef.current = false

          const out = session.step(input, FIXED_DT, isAttract)
          if (!isAttract) {
            for (const ev of out.events) playDriftSfx(ev)
            if (out.bannerEvent) {
              bannerRef.current = {
                text: bannersCopy[out.bannerEvent],
                until: now + 900,
              }
              if (out.bannerEvent === 'wallHit') buzzUntilRef.current = now + 380
            }
            if (out.finishedNow) {
              const summary = session.getSummary()
              setResult(summary)
              setRecords((prev) => saveStageRun(prev, summary))
            }
          }
        }
      }

      // Draw Canvas
      const canvas = canvasRef.current
      if (canvas) {
        const ctx = canvas.getContext('2d')
        if (ctx) {
          const dpr = Math.min(2, window.devicePixelRatio || 1)
          const targetW = Math.round(WATCH_CANVAS_W * dpr)
          const targetH = Math.round(WATCH_CANVAS_H * dpr)
          if (canvas.width !== targetW || canvas.height !== targetH) {
            canvas.width = targetW
            canvas.height = targetH
          }
          ctx.setTransform(dpr, 0, 0, dpr, 0, 0)
          drawHairpinStage(ctx, session, {
            isHandbrakeActive: !isAttract && activeHandbrake,
            logicalWidth: WATCH_CANVAS_W,
            logicalHeight: WATCH_CANVAS_H,
          })
        }
      }

      // Throttle React HUD state updates to ~24Hz for smooth performance
      if (uiTimer >= 0.042) {
        uiTimer = 0
        const bannerText = now < bannerRef.current.until ? bannerRef.current.text : null
        setHud({
          timerText: formatTimer(session),
          score: session.score,
          combo: session.combo,
          slipDeg: session.slipDegrees,
          inSweetSpot: session.isInSweetSpot,
          steerNormalized: isAttract
            ? Math.max(-1, Math.min(1, session.slipDegrees / 42))
            : activeSteer,
          nitroCharge: session.nitroCharge,
          isNitroReady: session.isNitroReady,
          isNitroActive: session.isNitroActive,
          surface: session.lastQuery.surface,
          banner: bannerText,
          buzz: now < buzzUntilRef.current,
        })
      }

      rafId = window.requestAnimationFrame(frame)
    }

    rafId = window.requestAnimationFrame(frame)
    return () => window.cancelAnimationFrame(rafId)
  }, [t.demo.banners])

  // Direct touch steering on watch canvas (hold left/right half)
  const handleCanvasPointerDown = (e: React.PointerEvent<HTMLDivElement>) => {
    focusStage()
    unlockSfx()
    if (result) return
    if (attractRef.current) {
      resetSession(stageIdx, false)
      return
    }
    const rect = e.currentTarget.getBoundingClientRect()
    const relX = (e.clientX - rect.left) / rect.width
    pointerSteerRef.current = relX < 0.5 ? -0.88 : 0.88
  }

  const handleCanvasPointerMove = (e: React.PointerEvent<HTMLDivElement>) => {
    if (pointerSteerRef.current === 0 || result) return
    const rect = e.currentTarget.getBoundingClientRect()
    const relX = (e.clientX - rect.left) / rect.width
    pointerSteerRef.current = Math.max(-1, Math.min(1, (relX - 0.5) * 2.2))
  }

  const handleCanvasPointerUp = () => {
    pointerSteerRef.current = 0
  }

  const clearedCount = Object.keys(records).length

  return (
    <div
      id="demo"
      ref={stageRef}
      tabIndex={0}
      data-testid="interactive-watch-demo"
      onFocus={() => setIsFocused(true)}
      onBlur={(e) => {
        if (!e.currentTarget.contains(e.relatedTarget as Node | null)) {
          setIsFocused(false)
        }
      }}
      onPointerDown={() => {
        unlockSfx()
        focusStage()
      }}
      className={cn(
        'relative outline-none',
        expanded
          ? 'fixed inset-0 z-50 flex h-dvh w-screen flex-col overflow-hidden bg-[var(--bg)] p-4 sm:p-6'
          : cn(
              'rounded-[32px] border bg-[var(--surface)] p-4 backdrop-blur-md transition-[box-shadow,border-color] duration-200 sm:rounded-[36px] sm:p-8',
              isFocused
                ? 'border-[var(--cyan)]/60 ring-4 ring-[var(--cyan-soft)] shadow-[0_24px_70px_rgba(56,189,248,0.14)]'
                : 'border-[var(--line)] shadow-[0_24px_70px_var(--shadow)]',
            ),
      )}
    >
      <DemoToolbar
        stage={stage}
        stageIdx={stageIdx}
        totalPlayable={stages.length}
        clearedCount={clearedCount}
        pickerOpen={pickerOpen}
        muted={muted}
        expanded={expanded}
        mobileControllerOpen={mobileControllerOpen}
        onPrevStage={() => selectStage(Math.max(0, stageIdx - 1))}
        onNextStage={handleNextStage}
        onTogglePicker={() => setPickerOpen((v) => !v)}
        onToggleMuted={handleToggleMuted}
        onToggleMobileController={() => setMobileControllerOpen((v) => !v)}
        onToggleExpanded={expanded ? exitExpanded : enterExpanded}
      />

      {!expanded && (
        <TrackPickerOverlay
          open={pickerOpen}
          expanded={false}
          stages={stages}
          activeStageId={stage.id}
          records={records}
          onClose={() => setPickerOpen(false)}
          onSelectStage={selectStage}
          onOpenUnlock={() => onOpenInstall('unlock')}
        />
      )}

      <div className={cn('relative', expanded && 'flex min-h-0 flex-1 flex-col')}>
        {expanded && (
          <TrackPickerOverlay
            open={pickerOpen}
            expanded={true}
            stages={stages}
            activeStageId={stage.id}
            records={records}
            onClose={() => setPickerOpen(false)}
            onSelectStage={selectStage}
            onOpenUnlock={() => onOpenInstall('unlock')}
          />
        )}

        <div
          className={cn(
            'flex flex-col items-center justify-center gap-7 sm:gap-9 lg:flex-row lg:items-center lg:gap-12',
            expanded && 'mx-auto min-h-0 w-full max-w-5xl flex-1 items-stretch gap-3 lg:gap-10',
          )}
        >
          <WatchDriftChassis
            expanded={expanded}
            isFocused={isFocused}
            attractMode={attractMode}
            stage={stage}
            hud={hud}
            crownAngleDeg={crownAngleDeg}
            result={result}
            hasNextStage={stageIdx < stages.length - 1}
            canvasRef={canvasRef}
            onCanvasPointerDown={handleCanvasPointerDown}
            onCanvasPointerMove={handleCanvasPointerMove}
            onCanvasPointerUp={handleCanvasPointerUp}
            onTakeOver={takeOver}
            onTogglePicker={() => setPickerOpen((v) => !v)}
            onRestart={handleRestart}
            onTriggerNitro={handleNitroTrigger}
            onNextStage={handleNextStage}
            onOpenInstall={() => onOpenInstall('unlock')}
          />

          <DriftController
            mode={controlMode}
            steerValue={hud.steerNormalized}
            handbrakeActive={handbrakeUi}
            nitroReady={hud.isNitroReady}
            nitroCharge={hud.nitroCharge}
            isFocused={isFocused}
            expanded={expanded}
            mobileControllerOpen={mobileControllerOpen}
            onModeChange={handleModeChange}
            onSteerChange={handleDialSteer}
            onCrownDelta={handleCrownDelta}
            onHandbrakeChange={handleHandbrakeChange}
            onNitroTrigger={handleNitroTrigger}
            onToggleMobileController={() => setMobileControllerOpen((v) => !v)}
            onFocusStage={focusStage}
          />
        </div>
      </div>
    </div>
  )
}
