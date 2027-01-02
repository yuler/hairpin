import type { RunSummary } from './types'

export interface StageRecord {
  bestScore: number
  bestTime: number | null
  stars: number
}

export type RecordsMap = Record<string, StageRecord>

const STORAGE_KEY = 'hairpin.website.records.v1'

export function loadStageRecords(): RecordsMap {
  if (typeof window === 'undefined') return {}
  try {
    const raw = window.localStorage.getItem(STORAGE_KEY)
    if (!raw) return {}
    const parsed = JSON.parse(raw)
    if (parsed && typeof parsed === 'object') return parsed as RecordsMap
  } catch {
    // Ignore corrupt or unavailable storage.
  }
  return {}
}

export function saveStageRun(records: RecordsMap, summary: RunSummary): RecordsMap {
  const prev = records[summary.stageId]
  const nextRecord: StageRecord = {
    bestScore: Math.max(prev?.bestScore ?? 0, summary.score),
    bestTime:
      summary.runMode === 'timeTrial'
        ? prev?.bestTime != null
          ? Math.min(prev.bestTime, summary.elapsedTime)
          : summary.elapsedTime
        : prev?.bestTime ?? null,
    stars: Math.max(prev?.stars ?? 0, summary.starsEarned),
  }

  const next: RecordsMap = { ...records, [summary.stageId]: nextRecord }
  if (typeof window !== 'undefined') {
    try {
      window.localStorage.setItem(STORAGE_KEY, JSON.stringify(next))
    } catch {
      // Ignore storage write errors.
    }
  }
  return next
}
