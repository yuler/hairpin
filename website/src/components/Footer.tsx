import { Link, useLocation } from 'wouter'
import { useI18n } from '@/i18n/context'
import { SITE_CONFIG } from '@/lib/site-config'
import { useTheme } from '@/theme/context'

interface FooterProps {
  onOpenTestFlight?: () => void
}

export function Footer({ onOpenTestFlight }: FooterProps) {
  const { locale, setLocale, t } = useI18n()
  const { theme, toggleTheme } = useTheme()
  const [location, setLocation] = useLocation()

  const scrollToSection = (id: string) => {
    if (location !== '/') {
      setLocation('/')
      window.setTimeout(() => {
        document.getElementById(id)?.scrollIntoView({ behavior: 'smooth' })
      }, 60)
      return
    }
    document.getElementById(id)?.scrollIntoView({ behavior: 'smooth' })
  }

  const handleTestFlight = () => {
    if (SITE_CONFIG.links.testFlightUrl) {
      window.open(SITE_CONFIG.links.testFlightUrl, '_blank', 'noopener,noreferrer')
      return
    }
    onOpenTestFlight?.()
  }

  const linkCls =
    'cursor-pointer text-left text-xs text-[var(--dim)] no-underline transition-colors hover:text-[var(--fg)]'

  return (
    <footer className="bg-[var(--bg)]">
      <div className="mx-auto flex max-w-[1040px] flex-col gap-6 px-4 py-8 sm:px-6 lg:px-8">
        {/* Desktop & Tablet: 3 vertical columns */}
        <div className="hidden grid-cols-3 gap-6 sm:grid">
          <div className="flex flex-col gap-2">
            <h3 className="font-mono text-[11px] font-bold uppercase tracking-wider text-[var(--fg)]">
              {t.footer.colProduct}
            </h3>
            <button type="button" onClick={() => scrollToSection('features')} className={linkCls}>
              {t.footer.linkFeatures}
            </button>
            <button type="button" onClick={() => scrollToSection('quick-demo')} className={linkCls}>
              {t.footer.linkDemo}
            </button>
            <button type="button" onClick={handleTestFlight} className={linkCls}>
              {t.footer.linkTestFlight}
            </button>
          </div>

          <div className="flex flex-col gap-2">
            <h3 className="font-mono text-[11px] font-bold uppercase tracking-wider text-[var(--fg)]">
              {t.footer.colLegalSupport}
            </h3>
            <Link href="/privacy" className={linkCls}>
              {t.footer.linkPrivacy}
            </Link>
            <Link href="/terms" className={linkCls}>
              {t.footer.linkTerms}
            </Link>
            <a href={`mailto:${SITE_CONFIG.supportEmail}`} className={linkCls}>
              {t.footer.linkSupportPrefix} · {SITE_CONFIG.supportEmail}
            </a>
          </div>

          <div className="flex flex-col gap-2">
            <h3 className="font-mono text-[11px] font-bold uppercase tracking-wider text-[var(--fg)]">
              {t.footer.colOthers}
            </h3>
            <a
              href={SITE_CONFIG.links.githubUrl}
              target="_blank"
              rel="noopener noreferrer"
              className={linkCls}
            >
              {t.footer.linkGithub} ↗
            </a>
            <a
              href={SITE_CONFIG.links.xUrl}
              target="_blank"
              rel="noopener noreferrer"
              className={linkCls}
            >
              {t.footer.linkX} ↗
            </a>
            <a href={SITE_CONFIG.links.pressUrl} className={linkCls}>
              {t.footer.linkPress} ↗
            </a>
          </div>
        </div>

        {/* Mobile: 2 columns per row (Product / Legal / Support / Others) */}
        <div className="grid grid-cols-2 gap-x-4 gap-y-5 sm:hidden">
          <div className="flex flex-col gap-2">
            <h3 className="font-mono text-[11px] font-bold uppercase tracking-wider text-[var(--fg)]">
              {t.footer.colProduct}
            </h3>
            <button type="button" onClick={() => scrollToSection('features')} className={linkCls}>
              {t.footer.linkFeatures}
            </button>
            <button type="button" onClick={() => scrollToSection('quick-demo')} className={linkCls}>
              {t.footer.linkDemo}
            </button>
            <button type="button" onClick={handleTestFlight} className={linkCls}>
              {t.footer.linkTestFlight}
            </button>
          </div>

          <div className="flex flex-col gap-2">
            <h3 className="font-mono text-[11px] font-bold uppercase tracking-wider text-[var(--fg)]">
              {t.footer.colLegal}
            </h3>
            <Link href="/privacy" className={linkCls}>
              {t.footer.linkPrivacy}
            </Link>
            <Link href="/terms" className={linkCls}>
              {t.footer.linkTerms}
            </Link>
          </div>

          <div className="flex flex-col gap-2">
            <h3 className="font-mono text-[11px] font-bold uppercase tracking-wider text-[var(--fg)]">
              {t.footer.colSupport}
            </h3>
            <button type="button" onClick={() => scrollToSection('faq')} className={linkCls}>
              {t.footer.linkHelpFaq}
            </button>
            <a href={`mailto:${SITE_CONFIG.supportEmail}`} className={linkCls}>
              {t.footer.linkEmailSupport} ↗
            </a>
          </div>

          <div className="flex flex-col gap-2">
            <h3 className="font-mono text-[11px] font-bold uppercase tracking-wider text-[var(--fg)]">
              {t.footer.colOthers}
            </h3>
            <a
              href={SITE_CONFIG.links.githubUrl}
              target="_blank"
              rel="noopener noreferrer"
              className={linkCls}
            >
              {t.footer.linkGithub} ↗
            </a>
            <a
              href={SITE_CONFIG.links.xUrl}
              target="_blank"
              rel="noopener noreferrer"
              className={linkCls}
            >
              {t.footer.linkX} ↗
            </a>
          </div>
        </div>

        <div className="flex flex-wrap items-center justify-between gap-3 border-t border-[var(--line)] pt-4 text-xs text-[var(--dim)]">
          <div className="inline-flex items-center gap-2 font-semibold text-[var(--fg)]">
            <img
              src="/logo-rounded.png"
              alt={SITE_CONFIG.brandName}
              className="h-5 w-5 rounded-[4px]"
            />
            <span>
              {SITE_CONFIG.brandName} · © {SITE_CONFIG.copyrightYear}
            </span>
          </div>

          <div className="flex items-center gap-3">
            <button
              type="button"
              onClick={() => setLocale(locale === 'zh' ? 'en' : 'zh')}
              className="cursor-pointer transition-colors hover:text-[var(--fg)]"
            >
              🌐 {locale === 'zh' ? '中 / EN' : 'EN / 中'}
            </button>
            <span aria-hidden="true">·</span>
            <button
              type="button"
              onClick={toggleTheme}
              className="cursor-pointer transition-colors hover:text-[var(--fg)]"
            >
              ◐ {theme === 'dark' ? t.nav.dark : t.nav.light}
            </button>
          </div>
        </div>
      </div>
    </footer>
  )
}
