import { Accordion as BaseAccordion } from '@base-ui/react/accordion'
import type { ComponentProps } from 'react'
import { cn } from '@/lib/utils'

export function Accordion({ className, ...props }: ComponentProps<typeof BaseAccordion.Root>) {
  return (
    <BaseAccordion.Root
      className={cn(
        'flex flex-col overflow-hidden rounded-[8px] border border-[var(--line-strong)] bg-[var(--bg)]',
        className,
      )}
      {...props}
    />
  )
}

export function AccordionItem({
  className,
  ...props
}: ComponentProps<typeof BaseAccordion.Item>) {
  return (
    <BaseAccordion.Item
      className={cn('border-b border-[var(--line)] last:border-b-0', className)}
      {...props}
    />
  )
}

export function AccordionTrigger({
  className,
  children,
  ...props
}: ComponentProps<typeof BaseAccordion.Trigger>) {
  return (
    <BaseAccordion.Header className="m-0">
      <BaseAccordion.Trigger
        className={cn(
          'group flex w-full cursor-pointer items-center justify-between gap-4 px-4 py-3.5 text-left text-sm font-semibold text-[var(--fg)] transition-colors hover:bg-[var(--surface)]/60 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-inset focus-visible:ring-ring',
          className,
        )}
        {...props}
      >
        <span>{children}</span>
        <span
          aria-hidden="true"
          className="shrink-0 font-mono text-base leading-none text-[var(--dim)]"
        >
          <span className="group-data-[panel-open]:hidden">+</span>
          <span className="hidden group-data-[panel-open]:inline">−</span>
        </span>
      </BaseAccordion.Trigger>
    </BaseAccordion.Header>
  )
}

export function AccordionContent({
  className,
  children,
  ...props
}: ComponentProps<typeof BaseAccordion.Panel>) {
  return (
    <BaseAccordion.Panel
      className={cn(
        'overflow-hidden px-4 pb-4 text-sm leading-relaxed text-[var(--dim)]',
        className,
      )}
      {...props}
    >
      {children}
    </BaseAccordion.Panel>
  )
}
