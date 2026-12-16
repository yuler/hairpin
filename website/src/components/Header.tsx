import { Check, ChevronDown, Globe, Menu as MenuIcon, Moon, Sun } from 'lucide-react'
import { useState } from 'react'
import { Link, useLocation } from 'wouter'
import { Button } from '@/components/ui/button'
import { Dialog, DialogContent, DialogTitle } from '@/components/ui/dialog'
import { Menu, MenuContent, MenuItem, MenuTrigger } from '@/components/ui/menu'
import { useI18n } from '@/i18n/context'
import { SITE_CONFIG } from '@/lib/site-config'
import { useTheme } from '@/theme/context'

export function Header() {
  const { locale, setLocale, t } = useI18n()
  const { theme, toggleTheme } = useTheme()
  const [location, setLocation] = useLocation()
  const [drawerOpen, setDrawerOpen] = useState(false)

  const isHome = location === '/'

  const handleAnchorClick = (hash: string) => {
    setDrawerOpen(false)
    if (!isHome) {
      setLocation('/')
      window.setTimeout(() => {
        document.getElementById(hash)?.scrollIntoView({ behavior: 'smooth' })
      }, 60)
      return
    }
    document.getElementById(hash)?.scrollIntoView({ behavior: 'smooth' })
  }

  return (
    <header className="sticky top-0 z-40 border-b border-[var(--line-strong)] bg-[var(--bg)]/95 backdrop-blur-sm">
      <div className="mx-auto flex h-14 max-w-[1040px] items-center justify-between gap-4 px-4 sm:px-6 lg:px-8">
        <Link
          href="/"
          className="inline-flex items-center gap-2 text-sm font-bold tracking-tight text-[var(--fg)] no-underline"
        >
          <img
            src="/logo-rounded.png"
            alt={SITE_CONFIG.brandName}
            className="h-6 w-6 rounded-[5px] object-cover"
          />
          <span>{SITE_CONFIG.brandName}</span>
        </Link>

        <nav aria-label="Primary" className="hidden items-center gap-6 text-xs font-medium text-[var(--dim)] md:flex">
          <button
            type="button"
            onClick={() => handleAnchorClick('features')}
            className="cursor-pointer transition-colors hover:text-[var(--fg)]"
          >
            {t.nav.features}
          </button>
          <button
            type="button"
            onClick={() => handleAnchorClick('testimonials')}
            className="cursor-pointer transition-colors hover:text-[var(--fg)]"
          >
            {t.nav.testimonials}
          </button>
          <button
            type="button"
            onClick={() => handleAnchorClick('faq')}
            className="cursor-pointer transition-colors hover:text-[var(--fg)]"
          >
            {t.nav.faq}
          </button>
        </nav>

        <div className="hidden items-center gap-2 md:flex">
          <Menu>
            <MenuTrigger
              aria-label={t.nav.languageLabel}
              className="inline-flex h-8 cursor-pointer items-center gap-1.5 rounded-[5px] border border-[var(--line-strong)] bg-[var(--surface)] px-2.5 text-xs font-semibold text-[var(--fg)] transition-colors hover:bg-[var(--fill)] focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring"
            >
              <Globe className="h-3.5 w-3.5 text-[var(--dim)]" />
              <span>{locale === 'zh' ? '中文' : 'EN'}</span>
              <ChevronDown className="h-3 w-3 text-[var(--dim)]" />
            </MenuTrigger>
            <MenuContent>
              <MenuItem onClick={() => setLocale('en')}>
                <span>English</span>
                {locale === 'en' && <Check className="h-3.5 w-3.5 text-[var(--pri)]" />}
              </MenuItem>
              <MenuItem onClick={() => setLocale('zh')}>
                <span>简体中文</span>
                {locale === 'zh' && <Check className="h-3.5 w-3.5 text-[var(--pri)]" />}
              </MenuItem>
            </MenuContent>
          </Menu>

          <Button
            variant="surface"
            size="icon"
            onClick={toggleTheme}
            aria-label={t.nav.themeLabel}
            title={t.nav.themeLabel}
          >
            {theme === 'dark' ? <Sun className="h-3.5 w-3.5" /> : <Moon className="h-3.5 w-3.5" />}
          </Button>
        </div>

        <div className="flex items-center md:hidden">
          <Button
            variant="surface"
            size="icon"
            onClick={() => setDrawerOpen(true)}
            aria-label={t.nav.menuOpen}
          >
            <MenuIcon className="h-4 w-4" />
          </Button>
        </div>
      </div>

      <Dialog open={drawerOpen} onOpenChange={setDrawerOpen}>
        <DialogContent className="top-4 translate-y-0 p-4">
          <DialogTitle className="flex items-center gap-2 text-sm">
            <img
              src="/logo-rounded.png"
              alt={SITE_CONFIG.brandName}
              className="h-5 w-5 rounded-[4px]"
            />
            <span>{SITE_CONFIG.brandName}</span>
          </DialogTitle>

          <div className="mt-4 flex flex-col divide-y divide-[var(--line)] border-y border-[var(--line)]">
            <button
              type="button"
              onClick={() => handleAnchorClick('features')}
              className="cursor-pointer py-3 text-left text-sm font-medium text-[var(--fg)]"
            >
              {t.nav.features}
            </button>
            <button
              type="button"
              onClick={() => handleAnchorClick('testimonials')}
              className="cursor-pointer py-3 text-left text-sm font-medium text-[var(--fg)]"
            >
              {t.nav.testimonials}
            </button>
            <button
              type="button"
              onClick={() => handleAnchorClick('faq')}
              className="cursor-pointer py-3 text-left text-sm font-medium text-[var(--fg)]"
            >
              {t.nav.faq}
            </button>
          </div>

          <div className="mt-4 flex items-center justify-between gap-2">
            <div className="inline-flex rounded-[6px] border border-[var(--line-strong)] bg-[var(--surface)] p-0.5">
              <button
                type="button"
                onClick={() => setLocale('en')}
                className={`cursor-pointer rounded-[4px] px-2.5 py-1 text-xs font-semibold ${
                  locale === 'en' ? 'bg-[var(--pri)] text-[var(--pri-fg)]' : 'text-[var(--dim)]'
                }`}
              >
                EN
              </button>
              <button
                type="button"
                onClick={() => setLocale('zh')}
                className={`cursor-pointer rounded-[4px] px-2.5 py-1 text-xs font-semibold ${
                  locale === 'zh' ? 'bg-[var(--pri)] text-[var(--pri-fg)]' : 'text-[var(--dim)]'
                }`}
              >
                中文
              </button>
            </div>

            <Button variant="surface" size="sm" onClick={toggleTheme} aria-label={t.nav.themeLabel}>
              {theme === 'dark' ? <Sun className="h-3.5 w-3.5" /> : <Moon className="h-3.5 w-3.5" />}
              <span>{theme === 'dark' ? t.nav.light : t.nav.dark}</span>
            </Button>
          </div>
        </DialogContent>
      </Dialog>
    </header>
  )
}
