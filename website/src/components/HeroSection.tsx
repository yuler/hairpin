import { ArrowUpRight, QrCode, Watch } from 'lucide-react'
import { InteractiveWatchDemo } from '@/components/demo/InteractiveWatchDemo'
import { Button } from '@/components/ui/button'
import { useI18n } from '@/i18n/context'
import { SITE_CONFIG } from '@/lib/site-config'

interface HeroSectionProps {
  onOpenInstall: (mode: 'install' | 'unlock') => void
}

export function HeroSection({ onOpenInstall }: HeroSectionProps) {
  const { t } = useI18n()

  return (
    <section className="mx-auto max-w-5xl px-4 pt-12 pb-16 sm:px-8 sm:pt-18">
      <div className="mx-auto max-w-3xl text-center">
        <div className="mb-5 flex flex-wrap items-center justify-center gap-2">
          <span className="inline-flex items-center rounded-full border border-[var(--cyan)]/35 bg-[var(--cyan-soft)] px-3 py-1 text-xs font-semibold text-[var(--acc-fg)]">
            {t.hero.badgeBeta}
          </span>
          <span className="inline-flex items-center gap-1.5 rounded-full border border-[var(--line-strong)] bg-[var(--surface)] px-3 py-1 text-xs font-semibold text-[var(--dim)]">
            <Watch className="h-3.5 w-3.5 text-[var(--fg)]" />
            <span>{t.hero.badgePlatforms}</span>
          </span>
        </div>

        <h1 className="text-4xl font-extrabold tracking-tight text-[var(--fg)] sm:text-6xl sm:leading-[1.08]">
          {t.hero.titleLine1}
          <span className="block text-[var(--dim)] sm:inline">{t.hero.titleLine2}</span>
        </h1>

        <p className="mx-auto mt-5 max-w-2xl text-base leading-7 text-[var(--dim)] sm:text-xl sm:leading-8">
          {t.hero.subtitleBefore}
          <strong className="font-semibold text-[var(--fg)]">{t.hero.subtitleHighlight}</strong>
          {t.hero.subtitleAfter}
        </p>

        <div className="mt-8 flex flex-wrap items-center justify-center gap-3">
          <a
            href={SITE_CONFIG.links.testFlightUrl}
            target="_blank"
            rel="noopener noreferrer"
            className="inline-flex h-12 w-full items-center justify-center gap-2 rounded-full bg-[var(--pri)] px-7 text-[15px] font-semibold text-[var(--pri-fg)] shadow-sm transition-all hover:opacity-90 active:scale-[0.98] sm:w-auto"
          >
            <span>{t.hero.ctaPrimary}</span>
            <ArrowUpRight className="h-4 w-4" />
          </a>

          <Button
            variant="surface"
            onClick={() => onOpenInstall('install')}
            className="hidden h-12 rounded-full px-6 text-[15px] sm:inline-flex"
          >
            <QrCode className="h-4 w-4" />
            <span>{t.hero.ctaQr}</span>
          </Button>
        </div>

        <p className="mt-4 font-mono text-xs text-[var(--dim)]">{t.hero.metaLine}</p>
      </div>

      {/* Full-width Interactive 3D Apple Watch Drift Stage */}
      <div className="mt-10 sm:mt-12">
        <InteractiveWatchDemo onOpenInstall={onOpenInstall} />
      </div>
    </section>
  )
}
