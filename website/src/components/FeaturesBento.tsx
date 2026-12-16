import { useI18n } from '@/i18n/context'

export function FeaturesBento() {
  const { t } = useI18n()
  const { touge, controls, haptics, hud } = t.features.items

  return (
    <section id="features" className="scroll-mt-14 border-b border-[var(--line-strong)]">
      <div className="mx-auto max-w-[1040px] px-4 py-10 sm:px-6 sm:py-12 lg:px-8 lg:py-14">
        <div className="mb-6 flex flex-col gap-1.5">
          <span className="font-mono text-[11px] font-bold uppercase tracking-[0.1em] text-[var(--pri)]">
            {t.features.eyebrow}
          </span>
          <h2 className="text-xl font-bold tracking-tight text-[var(--fg)] sm:text-2xl">
            {t.features.title}
          </h2>
        </div>

        <div className="grid grid-cols-2 gap-px overflow-hidden rounded-[8px] border border-[var(--line-strong)] bg-[var(--line-strong)] lg:grid-cols-[1.15fr_1fr_1fr]">
          {/* 01 · Tall primary cell (spans 2 rows on desktop, 2 cols on tablet/mobile) */}
          <article className="col-span-2 flex flex-col gap-3 bg-[var(--bg)] p-4 sm:p-5 lg:col-span-1 lg:row-span-2">
            <span className="font-mono text-[11px] font-bold text-[var(--pri)]">{touge.index}</span>
            <div className="flex min-h-[140px] flex-1 flex-col items-center justify-center gap-2 rounded-[6px] border border-dashed border-[var(--pri)]/50 bg-[var(--acc)]/45 p-4 text-center lg:min-h-[210px]">
              <svg
                aria-hidden="true"
                viewBox="0 0 220 110"
                className="h-24 w-full max-w-[220px] text-[var(--pri)]"
              >
                <path
                  d="M22 92 C60 92, 56 24, 110 24 C164 24, 152 88, 198 88"
                  fill="none"
                  stroke="currentColor"
                  strokeWidth="12"
                  strokeOpacity="0.2"
                  strokeLinecap="round"
                />
                <path
                  d="M22 92 C60 92, 56 24, 110 24 C164 24, 152 88, 198 88"
                  fill="none"
                  stroke="currentColor"
                  strokeWidth="2"
                  strokeDasharray="6 6"
                  strokeLinecap="round"
                />
                <circle cx="110" cy="24" r="5" fill="currentColor" />
              </svg>
              <span className="font-mono text-xs font-semibold text-[var(--fg)]">
                {touge.slotTitle}
              </span>
              <span className="text-[11px] text-[var(--dim)]">{touge.slotSub}</span>
            </div>
            <h3 className="text-base font-bold text-[var(--fg)]">{touge.name}</h3>
            <p className="text-xs leading-relaxed text-[var(--dim)] sm:text-sm">{touge.desc}</p>
          </article>

          {/* 02 · Wide cell */}
          <article className="col-span-2 flex flex-col gap-3 bg-[var(--bg)] p-4 sm:p-5">
            <span className="font-mono text-[11px] font-bold text-[var(--pri)]">
              {controls.index}
            </span>
            <div className="flex min-h-[100px] flex-col items-center justify-center gap-2 rounded-[6px] border border-dashed border-[var(--line-strong)] bg-[var(--fill)] p-4 text-center">
              <svg
                aria-hidden="true"
                viewBox="0 0 280 56"
                className="h-11 w-full max-w-[280px] text-[var(--dim)]"
              >
                <line x1="20" y1="28" x2="260" y2="28" stroke="currentColor" strokeOpacity="0.35" strokeWidth="2" />
                <rect x="92" y="21" width="96" height="14" rx="7" fill="var(--acc)" stroke="var(--pri)" strokeWidth="1.5" />
                <circle cx="154" cy="28" r="5" fill="var(--pri)" />
                <text x="20" y="49" fill="currentColor" fontSize="9" fontFamily="monospace">-25°</text>
                <text x="132" y="49" fill="currentColor" fontSize="9" fontFamily="monospace">0°</text>
                <text x="236" y="49" fill="currentColor" fontSize="9" fontFamily="monospace">+25°</text>
              </svg>
              <span className="font-mono text-xs font-semibold text-[var(--fg)]">
                {controls.slotTitle}
              </span>
              <span className="text-[11px] text-[var(--dim)]">{controls.slotSub}</span>
            </div>
            <h3 className="text-base font-bold text-[var(--fg)]">{controls.name}</h3>
            <p className="text-xs leading-relaxed text-[var(--dim)] sm:text-sm">{controls.desc}</p>
          </article>

          {/* 03 · Haptics */}
          <article className="col-span-1 flex flex-col gap-2.5 bg-[var(--bg)] p-3.5 sm:p-5">
            <span className="font-mono text-[11px] font-bold text-[var(--pri)]">
              {haptics.index}
            </span>
            <div className="flex h-20 flex-col items-center justify-center gap-1.5 rounded-[6px] border border-dashed border-[var(--line-strong)] bg-[var(--fill)] p-3 text-center">
              <svg
                aria-hidden="true"
                viewBox="0 0 120 34"
                className="h-7 w-full max-w-[120px] text-[var(--pri)]"
              >
                <path
                  d="M4 17 H24 L30 7 L36 27 L42 12 L48 22 L54 17 H74 L80 5 L86 29 L92 17 H116"
                  fill="none"
                  stroke="currentColor"
                  strokeWidth="2"
                  strokeLinecap="round"
                  strokeLinejoin="round"
                />
              </svg>
              <span className="font-mono text-[10px] text-[var(--dim)]">{haptics.slotSub}</span>
            </div>
            <h3 className="text-sm font-bold text-[var(--fg)] sm:text-base">{haptics.name}</h3>
            <p className="text-xs leading-relaxed text-[var(--dim)]">{haptics.desc}</p>
          </article>

          {/* 04 · OLED HUD */}
          <article className="col-span-1 flex flex-col gap-2.5 bg-[var(--bg)] p-3.5 sm:p-5">
            <span className="font-mono text-[11px] font-bold text-[var(--pri)]">{hud.index}</span>
            <div className="flex h-20 flex-col items-center justify-center gap-1.5 rounded-[6px] border border-dashed border-[var(--line-strong)] bg-[var(--fill)] p-3 text-center">
              <svg
                aria-hidden="true"
                viewBox="0 0 120 34"
                className="h-7 w-full max-w-[120px] text-[var(--pri)]"
              >
                <path
                  d="M36 9 L48 17 L36 25 M54 9 L66 17 L54 25 M72 9 L84 17 L72 25"
                  fill="none"
                  stroke="currentColor"
                  strokeWidth="2.5"
                  strokeLinecap="round"
                  strokeLinejoin="round"
                />
              </svg>
              <span className="font-mono text-[10px] text-[var(--dim)]">{hud.slotSub}</span>
            </div>
            <h3 className="text-sm font-bold text-[var(--fg)] sm:text-base">{hud.name}</h3>
            <p className="text-xs leading-relaxed text-[var(--dim)]">{hud.desc}</p>
          </article>
        </div>
      </div>
    </section>
  )
}
