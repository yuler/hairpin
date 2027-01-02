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
    <section
      id="faq"
      className="scroll-mt-16 border-t border-[var(--line)] bg-[var(--surface)] py-16 sm:py-20"
    >
      <div className="mx-auto max-w-5xl px-4 sm:px-8">
        <div className="mb-8 flex flex-col gap-1.5">
          <span className="font-mono text-xs font-bold uppercase tracking-widest text-[var(--cyan)]">
            {t.faq.eyebrow}
          </span>
          <h2 className="text-2xl font-extrabold tracking-tight text-[var(--fg)] sm:text-3xl">
            {t.faq.title}
          </h2>
        </div>

        <Accordion defaultValue={[t.faq.items[0].id]}>
          {t.faq.items.map((item) => (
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
