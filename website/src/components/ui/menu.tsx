import { Menu as BaseMenu } from '@base-ui/react/menu'
import type { ComponentProps } from 'react'
import { cn } from '@/lib/utils'

export const Menu = BaseMenu.Root
export const MenuTrigger = BaseMenu.Trigger

export function MenuContent({
  className,
  sideOffset = 6,
  align = 'end',
  ...props
}: ComponentProps<typeof BaseMenu.Popup> & {
  sideOffset?: number
  align?: 'start' | 'center' | 'end'
}) {
  return (
    <BaseMenu.Portal>
      <BaseMenu.Positioner sideOffset={sideOffset} align={align} className="z-50">
        <BaseMenu.Popup
          className={cn(
            'min-w-[132px] overflow-hidden rounded-[6px] border border-[var(--line-strong)] bg-[var(--bg)] p-1 text-[var(--fg)] shadow-[0_8px_24px_var(--shadow)] focus:outline-none',
            className,
          )}
          {...props}
        />
      </BaseMenu.Positioner>
    </BaseMenu.Portal>
  )
}

export function MenuItem({ className, ...props }: ComponentProps<typeof BaseMenu.Item>) {
  return (
    <BaseMenu.Item
      className={cn(
        'flex cursor-pointer items-center justify-between gap-2 rounded-[4px] px-2.5 py-1.5 text-xs font-medium text-[var(--fg)] outline-none transition-colors data-[highlighted]:bg-[var(--surface)]',
        className,
      )}
      {...props}
    />
  )
}
