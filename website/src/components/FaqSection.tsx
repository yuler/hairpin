import {
  Accordion,
  AccordionContent,
  AccordionItem,
  AccordionTrigger,
} from '@/components/ui/accordion'
import { useI18n } from '@/i18n/context'

export function FaqSection() {
  const { t } = useI18n()

  return (
    <section id="faq" className="scroll-mt-14 border-b border-[var(--line-strong)]">
      <div className="mx-auto max-w-[1040px] px-4 py-10 sm:px-6 sm:py-12 lg:px-8 lg:py-14">
        <div className="mb-6 flex flex-col gap-1.5">
          <span className="font-mono text-[11px] font-bold uppercase tracking-[0.1em] text-[var(--pri)]">
            {t.faq.eyebrow}
          </span>
          <h2 className="text-xl font-bold tracking-tight text-[var(--fg)] sm:text-2xl">
            {t.faq.title}
          </h2>
        </div>

        <Accordion defaultValue={[t.faq.items[0].id]}>
          {t.faq.items.map(item => (
            <AccordionItem key={item.id} value={item.id}>
              <AccordionTrigger>{item.question}</AccordionTrigger>
              <AccordionContent>{item.answer}</AccordionContent>
            </AccordionItem>
          ))}
        </Accordion>
      </div>
    </section>
  )
}
