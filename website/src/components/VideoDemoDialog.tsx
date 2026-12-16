import { Player } from '@remotion/player'
import { AbsoluteFill, interpolate, useCurrentFrame } from 'remotion'
import { Dialog, DialogContent, DialogDescription, DialogTitle } from '@/components/ui/dialog'
import { useI18n } from '@/i18n/context'

const FPS = 30
const DURATION_IN_FRAMES = 180

function HairpinPreviewComposition() {
  const frame = useCurrentFrame()
  const progress = (frame % DURATION_IN_FRAMES) / DURATION_IN_FRAMES
  const slipAngle = Math.round(32 + Math.sin(progress * Math.PI * 4) * 18)
  const timer = (30 - progress * 6).toFixed(1)
  const carX = interpolate(Math.sin(progress * Math.PI * 2), [-1, 1], [180, 460])
  const carY = interpolate(Math.cos(progress * Math.PI * 2), [-1, 1], [115, 245])
  const carRotate = Math.sin(progress * Math.PI * 2) * 34
  const apexGlow = Math.abs(Math.sin(progress * Math.PI * 2)) > 0.72

  return (
    <AbsoluteFill
      style={{
        backgroundColor: '#000000',
        color: '#f5f5f7',
        fontFamily: 'ui-monospace, SFMono-Regular, Menlo, monospace',
        padding: 28,
        display: 'flex',
        flexDirection: 'column',
        justifyContent: 'space-between',
      }}
    >
      <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', fontSize: 13 }}>
        <span style={{ color: '#0a84ff', fontWeight: 700 }}>HAIRPIN // REMOTION PLACEHOLDER</span>
        <span style={{ color: '#98989d' }}>
          {timer}s · SLIP {slipAngle}°
        </span>
      </div>

      <svg viewBox="0 0 640 320" style={{ width: '100%', height: 220 }}>
        <path
          d="M 80 260 C 180 260, 200 70, 320 70 C 440 70, 460 250, 560 250"
          fill="none"
          stroke="#38383a"
          strokeWidth="62"
          strokeLinecap="round"
        />
        <path
          d="M 80 260 C 180 260, 200 70, 320 70 C 440 70, 460 250, 560 250"
          fill="none"
          stroke="#0a84ff"
          strokeWidth="3"
          strokeDasharray="10 10"
          opacity={apexGlow ? 1 : 0.45}
        />
        <g transform={`translate(${carX}, ${carY}) rotate(${carRotate})`}>
          <rect x="-18" y="-10" width="36" height="20" rx="5" fill="#f5f5f7" />
          <rect x="-18" y="-8" width="5" height="5" rx="1" fill="#ff3b30" />
          <rect x="-18" y="3" width="5" height="5" rx="1" fill="#ff3b30" />
        </g>
      </svg>

      <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', fontSize: 12 }}>
        <span style={{ color: apexGlow ? '#ffd60a' : '#98989d', fontWeight: 700 }}>
          {apexGlow ? 'APEX KISS · x3 COMBO' : 'DAILY TOUGE · 60FPS TARGET'}
        </span>
        <span style={{ color: '#98989d' }}>WATCHOS MVP CAPTURE TBD</span>
      </div>
    </AbsoluteFill>
  )
}

interface VideoDemoDialogProps {
  open: boolean
  onOpenChange: (open: boolean) => void
}

export function VideoDemoDialog({ open, onOpenChange }: VideoDemoDialogProps) {
  const { t } = useI18n()

  return (
    <Dialog open={open} onOpenChange={onOpenChange}>
      <DialogContent className="w-[min(94vw,760px)] p-5">
        <DialogTitle>{t.hero.videoDialogTitle}</DialogTitle>
        <DialogDescription>{t.hero.videoDialogDesc}</DialogDescription>

        <div
          data-testid="remotion-player-container"
          className="mt-4 overflow-hidden rounded-[6px] border border-[var(--line-strong)] bg-black"
        >
          {open && (
            <Player
              component={HairpinPreviewComposition}
              durationInFrames={DURATION_IN_FRAMES}
              compositionWidth={640}
              compositionHeight={360}
              fps={FPS}
              controls
              loop
              autoPlay
              style={{ width: '100%', aspectRatio: '16 / 9' }}
            />
          )}
        </div>
      </DialogContent>
    </Dialog>
  )
}
