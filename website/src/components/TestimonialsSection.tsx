import { useState } from 'react'
import { useI18n } from '@/i18n/context'
import { cn } from '@/lib/utils'

export function TestimonialsSection() {
  const { t } = useI18n()
  const reviews = t.testimonials.reviews
  const [activeIndex, setActiveIndex] = useState(0)

  return (
    <section id="testimonials" className="scroll-mt-14 border-b border-[var(--line-strong)]">
      <div className="mx-auto max-w-[1040px] px-4 py-10 sm:px-6 sm:py-12 lg:px-8 lg:py-14">
        <div className="mb-6 flex flex-col gap-1.5">
          <span className="font-mono text-[11px] font-bold uppercase tracking-[0.1em] text-[var(--pri)]">
            {t.testimonials.eyebrow}
          </span>
          <h2 className="text-xl font-bold tracking-tight text-[var(--fg)] sm:text-2xl">
            {t.testimonials.title}
          </h2>
        </div>

        {/* Desktop (3 cols) & Tablet (2 cols) seamless hairline grid */}
        <div className="hidden gap-px overflow-hidden rounded-[8px] border border-[var(--line-strong)] bg-[var(--line-strong)] sm:grid sm:grid-cols-2 lg:grid-cols-3">
          {reviews.map((review, idx) => (
            <article
              key={review.id}
              className={cn(
                'flex flex-col gap-3 bg-[var(--bg)] p-5',
                idx === 2 && 'sm:col-span-2 lg:col-span-1',
              )}
            >
              <div className="flex items-center gap-2.5">
                <span className="inline-flex h-8 w-8 shrink-0 items-center justify-center rounded-[5px] border border-dashed border-[var(--line-strong)] bg-[var(--fill)] font-mono text-xs font-bold text-[var(--dim)]">
                  {review.initials}
                </span>
                <div className="flex flex-col leading-tight">
                  <span className="text-xs font-semibold text-[var(--fg)]">{review.name}</span>
                  <span className="text-[11px] text-[var(--dim)]">{review.role}</span>
                </div>
              </div>
              <p className="text-xs leading-relaxed text-[var(--dim)] sm:text-sm">
                “{review.quote}”
              </p>
            </article>
          ))}
        </div>

        {/* Mobile single-card carousel + dots */}
        <div className="sm:hidden">
          <article className="flex flex-col gap-3 rounded-[8px] border border-[var(--line-strong)] bg-[var(--bg)] p-4">
            <div className="flex items-center gap-2.5">
              <span className="inline-flex h-8 w-8 shrink-0 items-center justify-center rounded-[5px] border border-dashed border-[var(--line-strong)] bg-[var(--fill)] font-mono text-xs font-bold text-[var(--dim)]">
                {reviews[activeIndex].initials}
              </span>
              <div className="flex flex-col leading-tight">
                <span className="text-xs font-semibold text-[var(--fg)]">
                  {reviews[activeIndex].name}
                </span>
                <span className="text-[11px] text-[var(--dim)]">{reviews[activeIndex].role}</span>
              </div>
            </div>
            <p className="text-xs leading-relaxed text-[var(--dim)]">
              “{reviews[activeIndex].quote}”
            </p>
          </article>

          <div className="mt-3 flex items-center justify-center gap-2" role="tablist">
            {reviews.map((review, idx) => (
              <button
                key={review.id}
                type="button"
                role="tab"
                aria-selected={idx === activeIndex}
                aria-label={`${t.testimonials.dotAria} ${idx + 1}`}
                onClick={() => setActiveIndex(idx)}
                className={cn(
                  'h-2 cursor-pointer rounded-full transition-all',
                  idx === activeIndex ? 'w-5 bg-[var(--pri)]' : 'w-2 bg-[var(--line-strong)]',
                )}
              />
            ))}
          </div>
        </div>
      </div>
    </section>
  )
}
