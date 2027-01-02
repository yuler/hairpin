import { Link, useLocation } from 'wouter'
import { useI18n } from '@/i18n/context'
import { SITE_CONFIG } from '@/lib/site-config'
import { useTheme } from '@/theme/context'

export function Footer() {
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

  const linkCls =
    'cursor-pointer text-left text-xs text-[var(--dim)] no-underline transition-colors hover:text-[var(--fg)]'

  return (
    <footer className="border-t border-[var(--line)] bg-[var(--surface)]">
      <div className="mx-auto flex max-w-5xl flex-col gap-6 px-4 py-10 sm:px-8">
        <div className="grid grid-cols-2 gap-6 sm:grid-cols-3">
          <div className="flex flex-col gap-2.5">
            <h3 className="font-mono text-[11px] font-bold uppercase tracking-wider text-[var(--fg)]">
              {t.footer.colProduct}
            </h3>
            <button type="button" onClick={() => scrollToSection('demo')} className={linkCls}>
              {t.footer.linkDemo}
            </button>
            <button type="button" onClick={() => scrollToSection('controls')} className={linkCls}>
              {t.footer.linkControls}
            </button>
            <button type="button" onClick={() => scrollToSection('features')} className={linkCls}>
              {t.footer.linkFeatures}
            </button>
            <a
              href={SITE_CONFIG.links.testFlightUrl}
              target="_blank"
              rel="noopener noreferrer"
              className={linkCls}
            >
              {t.footer.linkTestFlight} ↗
            </a>
          </div>

          <div className="flex flex-col gap-2.5">
            <h3 className="font-mono text-[11px] font-bold uppercase tracking-wider text-[var(--fg)]">
              {t.footer.colLegalSupport}
            </h3>
            <Link href="/privacy" className={linkCls}>
              {t.footer.linkPrivacy}
            </Link>
            <Link href="/terms" className={linkCls}>
              {t.footer.linkTerms}
            </Link>
            <button type="button" onClick={() => scrollToSection('faq')} className={linkCls}>
              {t.footer.linkFaq}
            </button>
            <a href={`mailto:${SITE_CONFIG.supportEmail}`} className={linkCls}>
              {t.footer.linkEmail} · {SITE_CONFIG.supportEmail}
            </a>
          </div>

          <div className="col-span-2 flex flex-col gap-2.5 sm:col-span-1">
            <h3 className="font-mono text-[11px] font-bold uppercase tracking-wider text-[var(--fg)]">
              {t.footer.colCommunity}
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
              href={SITE_CONFIG.links.issuesUrl}
              target="_blank"
              rel="noopener noreferrer"
              className={linkCls}
            >
              {t.footer.linkIssues} ↗
            </a>
          </div>
        </div>

        <div className="flex flex-wrap items-center justify-between gap-3 border-t border-[var(--line)] pt-5 text-xs text-[var(--dim)]">
          <div className="inline-flex items-center gap-2 font-semibold text-[var(--fg)]">
            <img src="/logo-rounded.png" alt={SITE_CONFIG.brandName} className="h-5 w-5 rounded-md" />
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
