import { ArrowUpRight, Star } from 'lucide-react'
import type { RunSummary, StageSpec } from '@/game/types'
import { useI18n } from '@/i18n/context'

const u = (px: number) => `calc(${px} * 100cqw / 352)`

function TraceSilhouette({ trace }: { trace: RunSummary['trace'] }) {
  if (trace.length < 3) return null
  let minX = Infinity
  let maxX = -Infinity
  let minY = Infinity
  let maxY = -Infinity
  for (const p of trace) {
    if (p.x < minX) minX = p.x
    if (p.x > maxX) maxX = p.x
    if (p.y < minY) minY = p.y
    if (p.y > maxY) maxY = p.y
  }
  const spanX = Math.max(20, maxX - minX)
  const spanY = Math.max(20, maxY - minY)
  const scale = Math.min(116 / spanX, 46 / spanY)
  const ox = (128 - spanX * scale) / 2
  const oy = (54 - spanY * scale) / 2

  const d = trace
    .map((p, i) => {
      const x = ox + (p.x - minX) * scale
      const y = oy + (p.y - minY) * scale
      return `${i === 0 ? 'M' : 'L'}${x.toFixed(1)} ${y.toFixed(1)}`
    })
    .join(' ')

  return (
    <svg viewBox="0 0 128 54" className="h-11 w-full" aria-hidden="true">
      <path d={d} fill="none" stroke="#38bdf8" strokeWidth="2.2" strokeLinecap="round" strokeLinejoin="round" />
    </svg>
  )
}

interface RunResultOverlayProps {
  result: RunSummary
  stage: StageSpec
  hasNextStage: boolean
  onRestart: () => void
  onNextStage: () => void
  onOpenInstall: () => void
}

export function RunResultOverlay({
  result,
  stage,
  hasNextStage,
  onRestart,
  onNextStage,
  onOpenInstall,
}: RunResultOverlayProps) {
  const { locale, t } = useI18n()

  return (
    <div
      data-testid="run-result-card"
      style={{ padding: u(12) }}
      className="absolute inset-0 z-20 flex flex-col justify-between bg-zinc-950/94 text-white backdrop-blur-xs"
    >
      <div>
        <div className="flex items-center justify-between">
          <span
            style={{ fontSize: u(11) }}
            className="font-mono font-bold uppercase tracking-wider text-sky-400"
          >
            {result.runMode === 'scoreAttack30s'
              ? t.demo.result.titleDaily
              : t.demo.result.titleTrial}
          </span>
          <span className="inline-flex items-center gap-0.5">
            {[1, 2, 3].map((s) => (
              <Star
                key={s}
                style={{ width: u(13), height: u(13) }}
                className={
                  result.starsEarned >= s
                    ? 'fill-amber-400 text-amber-400'
                    : 'text-white/20'
                }
              />
            ))}
          </span>
        </div>

        <p style={{ fontSize: u(12) }} className="mt-0.5 truncate font-semibold text-white/90">
          {stage.names[locale]}
        </p>

        <div className="my-1.5 rounded-xl border border-white/10 bg-black/70 px-2 py-1">
          <TraceSilhouette trace={result.trace} />
        </div>

        <div className="grid grid-cols-3 gap-1.5 font-mono">
          <div className="rounded-lg bg-white/8 p-1.5 text-center">
            <div style={{ fontSize: u(9) }} className="text-white/55">
              {result.runMode === 'timeTrial' ? t.demo.result.time : t.demo.result.score}
            </div>
            <div style={{ fontSize: u(12.5) }} className="font-bold text-amber-400">
              {result.runMode === 'timeTrial'
                ? `${result.elapsedTime.toFixed(1)}s`
                : result.score}
            </div>
          </div>
          <div className="rounded-lg bg-white/8 p-1.5 text-center">
            <div style={{ fontSize: u(9) }} className="text-white/55">
              {t.demo.result.maxCombo}
            </div>
            <div style={{ fontSize: u(12.5) }} className="font-bold text-white">
              x{result.maxCombo}
            </div>
          </div>
          <div className="rounded-lg bg-white/8 p-1.5 text-center">
            <div style={{ fontSize: u(9) }} className="text-white/55">
              {t.demo.result.apexes}
            </div>
            <div style={{ fontSize: u(12.5) }} className="font-bold text-sky-400">
              {result.apexCount}
            </div>
          </div>
        </div>
      </div>

      <div className="flex flex-col gap-1.5">
        <div className="flex gap-1.5">
          <button
            type="button"
            onClick={onRestart}
            style={{ height: u(30), fontSize: u(11.5) }}
            className="flex-1 cursor-pointer rounded-full bg-white/14 font-semibold text-white hover:bg-white/22"
          >
            {t.demo.result.retry}
          </button>
          {hasNextStage && (
            <button
              type="button"
              onClick={onNextStage}
              style={{ height: u(30), fontSize: u(11.5) }}
              className="flex-1 cursor-pointer rounded-full bg-amber-400 font-bold text-zinc-950 hover:opacity-90"
            >
              {t.demo.result.nextStage}
            </button>
          )}
        </div>

        <button
          type="button"
          onClick={onOpenInstall}
          style={{ height: u(30), fontSize: u(10.5) }}
          className="inline-flex w-full cursor-pointer items-center justify-center gap-1 rounded-full bg-sky-500 font-semibold text-white hover:bg-sky-400"
        >
          <span className="truncate">{t.demo.result.ctaWatch}</span>
          <ArrowUpRight className="h-3 w-3 shrink-0" />
        </button>
      </div>
    </div>
  )
}
