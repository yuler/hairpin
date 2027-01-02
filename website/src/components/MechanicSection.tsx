import { Disc3, RotateCw } from 'lucide-react'
import { useI18n } from '@/i18n/context'

export function MechanicSection() {
  const { t } = useI18n()
  const m = t.mechanic

  return (
    <section
      id="controls"
      className="scroll-mt-16 border-y border-[var(--line)] bg-[var(--surface)] py-16 sm:py-22"
    >
      <div className="mx-auto max-w-5xl px-4 sm:px-8">
        <div className="max-w-2xl">
          <p className="font-mono text-xs font-bold tracking-widest text-[var(--cyan)] uppercase">
            {m.eyebrow}
          </p>
          <h2 className="mt-2 text-3xl font-extrabold tracking-tight text-[var(--fg)] sm:text-4xl">
            {m.heading}
          </h2>
          <p className="mt-4 text-base leading-7 text-[var(--dim)]">{m.lead}</p>
        </div>

        <div className="mt-10 grid gap-6 md:grid-cols-2">
          {/* Mode 1: Digital Crown Precision */}
          <article className="flex h-full flex-col justify-between rounded-3xl border border-[var(--line)] bg-[var(--bg)] p-7 sm:p-8">
            <div>
              <div className="flex h-12 w-12 items-center justify-center rounded-2xl bg-[var(--cyan-soft)] text-[var(--cyan)]">
                <Disc3 className="h-6 w-6" />
              </div>
              <p className="mt-6 font-mono text-xs font-bold tracking-wider text-[var(--dim)]">
                {m.card1Tag}
              </p>
              <h3 className="mt-1.5 text-2xl font-bold tracking-tight text-[var(--fg)]">
                {m.card1Title}
              </h3>
              <p className="mt-3 text-sm leading-7 text-[var(--dim)]">{m.card1Body}</p>
            </div>
            <div className="mt-6 rounded-2xl border border-[var(--line)] bg-[var(--surface)] px-4 py-3 text-xs leading-5 text-[var(--dim)]">
              {m.card1Note}
            </div>
          </article>

          {/* Mode 2: ±25° One-Handed Wrist Roll (OLED Dark Contrast Card) */}
          <article className="flex h-full flex-col justify-between rounded-3xl bg-[#111114] p-7 text-white shadow-xl sm:p-8">
            <div>
              <div className="flex h-12 w-12 items-center justify-center rounded-2xl bg-amber-400 text-zinc-950">
                <RotateCw className="h-6 w-6" />
              </div>
              <p className="mt-6 font-mono text-xs font-bold tracking-wider text-amber-400">
                {m.card2Tag}
              </p>
              <h3 className="mt-1.5 text-2xl font-bold tracking-tight">{m.card2Title}</h3>
              <p className="mt-3 text-sm leading-7 text-white/75">{m.card2Body}</p>
            </div>
            <div className="mt-6 rounded-2xl border border-white/10 bg-white/[0.06] px-4 py-3 text-xs leading-5 text-white/80">
              {m.card2Note}
            </div>
          </article>
        </div>
      </div>
    </section>
  )
}
