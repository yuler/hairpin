import { cva, type VariantProps } from 'class-variance-authority'
import type { ButtonHTMLAttributes } from 'react'
import { cn } from '@/lib/utils'

const buttonVariants = cva(
  'inline-flex items-center justify-center gap-2 whitespace-nowrap rounded-[6px] text-sm font-semibold transition-colors cursor-pointer select-none focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring disabled:pointer-events-none disabled:opacity-50',
  {
    variants: {
      variant: {
        primary: 'border border-[var(--pri)] bg-[var(--pri)] text-[var(--pri-fg)] hover:opacity-90',
        ghost:
          'border border-[var(--line-strong)] bg-transparent text-[var(--fg)] hover:bg-[var(--surface)]',
        surface:
          'border border-[var(--line-strong)] bg-[var(--surface)] text-[var(--fg)] hover:bg-[var(--fill)]',
        subtle: 'border border-transparent bg-transparent text-[var(--dim)] hover:text-[var(--fg)]',
      },
      size: {
        default: 'h-10 px-4 text-sm',
        sm: 'h-8 rounded-[5px] px-2.5 text-xs',
        icon: 'h-8 w-8 rounded-[5px] p-0 text-xs',
      },
    },
    defaultVariants: {
      variant: 'surface',
      size: 'default',
    },
  },
)

export interface ButtonProps
  extends ButtonHTMLAttributes<HTMLButtonElement>,
    VariantProps<typeof buttonVariants> {}

export function Button({ className, variant, size, type = 'button', ...props }: ButtonProps) {
  return (
    <button
      type={type}
      className={cn(buttonVariants({ variant, size }), className)}
      {...props}
    />
  )
}

export { buttonVariants }
