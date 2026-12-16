// Locale message bundles live in ./en.ts, ./zh.ts, and ./types.ts.
import { en } from './en'
import type { Locale, Messages } from './types'
import { zh } from './zh'

export type { FaqItem, LegalSection, Locale, Messages, ReviewItem } from './types'

export const MESSAGES: Record<Locale, Messages> = { en, zh }
