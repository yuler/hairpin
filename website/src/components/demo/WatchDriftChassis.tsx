// Post-run telemetry card and trace silhouette live in ./RunResultOverlay.tsx.
import { Flame, RotateCcw, Zap } from 'lucide-react'
import type { PointerEvent as ReactPointerEvent, RefObject } from 'react'
import { RunResultOverlay } from '@/components/demo/RunResultOverlay'
import { WATCH_CANVAS_H, WATCH_CANVAS_W } from '@/game/renderer'
import { SURFACE_PHYSICS, type RunSummary, type StageSpec, type SurfaceType } from '@/game/types'
import { useI18n } from '@/i18n/context'
import { cn } from '@/lib/utils'

/** Canonical 352x432 Apple Watch coordinate -> proportional container-query unit. */
const u = (px: number) => `calc(${px} * 100cqw / 352)`

export interface WatchHudSnapshot {
  timerText: string
  score: number
  combo: number
  slipDeg: number
  inSweetSpot: boolean
  steerNormalized: number
  nitroCharge: number
  isNitroReady: boolean
  isNitroActive: boolean
  surface: SurfaceType
  banner: string | null
  buzz: boolean
}

interface WatchDriftChassisProps {
  expanded: boolean
  isFocused: boolean
  attractMode: boolean
  stage: StageSpec
  hud: WatchHudSnapshot
  crownAngleDeg: number
  result: RunSummary | null
  hasNextStage: boolean
  canvasRef: RefObject<HTMLCanvasElement | null>
  onCanvasPointerDown: (e: ReactPointerEvent<HTMLDivElement>) => void
  onCanvasPointerMove: (e: ReactPointerEvent<HTMLDivElement>) => void
  onCanvasPointerUp: () => void
  onTakeOver: () => void
  onTogglePicker: () => void
  onRestart: () => void
  onTriggerNitro: () => void
  onNextStage: () => void
  onOpenInstall: () => void
}

