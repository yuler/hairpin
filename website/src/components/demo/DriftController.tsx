import { Disc3, Gamepad2, Hand, RotateCw, Zap } from 'lucide-react'
import { useRef, useState } from 'react'
import type { ControlMode } from '@/game/types'
import { useI18n } from '@/i18n/context'
import { cn } from '@/lib/utils'

interface DriftControllerProps {
  mode: ControlMode
  steerValue: number
  handbrakeActive: boolean
  nitroReady: boolean
  nitroCharge: number
  isFocused: boolean
  expanded: boolean
  mobileControllerOpen: boolean
  onModeChange: (mode: ControlMode) => void
  onSteerChange: (value: number, flick?: number) => void
  onCrownDelta: (delta: number) => void
  onHandbrakeChange: (active: boolean) => void
  onNitroTrigger: () => void
  onToggleMobileController: () => void
  onFocusStage: () => void
}

const MAX_PUCK_X = 64

export function DriftController({
  mode,
  steerValue,
  handbrakeActive,
  nitroReady,
  nitroCharge,
  isFocused,
  expanded,
  mobileControllerOpen,
  onModeChange,
  onSteerChange,
  onCrownDelta,
  onHandbrakeChange,
  onNitroTrigger,
  onToggleMobileController,
  onFocusStage,
}: DriftControllerProps) {
  const { t } = useI18n()
  const d = t.demo
  const rollPadRef = useRef<HTMLDivElement | null>(null)
  const crownDragRef = useRef<{ pointerId: number; lastY: number } | null>(null)
  const rollDragRef = useRef<{ pointerId: number; lastX: number } | null>(null)
  const [dragging, setDragging] = useState(false)

  const rollDeg = Math.round(steerValue * 25)
  const puckX = Math.max(-MAX_PUCK_X, Math.min(MAX_PUCK_X, steerValue * MAX_PUCK_X))

  const handleRollDown = (e: React.PointerEvent<HTMLDivElement>) => {
    e.currentTarget.setPointerCapture(e.pointerId)
    rollDragRef.current = { pointerId: e.pointerId, lastX: e.clientX }
    setDragging(true)
    const rect = rollPadRef.current?.getBoundingClientRect()
    if (rect) {
      const dx = e.clientX - (rect.left + rect.width / 2)
      const next = Math.max(-1, Math.min(1, dx / MAX_PUCK_X))
      onSteerChange(next, Math.abs(next) > 0.6 ? Math.sign(next) * 0.5 : 0)
    }
  }

  const handleRollMove = (e: React.PointerEvent<HTMLDivElement>) => {
    const drag = rollDragRef.current
    if (!drag || drag.pointerId !== e.pointerId) return
    const rect = rollPadRef.current?.getBoundingClientRect()
    if (!rect) return
    const dx = e.clientX - (rect.left + rect.width / 2)
    const velX = e.clientX - drag.lastX
    drag.lastX = e.clientX
    const next = Math.max(-1, Math.min(1, dx / MAX_PUCK_X))
    const flick = Math.abs(velX) > 14 ? Math.sign(velX) * 0.6 : 0
    onSteerChange(next, flick)
  }

  const handleRollEnd = (e: React.PointerEvent<HTMLDivElement>) => {
    if (rollDragRef.current?.pointerId !== e.pointerId) return
    rollDragRef.current = null
    setDragging(false)
    onSteerChange(0, 0)
  }

  const handleCrownDown = (e: React.PointerEvent<HTMLDivElement>) => {
    e.currentTarget.setPointerCapture(e.pointerId)
    crownDragRef.current = { pointerId: e.pointerId, lastY: e.clientY }
    setDragging(true)
  }

  const handleCrownMove = (e: React.PointerEvent<HTMLDivElement>) => {
    const drag = crownDragRef.current
    if (!drag || drag.pointerId !== e.pointerId) return
    const dy = e.clientY - drag.lastY
    drag.lastY = e.clientY
    // Dragging crown up steers right, down steers left (matching watch right-side crown scroll)
    onCrownDelta(-dy * 0.022)
  }

  const handleCrownEnd = (e: React.PointerEvent<HTMLDivElement>) => {
    if (crownDragRef.current?.pointerId !== e.pointerId) return
    crownDragRef.current = null
    setDragging(false)
  }

  return (
    <>
      {/* Touch hint & mobile controller toggle */}
      {(!expanded || !mobileControllerOpen) && (
        <div className="hidden w-full flex-col items-center gap-2.5 [@media(pointer:coarse)]:flex">
          <p className="text-center text-xs font-medium text-[var(--dim)]">{d.touchHint}</p>
          {!expanded && (
            <button
              type="button"
              onClick={onToggleMobileController}
              aria-pressed={mobileControllerOpen}
              className="inline-flex h-9 cursor-pointer items-center gap-1.5 rounded-full border border-[var(--line-strong)] bg-[var(--surface)] px-3.5 text-xs font-semibold text-[var(--fg)]"
            >
              <Gamepad2 className="h-3.5 w-3.5" />
              <span>{mobileControllerOpen ? d.hideController : d.showController}</span>
            </button>
          )}
        </div>
      )}

      <div
        className={cn(
          'w-full max-w-[310px]',
          !mobileControllerOpen && '[@media(pointer:coarse)]:hidden',
          expanded && 'shrink-0 self-center lg:self-center',
          expanded && !mobileControllerOpen && 'max-lg:hidden',
        )}
      >
        <div className="flex flex-col items-center">
          {/* Dual Mode Switcher: Wrist Roll vs Digital Crown */}
          <div
            role="tablist"
            className="mb-4 inline-flex w-full rounded-full border border-[var(--line)] bg-[var(--bg)] p-1"
          >
            <button
              type="button"
              role="tab"
              aria-selected={mode === 'roll'}
              onClick={() => onModeChange('roll')}
              className={cn(
                'flex flex-1 cursor-pointer items-center justify-center gap-1.5 rounded-full px-3 py-1.5 text-xs font-semibold transition-all',
                mode === 'roll'
                  ? 'bg-zinc-900 text-white shadow-xs dark:bg-sky-500 dark:text-zinc-950'
                  : 'text-[var(--dim)] hover:text-[var(--fg)]',
              )}
            >
              <RotateCw className="h-3.5 w-3.5" />
              <span>{d.controlModeRoll}</span>
            </button>
            <button
              type="button"
              role="tab"
              aria-selected={mode === 'crown'}
              onClick={() => onModeChange('crown')}
              className={cn(
                'flex flex-1 cursor-pointer items-center justify-center gap-1.5 rounded-full px-3 py-1.5 text-xs font-semibold transition-all',
                mode === 'crown'
                  ? 'bg-zinc-900 text-white shadow-xs dark:bg-sky-500 dark:text-zinc-950'
                  : 'text-[var(--dim)] hover:text-[var(--fg)]',
              )}
            >
              <Disc3 className="h-3.5 w-3.5" />
              <span>{d.controlModeCrown}</span>
            </button>
          </div>

          {mode === 'roll' ? (
            /* ±25° Wrist Roll Interactive Dial */
            <div
              ref={rollPadRef}
              role="slider"
              aria-label={d.controlModeRoll}
              aria-valuemin={-25}
              aria-valuemax={25}
              aria-valuenow={rollDeg}
              tabIndex={0}
              onPointerDown={handleRollDown}
              onPointerMove={handleRollMove}
              onPointerUp={handleRollEnd}
              onPointerCancel={handleRollEnd}
              className={cn(
                'relative flex h-44 w-44 touch-none select-none items-center justify-center rounded-full border border-[var(--line-strong)] bg-[var(--bg)] shadow-inner transition-shadow',
                dragging ? 'cursor-grabbing ring-4 ring-sky-400/25' : 'cursor-grab',
              )}
            >
              {/* Concentric rings + ±25° arc markings */}
              <div className="pointer-events-none absolute inset-3 rounded-full border border-dashed border-[var(--line-strong)]" />
              <span className="pointer-events-none absolute left-3.5 font-mono text-[10px] font-bold text-[var(--dim)]">
                -25°
              </span>
              <span className="pointer-events-none absolute right-3 font-mono text-[10px] font-bold text-[var(--dim)]">
                +25°
              </span>

              {/* Center Tactile Puck */}
              <div
                style={{
                  transform: `translate3d(${puckX}px, 0, 0) rotate(${rollDeg}deg)`,
                }}
                className={cn(
                  'relative z-10 flex h-20 w-20 flex-col items-center justify-center rounded-full border transition-colors',
                  dragging ? 'duration-0' : 'duration-150 ease-out',
                  Math.abs(steerValue) > 0.15
                    ? 'border-sky-400 bg-zinc-900 text-amber-400 shadow-[0_10px_24px_rgba(56,189,248,0.3)]'
                    : 'border-[var(--line-strong)] bg-[var(--surface)] text-[var(--fg)] shadow-md',
                )}
              >
                <span className="font-mono text-base font-extrabold tabular-nums">
                  {rollDeg > 0 ? `+${rollDeg}°` : `${rollDeg}°`}
                </span>
                <span className="font-mono text-[9px] font-bold uppercase tracking-widest opacity-70">
                  {d.rollAngleLabel}
                </span>
              </div>
            </div>
          ) : (
            /* Digital Crown Knurled Scroll Wheel */
            <div
              role="slider"
              aria-label={d.controlModeCrown}
              aria-valuemin={-100}
              aria-valuemax={100}
              aria-valuenow={Math.round(steerValue * 100)}
              tabIndex={0}
              onPointerDown={handleCrownDown}
              onPointerMove={handleCrownMove}
              onPointerUp={handleCrownEnd}
              onPointerCancel={handleCrownEnd}
              onWheel={(e) => {
                e.preventDefault()
                onCrownDelta(-e.deltaY * 0.008)
              }}
              className={cn(
                'relative flex h-44 w-44 touch-none select-none flex-col items-center justify-center gap-2 rounded-full border border-[var(--line-strong)] bg-[var(--bg)] shadow-inner',
                dragging ? 'cursor-ns-resize ring-4 ring-amber-400/25' : 'cursor-ns-resize',
              )}
            >
              <div
                className="h-24 w-12 rounded-2xl border border-black/25 shadow-lg"
                style={{
                  background:
                    'repeating-linear-gradient(to bottom, #f4f4f5 0 4px, #71717a 4px 7px)',
                  backgroundPositionY: `${Math.round(steerValue * 48)}px`,
                }}
              />
              <span className="font-mono text-[11px] font-bold text-[var(--fg)]">
                {d.crownDialLabel} · {steerValue >= 0 ? `+${Math.round(steerValue * 100)}%` : `${Math.round(steerValue * 100)}%`}
              </span>
            </div>
          )}

          <p className="mt-2.5 text-center text-xs text-[var(--dim)]">
            {mode === 'roll' ? d.rollHint : d.crownHint}
          </p>

          {/* Handbrake & Nitro Action Buttons */}
          <div className="mt-4 grid w-full grid-cols-2 gap-2.5">
            <button
              type="button"
              onPointerDown={() => onHandbrakeChange(true)}
              onPointerUp={() => onHandbrakeChange(false)}
              onPointerLeave={() => onHandbrakeChange(false)}
              onPointerCancel={() => onHandbrakeChange(false)}
              className={cn(
                'inline-flex h-10 cursor-pointer items-center justify-center gap-1.5 rounded-2xl border text-xs font-bold transition-all select-none',
                handbrakeActive
                  ? 'border-red-500 bg-red-500 text-white shadow-sm'
                  : 'border-[var(--line-strong)] bg-[var(--bg)] text-[var(--fg)] hover:bg-[var(--fill)]',
              )}
            >
              <Hand className="h-3.5 w-3.5" />
              <span>{d.handbrakeLabel}</span>
            </button>

            <button
              type="button"
              onClick={onNitroTrigger}
              className={cn(
                'relative inline-flex h-10 cursor-pointer items-center justify-center gap-1.5 overflow-hidden rounded-2xl border text-xs font-bold transition-all select-none',
                nitroReady
                  ? 'border-sky-400 bg-sky-500 text-white shadow-[0_0_18px_rgba(56,189,248,0.45)]'
                  : 'border-[var(--line-strong)] bg-[var(--bg)] text-[var(--dim)]',
              )}
            >
              <span
                className="pointer-events-none absolute inset-y-0 left-0 bg-sky-400/20 transition-all"
                style={{ width: `${Math.round(nitroCharge * 100)}%` }}
              />
              <Zap className="relative z-10 h-3.5 w-3.5" />
              <span className="relative z-10">
                {nitroReady ? d.nitroReady : `${d.nitroLabel} ${Math.round(nitroCharge * 100)}%`}
              </span>
            </button>
          </div>

          {/* Desktop Keyboard Focus Card */}
          <button
            type="button"
            onClick={onFocusStage}
            className={cn(
              'mt-4 w-full cursor-pointer rounded-2xl border px-3.5 py-3 text-left text-xs leading-5 transition-all [@media(pointer:coarse)]:hidden',
              expanded && 'max-lg:hidden',
              isFocused
                ? 'border-[var(--gold)] bg-[var(--gold-soft)] text-[var(--gold-ink)]'
                : 'border-[var(--line)] bg-[var(--bg)] text-[var(--dim)] hover:border-[var(--line-strong)]',
            )}
          >
            <div className="mb-1 flex items-center gap-2 font-semibold">
              <span
                className={cn(
                  'inline-block h-2 w-2 rounded-full',
                  isFocused ? 'bg-amber-400 shadow-[0_0_8px_#fbbf24]' : 'bg-zinc-400/50',
                )}
              />
              <span className="text-[var(--fg)]">
                {isFocused ? d.keyboardTitleFocused : d.keyboardTitleIdle}
              </span>
            </div>
            <p>{d.keyboardBody}</p>
          </button>
        </div>
      </div>
    </>
  )
}
