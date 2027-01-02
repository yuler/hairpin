import {
  ChevronLeft,
  ChevronRight,
  Gamepad2,
  Grid2x2,
  Maximize2,
  Minimize2,
  Volume2,
  VolumeX,
} from 'lucide-react'
import { Button } from '@/components/ui/button'
import type { StageSpec } from '@/game/types'
import { useI18n } from '@/i18n/context'
import { cn } from '@/lib/utils'

interface DemoToolbarProps {
  stage: StageSpec
  stageIdx: number
  totalPlayable: number
  clearedCount: number
  pickerOpen: boolean
  muted: boolean
  expanded: boolean
  mobileControllerOpen: boolean
  onPrevStage: () => void
  onNextStage: () => void
  onTogglePicker: () => void
  onToggleMuted: () => void
  onToggleMobileController: () => void
  onToggleExpanded: () => void
}

export function DemoToolbar({
  stage,
  stageIdx,
  totalPlayable,
  clearedCount,
  pickerOpen,
  muted,
  expanded,
  mobileControllerOpen,
  onPrevStage,
  onNextStage,
  onTogglePicker,
  onToggleMuted,
  onToggleMobileController,
  onToggleExpanded,
}: DemoToolbarProps) {
  const { locale, t } = useI18n()
  const d = t.demo
  const stageName = stage.names[locale]

  return (
    <div
      className={cn(
        'mb-5 flex shrink-0 flex-col gap-2.5 border-b border-[var(--line)] pb-4 sm:mb-7 sm:flex-row sm:flex-wrap sm:items-center sm:justify-between sm:gap-x-3 sm:pb-5',
        expanded && 'mb-3 pb-3 sm:mb-4 sm:pb-4',
      )}
    >
      <div className="flex min-w-0 items-center justify-between gap-2 sm:justify-start sm:gap-2.5">
        <div className="flex min-w-0 items-center gap-2 sm:gap-2.5">
          <span className="hidden shrink-0 items-center rounded-full border border-[var(--gold)]/35 bg-[var(--gold-soft)] px-2.5 py-1 font-mono text-[11px] font-bold text-[var(--gold-ink)] sm:inline-flex">
            {d.trialBadge}
          </span>
          <span className="truncate text-sm font-semibold text-[var(--fg)]">{stageName}</span>
        </div>

        {/* Mobile utility icons */}
        <div className="flex shrink-0 items-center gap-1.5 sm:hidden">
          <Button
            variant={muted ? 'surface' : 'primary'}
            size="icon"
            className="h-9 w-9 rounded-full"
            onClick={onToggleMuted}
            aria-label={muted ? d.unmuteAria : d.muteAria}
            aria-pressed={!muted}
          >
            {muted ? <VolumeX className="h-4 w-4" /> : <Volume2 className="h-4 w-4" />}
          </Button>
          {expanded && (
            <Button
              variant={mobileControllerOpen ? 'primary' : 'surface'}
              size="icon"
              className="h-9 w-9 rounded-full"
              onClick={onToggleMobileController}
              aria-label={mobileControllerOpen ? d.hideController : d.showController}
              aria-pressed={mobileControllerOpen}
            >
              <Gamepad2 className="h-4 w-4" />
            </Button>
          )}
          <Button
            variant="surface"
            size="icon"
            className="h-9 w-9 rounded-full"
            onClick={onToggleExpanded}
            aria-label={expanded ? d.exitFullscreenLabel : d.fullscreenLabel}
          >
            {expanded ? <Minimize2 className="h-4 w-4" /> : <Maximize2 className="h-4 w-4" />}
          </Button>
        </div>
      </div>

      <div className="flex items-center gap-1.5 sm:flex-wrap">
        <Button
          variant="surface"
          size="sm"
          className="h-9 w-9 shrink-0 rounded-full p-0 sm:h-8 sm:w-auto sm:px-2.5"
          onClick={onPrevStage}
          disabled={stageIdx === 0}
          aria-label={d.prevTrackAria}
        >
          <ChevronLeft className="h-4 w-4 sm:h-3.5 sm:w-3.5" />
        </Button>

        <Button
          variant={pickerOpen ? 'primary' : 'surface'}
          size="sm"
          className="h-9 flex-1 rounded-full px-3 sm:h-8 sm:flex-none sm:px-3.5"
          onClick={onTogglePicker}
          aria-expanded={pickerOpen}
        >
          <Grid2x2 className="h-3.5 w-3.5 shrink-0" />
          <span>{d.stagesCountLabel(clearedCount, totalPlayable)}</span>
        </Button>

        <Button
          variant="surface"
          size="sm"
          className="h-9 w-9 shrink-0 rounded-full p-0 sm:h-8 sm:w-auto sm:px-2.5"
          onClick={onNextStage}
          aria-label={d.nextTrackAria}
        >
          <ChevronRight className="h-4 w-4 sm:h-3.5 sm:w-3.5" />
        </Button>

        <Button
          variant={muted ? 'surface' : 'primary'}
          size="sm"
          className="hidden h-8 rounded-full sm:inline-flex sm:px-3"
          onClick={onToggleMuted}
          aria-label={muted ? d.unmuteAria : d.muteAria}
          aria-pressed={!muted}
        >
          {muted ? <VolumeX className="h-3.5 w-3.5" /> : <Volume2 className="h-3.5 w-3.5" />}
        </Button>

        <Button
          variant="surface"
          size="sm"
          className="hidden h-8 rounded-full sm:inline-flex sm:px-3.5"
          onClick={onToggleExpanded}
          aria-label={expanded ? d.exitFullscreenLabel : d.fullscreenLabel}
        >
          {expanded ? <Minimize2 className="h-3.5 w-3.5" /> : <Maximize2 className="h-3.5 w-3.5" />}
          <span>{expanded ? d.exitFullscreenLabel : d.fullscreenLabel}</span>
        </Button>
      </div>
    </div>
  )
}
