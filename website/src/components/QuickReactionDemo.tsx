import { useCallback, useEffect, useRef, useState } from 'react'
import { useI18n } from '@/i18n/context'
import { cn } from '@/lib/utils'

type DemoPhase = 'idle' | 'waiting' | 'go' | 'result' | 'early'

interface QuickReactionDemoProps {
  /** Override random delay (ms) for deterministic testing. */
  fixedDelayMs?: number
}

/**
 * Self-contained interactive placeholder for the Hero right-side telemetry block.
 * Designed to be swapped out cleanly once the playable drift mini-demo is finalized.
 */
export function QuickReactionDemo({ fixedDelayMs }: QuickReactionDemoProps = {}) {
  const { t } = useI18n()
  const [phase, setPhase] = useState<DemoPhase>('idle')
  const [reactionMs, setReactionMs] = useState<number | null>(null)
  const [bestMs, setBestMs] = useState<number | null>(null)
  const timerRef = useRef<number | null>(null)
  const goStartRef = useRef<number>(0)

  const clearPendingTimer = useCallback(() => {
    if (timerRef.current !== null) {
      window.clearTimeout(timerRef.current)
      timerRef.current = null
    }
  }, [])

  useEffect(() => clearPendingTimer, [clearPendingTimer])

  const startRound = useCallback(() => {
    clearPendingTimer()
    setPhase('waiting')
    setReactionMs(null)
    const delay = fixedDelayMs ?? 900 + Math.floor(Math.random() * 1300)
    timerRef.current = window.setTimeout(() => {
      goStartRef.current = performance.now()
      setPhase('go')
      timerRef.current = null
    }, delay)
  }, [clearPendingTimer, fixedDelayMs])

  const handleTrigger = useCallback(() => {
    if (phase === 'idle' || phase === 'result' || phase === 'early') {
      startRound()
      return
    }
    if (phase === 'waiting') {
      clearPendingTimer()
      setPhase('early')
      return
    }
    if (phase === 'go') {
      const elapsed = Math.max(1, Math.round(performance.now() - goStartRef.current))
      setReactionMs(elapsed)
      setBestMs(prev => (prev === null ? elapsed : Math.min(prev, elapsed)))
      setPhase('result')
    }
  }, [clearPendingTimer, phase, startRound])

  useEffect(() => {
    const onKeyDown = (event: KeyboardEvent) => {
      if (event.code !== 'Space' || event.repeat) return
      const target = event.target as HTMLElement | null
      if (
        target &&
        (target.tagName === 'INPUT' ||
          target.tagName === 'TEXTAREA' ||
          target.tagName === 'BUTTON' ||
          target.isContentEditable)
      ) {
        return
      }
      if (document.querySelector('[role="dialog"]')) return
      event.preventDefault()
      handleTrigger()
    }
    window.addEventListener('keydown', onKeyDown)
    return () => window.removeEventListener('keydown', onKeyDown)
  }, [handleTrigger])

  const activeStep = phase === 'go' ? 2 : phase === 'result' ? 3 : 1

  return (
    <div
      id="quick-demo"
      data-testid="quick-reaction-demo"
      className="flex flex-col gap-3 rounded-[8px] border border-[var(--line-strong)] bg-[var(--surface)] p-4"
    >
      <div className="flex items-center justify-between gap-2">
        <span className="font-mono text-xs font-bold tracking-tight text-[var(--fg)]">
          {t.demo.title}
        </span>
        <span className="font-mono text-[10px] uppercase tracking-wider text-[var(--dim)]">
          {t.demo.badge}
        </span>
      </div>

      <div className="grid grid-cols-3 gap-1.5">
        {[
          { step: 1, label: t.demo.step1 },
          { step: 2, label: t.demo.step2 },
          { step: 3, label: t.demo.step3 },
        ].map(item => (
          <div
            key={item.step}
            data-active={activeStep === item.step ? 'true' : 'false'}
            className={cn(
              'rounded-[5px] border px-2 py-1.5 text-center text-[11px] transition-colors',
              activeStep === item.step
                ? 'border-[var(--pri)] bg-[var(--acc)] font-bold text-[var(--acc-fg)]'
                : 'border-[var(--line)] bg-[var(--bg)] text-[var(--dim)]',
            )}
          >
            {item.label}
          </div>
        ))}
      </div>

      <button
        type="button"
        data-testid="demo-stage"
        data-phase={phase}
        onClick={handleTrigger}
        className={cn(
          'flex h-44 w-full cursor-pointer flex-col items-center justify-center gap-2 rounded-[6px] border border-dashed px-4 text-center transition-colors focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring',
          phase === 'go'
            ? 'border-emerald-500 bg-emerald-500/15 text-[var(--fg)]'
            : phase === 'early'
              ? 'border-amber-500 bg-amber-500/15 text-[var(--fg)]'
              : 'border-[var(--pri)]/55 bg-[var(--acc)]/60 text-[var(--fg)] hover:bg-[var(--acc)]/80',
        )}
      >
        {phase === 'idle' && (
          <>
            <span className="font-mono text-[11px] font-semibold uppercase tracking-widest text-[var(--acc-fg)]">
              {t.demo.idlePrompt}
            </span>
            <span className="font-mono text-3xl font-extrabold tracking-tight text-[var(--fg)]">
              -- ms
            </span>
            <span className="text-xs text-[var(--dim)]">{t.demo.idleHint}</span>
          </>
        )}

        {phase === 'waiting' && (
          <>
            <span className="font-mono text-xs font-bold uppercase tracking-widest text-amber-400">
              {t.demo.waitingPrompt}
            </span>
            <span className="font-mono text-3xl font-extrabold tracking-tight text-[var(--fg)]">
              •••
            </span>
            <span className="text-xs text-[var(--dim)]">{t.demo.waitingHint}</span>
          </>
        )}

        {phase === 'go' && (
          <>
            <span className="font-mono text-sm font-extrabold uppercase tracking-widest text-emerald-400">
              {t.demo.goPrompt}
            </span>
            <span className="text-xs text-[var(--fg)]/80">{t.demo.goHint}</span>
          </>
        )}

        {phase === 'early' && (
          <>
            <span className="font-mono text-sm font-extrabold uppercase tracking-widest text-amber-400">
              {t.demo.earlyPrompt}
            </span>
            <span className="text-xs text-[var(--dim)]">{t.demo.earlyHint}</span>
          </>
        )}

        {phase === 'result' && (
          <>
            <span className="font-mono text-[11px] font-semibold uppercase tracking-widest text-[var(--dim)]">
              {t.demo.resultLabel}
            </span>
            <span
              data-testid="demo-ms-value"
              className="font-mono text-3xl font-extrabold tracking-tight text-[var(--fg)]"
            >
              {reactionMs} ms
            </span>
            <span className="text-xs text-[var(--dim)]">{t.demo.resultHint}</span>
          </>
        )}
      </button>

      <div className="flex items-center justify-between text-xs text-[var(--dim)]">
        <span data-testid="demo-best" className="font-mono">
          {t.demo.bestLabel}: {bestMs !== null ? `${bestMs} ms` : t.demo.bestEmpty}
        </span>
        <button
          type="button"
          onClick={startRound}
          className="cursor-pointer font-mono text-xs text-[var(--dim)] transition-colors hover:text-[var(--fg)]"
        >
          {t.demo.retry}
        </button>
      </div>
    </div>
  )
}
