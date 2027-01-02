import { ArrowUpRight, Flame, Lock, Star, X } from 'lucide-react'
import { CAMPAIGN_CHAPTERS, getChapterPalette } from '@/game/tracks'
import type { RecordsMap } from '@/game/storage'
import type { StageSpec } from '@/game/types'
import { useI18n } from '@/i18n/context'
import { cn } from '@/lib/utils'

interface TrackPickerOverlayProps {
  open: boolean
  expanded: boolean
  stages: readonly StageSpec[]
  activeStageId: string
  records: RecordsMap
  onClose: () => void
  onSelectStage: (index: number) => void
  onOpenUnlock: () => void
}

export function TrackPickerOverlay({
  open,
  expanded,
  stages,
  activeStageId,
  records,
  onClose,
  onSelectStage,
  onOpenUnlock,
}: TrackPickerOverlayProps) {
  const { locale, t } = useI18n()
  if (!open) return null

  const p = t.demo.picker
  const dailyStage = stages[0]
  const showcaseStages = stages.slice(1)
  const dailyRec = records[dailyStage.id]

  return (
    <div
      data-testid="track-picker-panel"
      className={cn(
        'mb-6 rounded-3xl border border-[var(--line-strong)] bg-[var(--bg)] p-4 shadow-lg sm:p-5',
        expanded && 'absolute inset-x-0 top-0 z-30 max-h-[82%] overflow-y-auto shadow-2xl',
      )}
    >
      <div className="mb-4 flex items-center justify-between gap-2">
        <h3 className="text-sm font-bold tracking-tight text-[var(--fg)]">{p.title}</h3>
        <button
          type="button"
          onClick={onClose}
          aria-label="Close"
          className="inline-flex h-7 w-7 cursor-pointer items-center justify-center rounded-full border border-[var(--line)] bg-[var(--surface)] text-[var(--dim)] hover:text-[var(--fg)]"
        >
          <X className="h-3.5 w-3.5" />
        </button>
      </div>

      {/* Daily Touge */}
      <p className="mb-2 font-mono text-[11px] font-bold uppercase tracking-wider text-[var(--dim)]">
        {p.dailyHeading}
      </p>
      <button
        type="button"
        onClick={() => onSelectStage(0)}
        className={cn(
          'mb-5 flex w-full cursor-pointer items-center justify-between gap-3 rounded-2xl border p-3.5 text-left transition-all',
          activeStageId === dailyStage.id
            ? 'border-[var(--cyan)] bg-[var(--cyan-soft)]'
            : 'border-[var(--line)] bg-[var(--surface)] hover:border-[var(--line-strong)]',
        )}
      >
        <div className="flex items-center gap-3">
          <span className="flex h-9 w-9 items-center justify-center rounded-xl bg-zinc-900 text-amber-400">
            <Flame className="h-4 w-4" />
          </span>
          <div>
            <p className="text-sm font-bold text-[var(--fg)]">{dailyStage.names[locale]}</p>
            <p className="text-xs text-[var(--dim)]">{dailyStage.subtitles[locale]}</p>
          </div>
        </div>
        {dailyRec ? (
          <span className="font-mono text-xs font-bold text-[var(--gold-ink)]">
            {p.bestLabel} {dailyRec.bestScore}
          </span>
        ) : (
          <span className="rounded-full bg-zinc-900 px-2.5 py-1 font-mono text-[10px] font-bold text-sky-400">
            {t.demo.dailyTag}
          </span>
        )}
      </button>

      {/* 5 Playable Showcase Stages */}
      <p className="mb-2 font-mono text-[11px] font-bold uppercase tracking-wider text-[var(--dim)]">
        {p.showcaseHeading}
      </p>
      <div className="mb-5 grid gap-2 sm:grid-cols-2 lg:grid-cols-3">
        {showcaseStages.map((stage, idx) => {
          const rec = records[stage.id]
          const pal = getChapterPalette(stage.chapterId)
          const selected = activeStageId === stage.id
          return (
            <button
              key={stage.id}
              type="button"
              onClick={() => onSelectStage(idx + 1)}
              className={cn(
                'flex cursor-pointer flex-col gap-1.5 rounded-2xl border p-3 text-left transition-all',
                selected
                  ? 'border-[var(--cyan)] bg-[var(--cyan-soft)]'
                  : 'border-[var(--line)] bg-[var(--surface)] hover:border-[var(--line-strong)]',
              )}
            >
              <div className="flex items-center justify-between gap-2">
                <span className="inline-flex items-center gap-1.5 text-xs font-bold text-[var(--fg)]">
                  <span
                    className="inline-block h-2 w-2 rounded-full"
                    style={{ backgroundColor: pal.accent }}
                  />
                  {stage.names[locale]}
                </span>
                <span className="inline-flex items-center gap-0.5 text-amber-400">
                  {[1, 2, 3].map((s) => (
                    <Star
                      key={s}
                      className={cn(
                        'h-3 w-3',
                        rec && rec.stars >= s ? 'fill-amber-400 text-amber-400' : 'text-[var(--line-strong)]',
                      )}
                    />
                  ))}
                </span>
              </div>
              <p className="text-[11px] text-[var(--dim)]">{stage.subtitles[locale]}</p>
              {rec?.bestTime != null && (
                <span className="font-mono text-[10px] font-semibold text-[var(--dim)]">
                  {p.bestLabel}: {rec.bestTime.toFixed(1)}s
                </span>
              )}
            </button>
          )
        })}
      </div>

      {/* Locked Campaign Chapters (Levels 6–100) */}
      <div className="flex flex-wrap items-center justify-between gap-2">
        <div>
          <p className="font-mono text-[11px] font-bold uppercase tracking-wider text-[var(--dim)]">
            {p.campaignHeading}
          </p>
          <p className="text-xs text-[var(--dim)]">{p.campaignNote}</p>
        </div>
        <button
          type="button"
          onClick={onOpenUnlock}
          className="inline-flex cursor-pointer items-center gap-1 rounded-full bg-[var(--pri)] px-3.5 py-1.5 text-xs font-semibold text-[var(--pri-fg)] transition-opacity hover:opacity-90"
        >
          <span>{p.unlockCta}</span>
          <ArrowUpRight className="h-3.5 w-3.5" />
        </button>
      </div>

      <div className="mt-3 grid grid-cols-2 gap-2 sm:grid-cols-5">
        {CAMPAIGN_CHAPTERS.map((ch) => (
          <button
            key={ch.id}
            type="button"
            onClick={onOpenUnlock}
            className="flex cursor-pointer flex-col gap-1 rounded-xl border border-dashed border-[var(--line-strong)] bg-[var(--surface)]/70 p-2.5 text-left transition-colors hover:border-[var(--gold)]"
          >
            <div className="flex items-center justify-between">
              <span className="font-mono text-[10px] font-bold" style={{ color: ch.palette.accent }}>
                {ch.badge} · L{ch.startLevel}–{ch.endLevel}
              </span>
              <Lock className="h-3 w-3 text-[var(--dim)]" />
            </div>
            <span className="truncate text-xs font-semibold text-[var(--fg)]">
              {ch.names[locale]}
            </span>
          </button>
        ))}
      </div>
    </div>
  )
}
