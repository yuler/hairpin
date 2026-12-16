import { createContext, useContext, useEffect, useState, type ReactNode } from 'react'
import { MESSAGES, type Locale, type Messages } from './messages'

const STORAGE_KEY = 'hairpin.website.locale'

interface I18nContextValue {
  locale: Locale
  setLocale: (locale: Locale) => void
  t: Messages
}

const I18nContext = createContext<I18nContextValue | null>(null)

export function detectBrowserLocale(): Locale {
  if (typeof navigator === 'undefined') return 'en'
  const langs = navigator.languages?.length ? navigator.languages : [navigator.language]
  for (const lang of langs) {
    if (lang && lang.toLowerCase().startsWith('zh')) {
      return 'zh'
    }
  }
  return 'en'
}

function getInitialLocale(): Locale {
  if (typeof window === 'undefined') return 'en'
  try {
    const saved = window.localStorage.getItem(STORAGE_KEY)
    if (saved === 'en' || saved === 'zh') return saved
  } catch {
    // Ignore storage errors
  }
  return detectBrowserLocale()
}

export function I18nProvider({ children }: { children: ReactNode }) {
  const [locale, setLocaleState] = useState<Locale>(getInitialLocale)

  useEffect(() => {
    document.documentElement.lang = locale === 'zh' ? 'zh-CN' : 'en'
    try {
      window.localStorage.setItem(STORAGE_KEY, locale)
    } catch {
      // Ignore storage errors
    }
  }, [locale])

  const setLocale = (next: Locale) => setLocaleState(next)

  return (
    <I18nContext.Provider value={{ locale, setLocale, t: MESSAGES[locale] }}>
      {children}
    </I18nContext.Provider>
  )
}

export function useI18n() {
  const ctx = useContext(I18nContext)
  if (!ctx) throw new Error('useI18n must be used within I18nProvider')
  return ctx
}