export function WatchDriftChassis({
  expanded,
  isFocused,
  attractMode,
  stage,
  hud,
  crownAngleDeg,
  result,
  hasNextStage,
  canvasRef,
  onCanvasPointerDown,
  onCanvasPointerMove,
  onCanvasPointerUp,
  onTakeOver,
  onTogglePicker,
  onRestart,
  onTriggerNitro,
  onNextStage,
  onOpenInstall,
}: WatchDriftChassisProps) {
  const { t } = useI18n()
  const surfaceLabel = SURFACE_PHYSICS[hud.surface].label
  const rotateZ = hud.steerNormalized * 11
  const rotateY = hud.steerNormalized * 15
  const indicatorPct = Math.max(6, Math.min(94, 50 + hud.steerNormalized * 44))

  return (
    <div
      className={cn(
        'relative flex w-full items-center justify-center',
        expanded ? 'min-h-0 flex-1 pr-[2%]' : 'pr-2.5 sm:w-auto sm:pr-0',
      )}
      style={expanded ? { perspective: '1100px', containerType: 'size' } : { perspective: '950px' }}
    >
      <div
        className={cn(
          'relative aspect-[352/432] transition-transform duration-100 ease-out',
          expanded
            ? 'w-[min(94cqw,calc(96cqh*352/432))]'
            : 'w-full max-w-[292px] sm:w-[348px] sm:max-w-none',
          hud.buzz && 'animate-watch-buzz',
        )}
        style={{
          transform: `rotateY(${rotateY.toFixed(1)}deg) rotateZ(${rotateZ.toFixed(1)}deg)`,
          transformStyle: 'preserve-3d',
        }}
      >
        <div className="relative h-full w-full" style={{ containerType: 'inline-size' }}>
          <div
            aria-hidden="true"
            style={{ bottom: u(-24), height: u(36), width: u(250) }}
            className="pointer-events-none absolute left-1/2 -translate-x-1/2 rounded-full bg-black/22 blur-2xl"
          />

          <div
            style={{ borderRadius: u(84), padding: u(15) }}
            className={cn(
              'relative h-full w-full bg-gradient-to-br from-[#e4e4e7] via-[#9ca3af] to-[#27272a] transition-shadow duration-200',
              isFocused
                ? 'ring-2 ring-sky-400/80 shadow-[0_30px_64px_rgba(56,189,248,0.22),inset_0_2px_1px_rgba(255,255,255,0.85),inset_0_-8px_18px_rgba(0,0,0,0.35)]'
                : 'shadow-[0_30px_60px_rgba(0,0,0,0.28),inset_0_2px_1px_rgba(255,255,255,0.85),inset_0_-8px_18px_rgba(0,0,0,0.35)]',
            )}
          >
            <div
              style={{
                borderRadius: u(68),
                paddingLeft: u(12),
                paddingRight: u(12),
                paddingTop: u(13),
                paddingBottom: u(13),
                boxShadow: `inset 0 0 0 ${u(2.5)} #09090b`,
              }}
              className="relative flex h-full w-full flex-col overflow-hidden bg-black select-none"
            >
              {/* Top Minimal Arcade HUD Bar */}
              <div
                style={{ paddingLeft: u(8), paddingRight: u(8), paddingBottom: u(6), gap: u(6) }}
                className="z-10 flex items-center justify-between font-mono"
              >
                <button
                  type="button"
                  onClick={onTogglePicker}
                  aria-label={t.demo.selectStageAria}
                  style={{ height: u(26), paddingLeft: u(9), paddingRight: u(9), fontSize: u(12) }}
                  className="inline-flex cursor-pointer items-center gap-1 rounded-full bg-white/12 font-bold text-white transition-colors hover:bg-white/20"
                >
                  <span className="text-sky-400">{hud.timerText}</span>
                  {surfaceLabel && (
                    <span className="rounded bg-sky-400/20 px-1 text-[0.78em] text-sky-300">
                      {surfaceLabel}
                    </span>
                  )}
                </button>

                <div className="flex items-center" style={{ gap: u(6) }}>
                  {hud.combo > 1 && (
                    <span
                      style={{ fontSize: u(12), paddingLeft: u(6), paddingRight: u(6) }}
                      className="rounded-full bg-amber-400/20 font-extrabold text-amber-400"
                    >
                      x{hud.combo}
                    </span>
                  )}
                  <span style={{ fontSize: u(13) }} className="font-bold tabular-nums text-white">
                    {hud.score}
                  </span>
                </div>
              </div>

              {/* Live OLED Drift Canvas */}
              <div
                onPointerDown={onCanvasPointerDown}
                onPointerMove={onCanvasPointerMove}
                onPointerUp={onCanvasPointerUp}
                onPointerCancel={onCanvasPointerUp}
                className="relative flex min-h-0 flex-1 items-center justify-center overflow-hidden rounded-[22px] touch-none cursor-pointer"
              >
                <canvas
                  ref={canvasRef}
                  width={WATCH_CANVAS_W}
                  height={WATCH_CANVAS_H}
                  className="block h-full w-full object-cover"
                />

                {hud.banner && !attractMode && !result && (
                  <div
                    style={{
                      top: u(10),
                      paddingLeft: u(12),
                      paddingRight: u(12),
                      paddingTop: u(4),
                      paddingBottom: u(4),
                      fontSize: u(11),
                    }}
                    className="pointer-events-none absolute rounded-full bg-amber-400/95 font-mono font-extrabold tracking-wide text-zinc-950 shadow-md"
                  >
                    {hud.banner}
                  </div>
                )}

                {attractMode && !result && (
                  <button
                    type="button"
                    data-testid="attract-takeover-btn"
                    onClick={onTakeOver}
                    className="absolute inset-0 flex cursor-pointer flex-col items-center justify-end bg-gradient-to-t from-black/85 via-black/25 to-transparent pb-[10%] text-center transition-opacity hover:from-black/90"
                  >
                    <span
                      style={{ fontSize: u(10) }}
                      className="mb-1 inline-flex items-center gap-1 rounded-full bg-white/14 px-2.5 py-0.5 font-mono font-bold tracking-widest text-sky-300"
                    >
                      <Flame className="h-3 w-3 text-amber-400" />
                      {t.demo.attractLabel}
                    </span>
                    <span
                      style={{
                        fontSize: u(14),
                        paddingLeft: u(14),
                        paddingRight: u(14),
                        paddingTop: u(7),
                        paddingBottom: u(7),
                      }}
                      className="rounded-full bg-amber-400 font-bold text-zinc-950 shadow-lg"
                    >
                      {t.demo.attractCta}
                    </span>
                    <span style={{ fontSize: u(10.5) }} className="mt-1.5 text-white/75">
                      {t.demo.attractSub}
                    </span>
                  </button>
                )}

                {result && (
                  <RunResultOverlay
                    result={result}
                    stage={stage}
                    hasNextStage={hasNextStage}
                    onRestart={onRestart}
                    onNextStage={onNextStage}
                    onOpenInstall={onOpenInstall}
                  />
                )}
              </div>

              {/* Bottom Steering / 20°-55° Sweet-Spot Bar + Nitro + Restart */}
              <div
                style={{ gap: u(6), paddingLeft: u(6), paddingRight: u(6), paddingTop: u(7) }}
                className="z-10 flex items-center"
              >
                <button
                  type="button"
                  onClick={onRestart}
                  aria-label={t.demo.restartAria}
                  style={{ height: u(30), width: u(30) }}
                  className="flex shrink-0 cursor-pointer items-center justify-center rounded-full bg-white/12 text-white transition-colors hover:bg-white/22"
                >
                  <RotateCcw style={{ height: u(14), width: u(14) }} />
                </button>

                <div className="flex flex-1 flex-col gap-0.5">
                  <div className="relative h-2.5 w-full overflow-hidden rounded-full bg-white/12">
                    <div className="absolute inset-y-0 left-[18%] w-[18%] bg-amber-400/35" />
                    <div className="absolute inset-y-0 right-[18%] w-[18%] bg-amber-400/35" />
                    <div className="absolute inset-y-0 left-1/2 w-px -translate-x-1/2 bg-white/30" />
                    <div
                      className={cn(
                        'absolute top-1/2 h-2.5 w-2.5 -translate-x-1/2 -translate-y-1/2 rounded-full transition-colors',
                        hud.inSweetSpot
                          ? 'bg-amber-400 shadow-[0_0_8px_#fbbf24]'
                          : 'bg-sky-400',
                      )}
                      style={{ left: `${indicatorPct}%` }}
                    />
                  </div>
                  <div
                    style={{ fontSize: u(9.5) }}
                    className="flex items-center justify-between font-mono text-white/55"
                  >
                    <span>-25°</span>
                    <span className={hud.inSweetSpot ? 'font-bold text-amber-400' : 'text-white/75'}>
                      {Math.abs(Math.round(hud.slipDeg))}°
                    </span>
                    <span>+25°</span>
                  </div>
                </div>

                <button
                  type="button"
                  onClick={onTriggerNitro}
                  aria-label={t.demo.nitroLabel}
                  style={{ height: u(30), width: u(30) }}
                  className={cn(
                    'relative flex shrink-0 cursor-pointer items-center justify-center overflow-hidden rounded-full transition-all',
                    hud.isNitroReady || hud.isNitroActive
                      ? 'bg-sky-400 text-zinc-950 shadow-[0_0_12px_rgba(56,189,248,0.85)]'
                      : 'bg-white/10 text-white/55',
                  )}
                >
                  <Zap style={{ height: u(14), width: u(14) }} className="relative z-10" />
                  {!hud.isNitroReady && !hud.isNitroActive && (
                    <span
                      className="absolute inset-x-0 bottom-0 bg-sky-400/30"
                      style={{ height: `${Math.round(hud.nitroCharge * 100)}%` }}
                    />
                  )}
                </button>
              </div>

              <div
                style={{ borderRadius: u(68) }}
                className="pointer-events-none absolute inset-0 bg-gradient-to-tr from-transparent via-white/[0.02] to-white/[0.07]"
              />
            </div>

            {/* Digital Crown */}
            <div
              aria-hidden="true"
              style={{
                right: u(-14),
                top: u(90),
                height: u(80),
                width: u(16),
                borderTopRightRadius: u(6),
                borderBottomRightRadius: u(6),
                background: `repeating-linear-gradient(to bottom, #f4f4f5 0 ${u(3)}, #71717a ${u(3)} ${u(5)})`,
                backgroundPositionY: `${Math.round(crownAngleDeg * 0.4)}px`,
              }}
              className="absolute border border-black/25 shadow-[inset_-2px_0_3px_rgba(0,0,0,0.4),2px_4px_10px_rgba(0,0,0,0.2)]"
            />

            {/* Side Button */}
            <div
              aria-hidden="true"
              style={{
                right: u(-10),
                top: u(200),
                height: u(54),
                width: u(11),
                borderTopRightRadius: u(5),
                borderBottomRightRadius: u(5),
              }}
              className="absolute bg-gradient-to-b from-[#d4d4d8] to-[#52525b] shadow-[2px_3px_8px_rgba(0,0,0,0.25)]"
            />
          </div>
        </div>
      </div>
    </div>
  )
}
