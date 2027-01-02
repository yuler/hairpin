import { ArrowUpRight, Smartphone } from 'lucide-react'
import { InstallQr } from '@/components/InstallQr'
import { useI18n } from '@/i18n/context'
import { SITE_CONFIG } from '@/lib/site-config'

export function InstallBanner() {
  const { t } = useI18n()
  const ins = t.install

  return (
    <section id="install" className="scroll-mt-16 py-16 sm:py-22">
      <div className="mx-auto max-w-5xl px-4 sm:px-8">
        <div className="overflow-hidden rounded-[36px] bg-[#111114] p-7 text-white shadow-2xl sm:p-12">
          <div className="grid items-center gap-10 lg:grid-cols-[1fr_auto]">
            <div>
              <span className="inline-flex items-center rounded-full border border-amber-400/35 bg-amber-400/15 px-3 py-1 font-mono text-[11px] font-bold tracking-wider text-amber-300">
                {ins.badge}
              </span>
              <h2 className="mt-4 text-3xl font-extrabold tracking-tight sm:text-4xl">
                {ins.heading}
              </h2>
              <p className="mt-3 max-w-xl text-sm leading-7 text-white/70 sm:text-base">
                {ins.lead}
              </p>

              <div className="mt-7 grid gap-4 sm:grid-cols-3">
                {ins.steps.map((s) => (
                  <div
                    key={s.step}
                    className="rounded-2xl border border-white/10 bg-white/[0.05] p-4"
                  >
                    <span className="font-mono text-xs font-bold text-amber-400">{s.step}</span>
                    <h3 className="mt-1.5 text-sm font-bold text-white">{s.title}</h3>
                    <p className="mt-1 text-xs leading-5 text-white/65">{s.desc}</p>
                  </div>
                ))}
              </div>

              <div className="mt-7 flex flex-col items-stretch gap-3 sm:flex-row sm:flex-wrap sm:items-center">
                <a
                  href={SITE_CONFIG.links.testFlightUrl}
                  target="_blank"
                  rel="noopener noreferrer"
                  className="inline-flex h-12 items-center justify-center gap-2 rounded-full bg-white px-6 text-sm font-semibold text-zinc-950 transition-colors hover:bg-white/90 sm:h-11"
                >
                  <Smartphone className="h-4 w-4" />
                  <span>{ins.primaryCta}</span>
                  <ArrowUpRight className="h-4 w-4" />
                </a>
                <a
                  href={SITE_CONFIG.links.issuesUrl}
                  target="_blank"
                  rel="noopener noreferrer"
                  className="inline-flex h-11 items-center justify-center rounded-full border border-white/20 px-5 text-sm font-medium text-white/85 transition-colors hover:bg-white/10"
                >
                  {ins.issuesCta}
                </a>
              </div>
            </div>

            <div className="hidden justify-center sm:flex lg:justify-end">
              <InstallQr url={SITE_CONFIG.links.testFlightUrl} size={172} />
            </div>
          </div>
        </div>
      </div>
    </section>
  )
}
