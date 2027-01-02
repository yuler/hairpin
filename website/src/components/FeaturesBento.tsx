import { Layers, Smartphone, Swords, Vibrate, Watch } from 'lucide-react'
import type { ReactNode } from 'react'
import { useI18n } from '@/i18n/context'
import type { MechanismSwatchCopy } from '@/i18n/types'

const MECHANISM_SWATCHES: Record<MechanismSwatchCopy['id'], ReactNode> = {
  apex: (
    <svg viewBox="0 0 32 32" className="h-8 w-8 rounded-xl" aria-hidden="true">
      <rect width="32" height="32" rx="8" fill="#09090b" />
      <path d="M7 24 C10 11, 20 8, 25 10" fill="none" stroke="#fbbf24" strokeWidth="2.4" strokeDasharray="3.5 3" strokeLinecap="round" />
      <circle cx="16" cy="13" r="3.4" fill="#fbbf24" />
    </svg>
  ),
  boostPad: (
    <svg viewBox="0 0 32 32" className="h-8 w-8 rounded-xl" aria-hidden="true">
      <rect width="32" height="32" rx="8" fill="#09090b" />
      <rect x="8" y="5" width="16" height="22" rx="4" fill="#0ea5e9" fillOpacity="0.22" stroke="#38bdf8" strokeWidth="1.5" />
      <path d="M12 19 L16 14.5 L20 19 M12 13.5 L16 9 L20 13.5" fill="none" stroke="#7dd3fc" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round" />
    </svg>
  ),
  wet: (
    <svg viewBox="0 0 32 32" className="h-8 w-8 rounded-xl" aria-hidden="true">
      <rect width="32" height="32" rx="8" fill="#071324" />
      <path d="M16 7 C16 7, 23 15.5, 23 19.5 A7 7 0 0 1 9 19.5 C9 15.5, 16 7, 16 7 Z" fill="#38bdf8" />
    </svg>
  ),
  gravel: (
    <svg viewBox="0 0 32 32" className="h-8 w-8 rounded-xl" aria-hidden="true">
      <rect width="32" height="32" rx="8" fill="#1c140d" />
      <circle cx="11" cy="12" r="2.6" fill="#d9a05b" />
      <circle cx="20" cy="11" r="2" fill="#f59e0b" />
      <circle cx="16" cy="18" r="2.8" fill="#b47b3a" />
      <circle cx="11" cy="22" r="1.9" fill="#d9a05b" />
      <circle cx="22" cy="20" r="2.3" fill="#e2b478" />
    </svg>
  ),
  ice: (
    <svg viewBox="0 0 32 32" className="h-8 w-8 rounded-xl" aria-hidden="true">
      <rect width="32" height="32" rx="8" fill="#081829" />
      <path d="M16 6 V26 M6 16 H26 M9 9 L23 23 M23 9 L9 23" stroke="#bae6fd" strokeWidth="2.1" strokeLinecap="round" />
    </svg>
  ),
  obstacle: (
    <svg viewBox="0 0 32 32" className="h-8 w-8 rounded-xl" aria-hidden="true">
      <rect width="32" height="32" rx="8" fill="#1a0909" />
      <circle cx="16" cy="16" r="8" fill="#ff453a" stroke="#fbbf24" strokeWidth="2.4" />
      <rect x="14.6" y="11" width="2.8" height="6.2" rx="1" fill="#ffffff" />
      <circle cx="16" cy="20.4" r="1.5" fill="#ffffff" />
    </svg>
  ),
}

