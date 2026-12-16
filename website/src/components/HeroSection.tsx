import { ArrowDownToLine, Play } from 'lucide-react'
import { lazy, Suspense, useState } from 'react'
import { QuickReactionDemo } from '@/components/QuickReactionDemo'
import { Button } from '@/components/ui/button'
import {
  Dialog,
  DialogClose,
  DialogContent,
  DialogDescription,
  DialogTitle,
} from '@/components/ui/dialog'
import { useI18n } from '@/i18n/context'
import { SITE_CONFIG } from '@/lib/site-config'

const VideoDemoDialog = lazy(() =>
  import('@/components/VideoDemoDialog').then(m => ({ default: m.VideoDemoDialog })),
)

interface HeroSectionProps {
  onOpenTestFlight?: () => void
  testFlightOpen: boolean
  setTestFlightOpen: (open: boolean) => void
}

export function HeroSection({ testFlightOpen, setTestFlightOpen }: HeroSectionProps) {
  const { t } = useI18n()
  const [videoOpen, setVideoOpen] = useState(false)

  const handleTestFlightClick = () => {
    if (SITE_CONFIG.links.testFlightUrl) {
      window.open(SITE_CONFIG.links.testFlightUrl, '_blank', 'noopener,noreferrer')
      return
    }
    setTestFlightOpen(true)
  }

  return (
    <section className="border-b border-[var(--line-strong)]">
      <div className="mx-auto max-w-[1040px] px-4 py-10 sm:px-6 sm:py-12 lg:px-8 lg:py-16">
        <div className="grid grid-cols-1 items-center gap-8 lg:grid-cols-[1fr_1.05fr] lg:gap-10">
          <div className="flex flex-col items-start gap-4">
            <span className="font-mono text-[11px] font-bold uppercase tracking-[0.1em] text-[var(--pri)]">
              {t.hero.eyebrow}
            </span>

            <h1 className="text-3xl font-extrabold leading-[1.12] tracking-[-0.025em] text-[var(--fg)] sm:text-4xl lg:text-[42px]">
              {t.hero.titleLine1}
              <br />
              {t.hero.titleLine2}
            </h1>

            <p className="max-w-lg text-sm leading-relaxed text-[var(--dim)] sm:text-[15px]">
              {t.hero.description}
            </p>

            <div className="flex w-full flex-col gap-2.5 pt-1 sm:w-auto sm:flex-row sm:flex-wrap">
              <Button variant="primary" onClick={handleTestFlightClick} className="w-full sm:w-auto">
                <ArrowDownToLine className="h-4 w-4" />
                <span>{t.hero.ctaTestFlight}</span>
              </Button>
              <Button variant="ghost" onClick={() => setVideoOpen(true)} className="w-full sm:w-auto">
                <Play className="h-3.5 w-3.5" />
                <span>{t.hero.ctaWatchVideo}</span>
              </Button>
            </div>

            <div className="flex items-center gap-2 font-mono text-xs text-[var(--dim)]">
              <span>{t.hero.metaPlatform}</span>
              <span aria-hidden="true">·</span>
              <span>{t.hero.metaChannel}</span>
            </div>
          </div>

          <QuickReactionDemo />
        </div>
      </div>

      {videoOpen && (
        <Suspense fallback={null}>
          <VideoDemoDialog open={videoOpen} onOpenChange={setVideoOpen} />
        </Suspense>
      )}

      <Dialog open={testFlightOpen} onOpenChange={setTestFlightOpen}>
        <DialogContent>
          <span className="inline-block rounded-[4px] border border-[var(--pri)]/40 bg-[var(--acc)] px-2 py-0.5 font-mono text-[10px] font-bold uppercase tracking-wider text-[var(--acc-fg)]">
            {t.hero.testFlightDialogBadge}
          </span>
          <DialogTitle className="mt-3">{t.hero.testFlightDialogTitle}</DialogTitle>
          <DialogDescription>{t.hero.testFlightDialogDesc}</DialogDescription>
          <div className="mt-5 flex justify-end gap-2">
            <a
              href={SITE_CONFIG.links.githubUrl}
              target="_blank"
              rel="noopener noreferrer"
              className="inline-flex h-9 items-center justify-center rounded-[6px] border border-[var(--line-strong)] bg-[var(--surface)] px-3.5 text-xs font-semibold text-[var(--fg)] no-underline transition-colors hover:bg-[var(--fill)]"
            >
              GitHub ↗
            </a>
            <DialogClose
              render={
                <Button variant="primary" size="sm" className="h-9 px-4">
                  {t.hero.testFlightDialogClose}
                </Button>
              }
            />
          </div>
        </DialogContent>
      </Dialog>
    </section>
  )
}
