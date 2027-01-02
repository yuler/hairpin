import { ArrowUpRight } from 'lucide-react'
import { InstallQr } from '@/components/InstallQr'
import { Dialog, DialogContent, DialogDescription, DialogTitle } from '@/components/ui/dialog'
import { useI18n } from '@/i18n/context'
import { SITE_CONFIG } from '@/lib/site-config'

interface TestFlightDialogProps {
  open: boolean
  mode: 'install' | 'unlock'
  onOpenChange: (open: boolean) => void
}

export function TestFlightDialog({ open, mode, onOpenChange }: TestFlightDialogProps) {
  const { t } = useI18n()
  const copy = t.testFlightDialog
  const isUnlock = mode === 'unlock'

  return (
    <Dialog open={open} onOpenChange={onOpenChange}>
      <DialogContent className="w-[min(92vw,440px)] rounded-3xl p-6 text-center">
        <span className="inline-flex items-center rounded-full border border-[var(--gold)]/40 bg-[var(--gold-soft)] px-3 py-1 font-mono text-[11px] font-bold tracking-wider text-[var(--gold-ink)]">
          {copy.badge}
        </span>

        <DialogTitle className="mt-3 pr-0 text-center text-xl font-bold">
          {isUnlock ? copy.lockedTitle : copy.title}
        </DialogTitle>
        <DialogDescription className="text-center text-sm">
          {isUnlock ? copy.lockedDesc : copy.desc}
        </DialogDescription>

        <div className="mt-6 flex justify-center">
          <InstallQr url={SITE_CONFIG.links.testFlightUrl} size={172} />
        </div>

        <div className="mt-5 flex flex-col gap-2.5">
          <a
            href={SITE_CONFIG.links.testFlightUrl}
            target="_blank"
            rel="noopener noreferrer"
            className="inline-flex h-11 w-full items-center justify-center gap-1.5 rounded-full bg-[var(--pri)] px-5 text-sm font-semibold text-[var(--pri-fg)] shadow-sm transition-opacity hover:opacity-90"
          >
            <span>{copy.openDirect}</span>
            <ArrowUpRight className="h-4 w-4" />
          </a>

          <button
            type="button"
            onClick={() => onOpenChange(false)}
            className="cursor-pointer py-1 text-xs font-medium text-[var(--dim)] transition-colors hover:text-[var(--fg)]"
          >
            {copy.continueDemo}
          </button>
        </div>
      </DialogContent>
    </Dialog>
  )
}