export function FeaturesBento() {
  const { t } = useI18n()
  const f = t.features

  return (
    <section id="features" className="scroll-mt-16 py-16 sm:py-22">
      <div className="mx-auto max-w-5xl px-4 sm:px-8">
        <div className="max-w-2xl">
          <p className="font-mono text-xs font-bold tracking-widest text-[var(--cyan)] uppercase">
            {f.eyebrow}
          </p>
          <h2 className="mt-2 text-3xl font-extrabold tracking-tight text-[var(--fg)] sm:text-4xl">
            {f.heading}
          </h2>
          <p className="mt-4 text-base leading-7 text-[var(--dim)]">{f.lead}</p>
        </div>

        <div className="mt-10 grid gap-5 md:grid-cols-6">
          {/* Large Card 1: 6 Track Elements */}
          <article className="rounded-3xl border border-[var(--line)] bg-[var(--surface)] p-6 shadow-xs sm:p-8 md:col-span-4">
            <div className="flex items-center gap-2 font-mono text-xs font-bold text-[var(--cyan)]">
              <Layers className="h-4 w-4" />
              <span>{f.mechanicsBadge}</span>
            </div>
            <h3 className="mt-2 text-2xl font-bold tracking-tight text-[var(--fg)]">
              {f.mechanicsTitle}
            </h3>
            <p className="mt-2 text-sm leading-6 text-[var(--dim)]">{f.mechanicsDesc}</p>

            <div className="mt-6 grid gap-3 sm:grid-cols-2">
              {f.mechanics.map((item) => (
                <div
                  key={item.id}
                  className="flex items-start gap-3 rounded-2xl border border-[var(--line)] bg-[var(--bg)] p-3.5"
                >
                  <div className="mt-0.5 flex h-8 w-8 shrink-0 items-center justify-center overflow-hidden rounded-xl shadow-2xs">
                    {MECHANISM_SWATCHES[item.id]}
                  </div>
                  <div>
                    <p className="text-sm font-bold text-[var(--fg)]">{item.name}</p>
                    <p className="mt-0.5 text-xs leading-5 text-[var(--dim)]">{item.desc}</p>
                  </div>
                </div>
              ))}
            </div>
          </article>

          {/* Tall Card 2: Watch + iPhone + Remote Control */}
          <article className="flex h-full flex-col justify-between rounded-3xl border border-[var(--line)] bg-[var(--surface)] p-6 shadow-xs sm:p-8 md:col-span-2">
            <div>
              <div className="flex items-center gap-2">
                <span className="flex h-11 w-11 items-center justify-center rounded-2xl bg-[var(--cyan-soft)] text-[var(--cyan)]">
                  <Watch className="h-5 w-5" />
                </span>
                <span className="flex h-11 w-11 items-center justify-center rounded-2xl bg-[var(--gold-soft)] text-[var(--gold)]">
                  <Smartphone className="h-5 w-5" />
                </span>
              </div>
              <h3 className="mt-5 text-2xl font-bold tracking-tight text-[var(--fg)]">
                {f.ecosystemTitle}
              </h3>
              <p className="mt-3 text-sm leading-7 text-[var(--dim)]">{f.ecosystemDesc}</p>
            </div>
            <div className="mt-6 border-t border-[var(--line)] pt-4 font-mono text-xs font-medium text-[var(--dim)]">
              {f.ecosystemMeta}
            </div>
          </article>

          {/* Bottom 3 Compact Bento Cards */}
          <article className="rounded-3xl border border-[var(--line)] bg-[var(--surface)] p-6 shadow-xs md:col-span-2">
            <p className="font-mono text-3xl font-extrabold tracking-tight text-[var(--fg)]">
              {f.campaignCount}
            </p>
            <h3 className="mt-2 text-base font-bold text-[var(--fg)]">{f.campaignTitle}</h3>
            <p className="mt-2 text-sm leading-6 text-[var(--dim)]">{f.campaignDesc}</p>
          </article>

          <article className="rounded-3xl border border-[var(--line)] bg-[var(--surface)] p-6 shadow-xs md:col-span-2">
            <div className="flex h-10 w-10 items-center justify-center rounded-xl bg-[var(--gold-soft)] text-[var(--gold)]">
              <Vibrate className="h-5 w-5" />
            </div>
            <h3 className="mt-4 text-base font-bold text-[var(--fg)]">{f.hapticsTitle}</h3>
            <p className="mt-2 text-sm leading-6 text-[var(--dim)]">{f.hapticsDesc}</p>
          </article>

          <article className="rounded-3xl border border-[var(--line)] bg-[var(--surface)] p-6 shadow-xs md:col-span-2">
            <div className="flex h-10 w-10 items-center justify-center rounded-xl bg-[var(--cyan-soft)] text-[var(--cyan)]">
              <Swords className="h-5 w-5" />
            </div>
            <h3 className="mt-4 text-base font-bold text-[var(--fg)]">{f.pkTitle}</h3>
            <p className="mt-2 text-sm leading-6 text-[var(--dim)]">{f.pkDesc}</p>
          </article>
        </div>
      </div>
    </section>
  )
}
