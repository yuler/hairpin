import type { DriftSfxEvent } from './types'

interface ToneStep {
  type: OscillatorType
  freq: number
  slideTo?: number
  gain: number
  attack: number
  duration: number
  delay: number
}

const MUTE_KEY = 'hairpin.website.sfx-muted'

export function stepsForEvent(event: DriftSfxEvent): readonly ToneStep[] {
  switch (event) {
    case 'apex':
      return [
        { type: 'sine', freq: 660, gain: 0.07, attack: 0.004, duration: 0.07, delay: 0 },
        { type: 'sine', freq: 988, gain: 0.065, attack: 0.004, duration: 0.12, delay: 0.055 },
      ]
    case 'wallTap':
      return [{ type: 'triangle', freq: 880, slideTo: 520, gain: 0.055, attack: 0.003, duration: 0.06, delay: 0 }]
    case 'wallHit':
      return [{ type: 'sawtooth', freq: 140, slideTo: 55, gain: 0.075, attack: 0.004, duration: 0.18, delay: 0 }]
    case 'nitro':
      return [{ type: 'sawtooth', freq: 240, slideTo: 760, gain: 0.05, attack: 0.01, duration: 0.24, delay: 0 }]
    case 'boostPad':
      return [{ type: 'triangle', freq: 440, slideTo: 880, gain: 0.06, attack: 0.005, duration: 0.15, delay: 0 }]
    case 'driftTick':
      return [{ type: 'triangle', freq: 185, slideTo: 155, gain: 0.022, attack: 0.006, duration: 0.07, delay: 0 }]
    case 'finish':
      return [
        { type: 'sine', freq: 523, gain: 0.07, attack: 0.005, duration: 0.11, delay: 0 },
        { type: 'sine', freq: 659, gain: 0.07, attack: 0.005, duration: 0.11, delay: 0.09 },
        { type: 'sine', freq: 784, gain: 0.07, attack: 0.005, duration: 0.18, delay: 0.18 },
      ]
  }
}

let audioCtx: AudioContext | null = null
let muted = false
let loaded = false

export function isSfxMuted(): boolean {
  if (!loaded && typeof window !== 'undefined') {
    try {
      muted = window.localStorage.getItem(MUTE_KEY) === '1'
    } catch {
      muted = false
    }
    loaded = true
  }
  return muted
}

export function setSfxMuted(next: boolean): void {
  muted = next
  loaded = true
  if (typeof window === 'undefined') return
  try {
    window.localStorage.setItem(MUTE_KEY, next ? '1' : '0')
  } catch {
    // Ignore storage quota or private browsing errors.
  }
}

function ensureAudio(): AudioContext | null {
  if (typeof window === 'undefined') return null
  if (audioCtx) return audioCtx
  const Ctor =
    window.AudioContext ||
    (window as Window & { webkitAudioContext?: typeof AudioContext }).webkitAudioContext
  if (!Ctor) return null
  try {
    audioCtx = new Ctor()
  } catch {
    audioCtx = null
  }
  return audioCtx
}

export function unlockSfx(): void {
  const ctx = ensureAudio()
  if (ctx && ctx.state === 'suspended') {
    void ctx.resume()
  }
}

export function playDriftSfx(event: DriftSfxEvent): void {
  if (isSfxMuted()) return
  const ctx = ensureAudio()
  if (!ctx) return
  if (ctx.state === 'suspended') {
    void ctx.resume()
  }

  const now = ctx.currentTime
  for (const step of stepsForEvent(event)) {
    const osc = ctx.createOscillator()
    const gain = ctx.createGain()
    osc.type = step.type
    osc.frequency.setValueAtTime(step.freq, now + step.delay)
    if (step.slideTo) {
      osc.frequency.exponentialRampToValueAtTime(
        Math.max(40, step.slideTo),
        now + step.delay + step.duration,
      )
    }
    gain.gain.setValueAtTime(0.0001, now + step.delay)
    gain.gain.exponentialRampToValueAtTime(step.gain, now + step.delay + step.attack)
    gain.gain.exponentialRampToValueAtTime(0.0001, now + step.delay + step.duration)
    osc.connect(gain)
    gain.connect(ctx.destination)
    osc.start(now + step.delay)
    osc.stop(now + step.delay + step.duration + 0.02)
  }
}
