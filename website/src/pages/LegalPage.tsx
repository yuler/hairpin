import { ArrowLeft } from 'lucide-react'
import { Link } from 'wouter'
import { useI18n } from '@/i18n/context'

interface LegalPageProps {
  kind: 'privacy' | 'terms'
}

export function LegalPage({ kind }: LegalPageProps) {
  const { t } = useI18n()
  const isPrivacy = kind === 'privacy'
  const eyebrow = isPrivacy ? t.legal.privacyEyebrow : t.legal.termsEyebrow
  const title = isPrivacy ? t.legal.privacyTitle : t.legal.termsTitle
  const sections = isPrivacy ? t.legal.privacySections : t.legal.termsSections

  return (
    <main className="border-b border-[var(--line-strong)]">
      <div className="mx-auto max-w-[760px] px-4 py-10 sm:px-6 sm:py-14">
        <Link
          href="/"
          className="inline-flex items-center gap-1.5 text-xs font-semibold text-[var(--dim)] no-underline transition-colors hover:text-[var(--fg)]"
        >
          <ArrowLeft className="h-3.5 w-3.5" />
          <span>{t.nav.backHome}</span>
        </Link>

        <div className="mt-6 flex flex-col gap-2">
          <span className="font-mono text-[11px] font-bold uppercase tracking-[0.1em] text-[var(--pri)]">
            {eyebrow}
          </span>
          <h1 className="text-2xl font-extrabold tracking-tight text-[var(--fg)] sm:text-3xl">
            {title}
          </h1>
          <span className="font-mono text-xs text-[var(--dim)]">{t.legal.updatedLabel}</span>
        </div>

        <div className="mt-6 rounded-[6px] border border-dashed border-[var(--pri)]/50 bg-[var(--acc)]/50 p-4 text-xs leading-relaxed text-[var(--fg)]">
          {t.legal.placeholderBanner}
        </div>

        <div className="mt-8 flex flex-col gap-6">
          {sections.map(sec => (
            <section key={sec.heading} className="flex flex-col gap-2">
              <h2 className="text-base font-bold text-[var(--fg)]">{sec.heading}</h2>
              <p className="text-sm leading-relaxed text-[var(--dim)]">{sec.body}</p>
            </section>
          ))}
        </div>
      </div>
    </main>
  )
}
