import type {
  ApexZone,
  BoostPad,
  CampaignChapterMeta,
  CornerWarning,
  GeneratedTrack,
  StageSpec,
  SurfaceType,
  TrackObstacle,
  TrackPoint,
  TrackQuery,
  Vec2,
} from './types'

export const TOTAL_CAMPAIGN_LEVELS = 100
export const DEFAULT_HALF_WIDTH = 40

export const CAMPAIGN_CHAPTERS: readonly CampaignChapterMeta[] = [
  {
    id: 1,
    badge: 'CH1',
    startLevel: 1,
    endLevel: 10,
    names: { en: 'Night Touge', zh: '夜幕山道' },
    palette: {
      id: 1,
      code: 'CH1',
      background: '#05060a',
      asphalt: '#0e1014',
      rail: 'rgba(235, 240, 250, 0.9)',
      accent: '#38bdf8',
    },
  },
  {
    id: 2,
    badge: 'CH2',
    startLevel: 11,
    endLevel: 20,
    names: { en: 'Mist Canyon', zh: '暮雾峡谷' },
    palette: {
      id: 2,
      code: 'CH2',
      background: '#130b06',
      asphalt: '#1c1510',
      rail: 'rgba(250, 199, 92, 0.92)',
      accent: '#facc15',
    },
  },
  {
    id: 3,
    badge: 'CH3',
    startLevel: 21,
    endLevel: 30,
    names: { en: 'Monsoon Pass', zh: '季风雨岭' },
    palette: {
      id: 3,
      code: 'CH3',
      background: '#050b18',
      asphalt: '#0d1421',
      rail: 'rgba(143, 214, 252, 0.9)',
      accent: '#22d3ee',
    },
  },
  {
    id: 4,
    badge: 'CH4',
    startLevel: 31,
    endLevel: 40,
    names: { en: 'Razor Gorge', zh: '赤岩险谷' },
    palette: {
      id: 4,
      code: 'CH4',
      background: '#140608',
      asphalt: '#1d0d0e',
      rail: 'rgba(252, 107, 87, 0.92)',
      accent: '#ff573d',
    },
  },
  {
    id: 5,
    badge: 'CH5',
    startLevel: 41,
    endLevel: 50,
    names: { en: 'Frost Summit', zh: '霜雪绝顶' },
    palette: {
      id: 5,
      code: 'CH5',
      background: '#08101d',
      asphalt: '#111b29',
      rail: 'rgba(219, 245, 255, 0.94)',
      accent: '#7dd3fc',
    },
  },
  {
    id: 6,
    badge: 'CH6',
    startLevel: 51,
    endLevel: 60,
    names: { en: 'Ember Caldera', zh: '熔岩火山口' },
    palette: {
      id: 6,
      code: 'CH6',
      background: '#180904',
      asphalt: '#210f0a',
      rail: 'rgba(255, 138, 46, 0.92)',
      accent: '#ff731f',
    },
  },
  {
    id: 7,
    badge: 'CH7',
    startLevel: 61,
    endLevel: 70,
    names: { en: 'Glacier Ridge', zh: '冰川脊线' },
    palette: {
      id: 7,
      code: 'CH7',
      background: '#041318',
      asphalt: '#0b1c22',
      rail: 'rgba(173, 247, 242, 0.92)',
      accent: '#33e6d9',
    },
  },
  {
    id: 8,
    badge: 'CH8',
    startLevel: 71,
    endLevel: 80,
    names: { en: 'Eclipse Cliff', zh: '月蚀峭壁' },
    palette: {
      id: 8,
      code: 'CH8',
      background: '#0e0617',
      asphalt: '#160d20',
      rail: 'rgba(209, 158, 255, 0.92)',
      accent: '#b875ff',
    },
  },
  {
    id: 9,
    badge: 'CH9',
    startLevel: 81,
    endLevel: 90,
    names: { en: 'Tempest Spire', zh: '风暴尖塔' },
    palette: {
      id: 9,
      code: 'CH9',
      background: '#05110c',
      asphalt: '#0b1a13',
      rail: 'rgba(112, 245, 173, 0.92)',
      accent: '#38eb8f',
    },
  },
  {
    id: 10,
    badge: 'CH10',
    startLevel: 91,
    endLevel: 100,
    names: { en: 'Apex Zenith', zh: '巅峰山道' },
    palette: {
      id: 10,
      code: 'CH10',
      background: '#0f0d05',
      asphalt: '#16130b',
      rail: 'rgba(255, 217, 82, 0.96)',
      accent: '#ffcc33',
    },
  },
]

export function getTodaySeed(date = new Date()): number {
  const y = date.getFullYear()
  const m = date.getMonth() + 1
  const d = date.getDate()
  return y * 10000 + m * 100 + d
}

export function formatSeedTag(seed: number): string {
  const mmdd = Math.abs(seed) % 10000
  const m = Math.floor(mmdd / 100)
  const d = mmdd % 100
  return `#${String(m).padStart(2, '0')}${String(d).padStart(2, '0')}`
}

export function getPlayableStages(todaySeed = getTodaySeed()): StageSpec[] {
  return [
    {
      id: 'daily',
      kind: 'daily',
      levelNumber: null,
      chapterId: 1,
      runMode: 'scoreAttack30s',
      durationSeconds: 30,
      seed: todaySeed,
      hasGuideLine: false,
      mechanics: ['apex', 'boostPad'],
      starThresholds: null,
      names: { en: `Daily Touge ${formatSeedTag(todaySeed)}`, zh: `每日山道 ${formatSeedTag(todaySeed)}` },
      subtitles: { en: '30s Score Attack · Global Daily Seed', zh: '30 秒积分赛 · 每日固定种子' },
    },
    {
      id: 'trial-1',
      kind: 'campaign',
      levelNumber: 1,
      chapterId: 1,
      runMode: 'timeTrial',
      durationSeconds: 22,
      seed: 10101,
      hasGuideLine: true,
      mechanics: ['apex'],
      starThresholds: { threeStar: 19.5, twoStar: 23.0, oneStar: 29.0 },
      names: { en: 'L1 · First Hairpins', zh: 'L1 · 初识发夹弯' },
      subtitles: { en: 'Ch 1 · Racing Line & Apex Rhythm', zh: '第 1 章 · 走线引导与切弯节奏' },
    },
    {
      id: 'trial-2',
      kind: 'campaign',
      levelNumber: 2,
      chapterId: 2,
      runMode: 'timeTrial',
      durationSeconds: 24,
      seed: 20212,
      hasGuideLine: false,
      mechanics: ['apex', 'boostPad'],
      starThresholds: { threeStar: 20.0, twoStar: 24.0, oneStar: 30.0 },
      names: { en: 'L2 · Canyon Boost', zh: 'L2 · 峡谷加速带' },
      subtitles: { en: 'Ch 2 · High-Speed Boost Pads', zh: '第 2 章 · 高速连弯与地面加速带' },
    },
    {
      id: 'trial-3',
      kind: 'campaign',
      levelNumber: 3,
      chapterId: 3,
      runMode: 'timeTrial',
      durationSeconds: 25,
      seed: 30324,
      hasGuideLine: false,
      mechanics: ['apex', 'wet'],
      starThresholds: { threeStar: 22.0, twoStar: 26.5, oneStar: 33.0 },
      names: { en: 'L3 · Monsoon Rain', zh: 'L3 · 暴雨湿滑岭' },
      subtitles: { en: 'Ch 3 · Wet Low-Grip Drift Zones', zh: '第 3 章 · 积水湿滑低抓地力弯道' },
    },
    {
      id: 'trial-4',
      kind: 'campaign',
      levelNumber: 4,
      chapterId: 4,
      runMode: 'timeTrial',
      durationSeconds: 25,
      seed: 40435,
      hasGuideLine: false,
      mechanics: ['gravel', 'obstacle'],
      starThresholds: { threeStar: 23.0, twoStar: 27.5, oneStar: 34.0 },
      names: { en: 'L4 · Razor Obstacles', zh: 'L4 · 险谷碎石路障' },
      subtitles: { en: 'Ch 4 · Gravel Drag & Road Barriers', zh: '第 4 章 · 碎石减速区与弯道障碍物' },
    },
    {
      id: 'trial-5',
      kind: 'campaign',
      levelNumber: 5,
      chapterId: 5,
      runMode: 'timeTrial',
      durationSeconds: 26,
      seed: 50546,
      hasGuideLine: false,
      mechanics: ['ice', 'boostPad', 'apex'],
      starThresholds: { threeStar: 22.5, twoStar: 27.0, oneStar: 34.0 },
      names: { en: 'L5 · Frost Switchbacks', zh: 'L5 · 冰峰连续发夹' },
      subtitles: { en: 'Ch 5 · Ice Drift & Early Counter-Steer', zh: '第 5 章 · 冰面长滑移与提前反打' },
    },
  ]
}

export function getChapterPalette(chapterId: number): CampaignChapterMeta['palette'] {
  return CAMPAIGN_CHAPTERS.find((c) => c.id === chapterId)?.palette ?? CAMPAIGN_CHAPTERS[0].palette
}

// Deterministic Mulberry32 PRNG
function createRng(seed: number) {
  let a = (seed ^ 0x48414952) >>> 0
  return () => {
    a |= 0
    a = (a + 0x6d2b79f5) | 0
    let t = Math.imul(a ^ (a >>> 15), 1 | a)
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296
  }
}

function clamp(v: number, min: number, max: number): number {
  return Math.max(min, Math.min(max, v))
}

function lerp(a: number, b: number, t: number): number {
  return a + (b - a) * t
}

function dist(a: Vec2, b: Vec2): number {
  return Math.hypot(b.x - a.x, b.y - a.y)
}

function sampleCatmullRom(controls: Vec2[], subdivisions: number): Vec2[] {
  if (controls.length < 2) return controls
  const out: Vec2[] = []
  for (let i = 0; i < controls.length - 1; i++) {
    const p0 = controls[Math.max(0, i - 1)]
    const p1 = controls[i]
    const p2 = controls[i + 1]
    const p3 = controls[Math.min(controls.length - 1, i + 2)]
    for (let s = 0; s < subdivisions; s++) {
      const t = s / subdivisions
      const t2 = t * t
      const t3 = t2 * t
      const x =
        0.5 *
        (2 * p1.x +
          (-p0.x + p2.x) * t +
          (2 * p0.x - 5 * p1.x + 4 * p2.x - p3.x) * t2 +
          (-p0.x + 3 * p1.x - 3 * p2.x + p3.x) * t3)
      const y =
        0.5 *
        (2 * p1.y +
          (-p0.y + p2.y) * t +
          (2 * p0.y - 5 * p1.y + 4 * p2.y - p3.y) * t2 +
          (-p0.y + 3 * p1.y - 3 * p2.y + p3.y) * t3)
      out.push({ x, y })
    }
  }
  out.push(controls[controls.length - 1])
  return out
}

function resampleUniform(raw: Vec2[], spacing: number): Vec2[] {
  if (raw.length < 2) return raw
  const resampled: Vec2[] = [raw[0]]
  let accum = 0
  let prev = raw[0]

  for (let i = 1; i < raw.length; i++) {
    let curr = raw[i]
    let segLen = dist(prev, curr)
    while (accum + segLen >= spacing && segLen > 1e-6) {
      const need = spacing - accum
      const ratio = need / segLen
      const pt = { x: lerp(prev.x, curr.x, ratio), y: lerp(prev.y, curr.y, ratio) }
      resampled.push(pt)
      prev = pt
      segLen = dist(prev, curr)
      accum = 0
    }
    accum += segLen
    prev = curr
  }
  return resampled
}

export function generateTrackForStage(stage: StageSpec): GeneratedTrack {
  const rng = createRng(stage.seed)
  const halfWidth = stage.chapterId === 4 ? 36 : DEFAULT_HALF_WIDTH
  const cornerCount = stage.runMode === 'scoreAttack30s' ? 14 : 7

  const controls: Vec2[] = [
    { x: 0, y: 200 },
    { x: 0, y: 100 },
    { x: 0, y: 0 },
    { x: 0, y: -110 },
  ]

  let currentX = 0
  let currentY = -110
  let side = rng() < 0.5 ? 1 : -1

  for (let i = 0; i < cornerCount; i++) {
    const isHairpin = i % 2 === 1 || rng() < 0.55
    const swing = isHairpin ? lerp(115, 165, rng()) : lerp(75, 120, rng())
    const advanceY = isHairpin ? lerp(160, 210, rng()) : lerp(180, 235, rng())

    const targetX = side * swing
    const midY = currentY - advanceY * 0.48
    const endY = currentY - advanceY
    const leadX = lerp(currentX, targetX, isHairpin ? 0.8 : 0.55)

    controls.push({ x: leadX, y: midY })
    controls.push({ x: targetX, y: endY })

    currentX = targetX
    currentY = endY
    side = -side
  }

  controls.push({ x: currentX * 0.4, y: currentY - 150 })
  controls.push({ x: 0, y: currentY - 310 })
  controls.push({ x: 0, y: currentY - 480 })

  const raw = sampleCatmullRom(controls, 14)
  const pts = resampleUniform(raw, 10)

  const surfaces: SurfaceType[] = new Array(pts.length).fill('asphalt')
  const primarySurface: SurfaceType = stage.mechanics.includes('ice')
    ? 'ice'
    : stage.mechanics.includes('gravel')
      ? 'gravel'
      : stage.mechanics.includes('wet')
        ? 'wet'
        : 'asphalt'

  if (primarySurface !== 'asphalt') {
    for (let i = 28; i < pts.length - 36; i++) {
      const band = Math.floor((i - 28) / 28)
      if (band % 2 === 0) surfaces[i] = primarySurface
    }
  }

  const trackPoints: TrackPoint[] = []
  let distance = 0

  for (let i = 0; i < pts.length; i++) {
    const pPrev = pts[Math.max(0, i - 1)]
    const pCurr = pts[i]
    const pNext = pts[Math.min(pts.length - 1, i + 1)]
    if (i > 0) distance += dist(pts[i - 1], pCurr)

    const dx = pNext.x - pPrev.x
    const dy = pNext.y - pPrev.y
    const len = Math.hypot(dx, dy) || 1
    const tangent = { x: dx / len, y: dy / len }
    // Right-hand normal when moving along -Y: (-dy, dx) -> (+1, 0)
    const normal = { x: -tangent.y, y: tangent.x }

    let curvature = 0
    if (i > 0 && i < pts.length - 1) {
      const a1 = Math.atan2(pCurr.y - pPrev.y, pCurr.x - pPrev.x)
      const a2 = Math.atan2(pNext.y - pCurr.y, pNext.x - pCurr.x)
      let da = a2 - a1
      while (da > Math.PI) da -= Math.PI * 2
      while (da < -Math.PI) da += Math.PI * 2
      curvature = da / 10
    }

    trackPoints.push({
      position: pCurr,
      tangent,
      normal,
      distance,
      curvature,
      halfWidth,
      surface: surfaces[i],
    })
  }

  const totalLength = trackPoints[trackPoints.length - 1]?.distance ?? 0
  const startDistance = 200
  const finishDistance = stage.runMode === 'timeTrial' ? Math.max(startDistance + 400, totalLength - 320) : totalLength - 180

  const { apexZones, cornerWarnings } = extractApexes(trackPoints, startDistance + 110, finishDistance - 80)

  const boostPads: BoostPad[] = []
  if (stage.mechanics.includes('boostPad')) {
    let padId = 1
    for (let i = 34; i < trackPoints.length - 44; i += 44) {
      const tp = trackPoints[i]
      if (tp.distance >= finishDistance - 90) break
      if (Math.abs(tp.curvature) > 0.011) continue
      const lat = (padId % 2 === 0 ? 1 : -1) * halfWidth * 0.22
      boostPads.push({
        id: padId++,
        distance: tp.distance,
        length: 34,
        lateralOffset: lat,
        width: 16,
        centerPoint: {
          x: tp.position.x + tp.normal.x * lat,
          y: tp.position.y + tp.normal.y * lat,
        },
        tangent: tp.tangent,
      })
    }
  }

  const obstacles: TrackObstacle[] = []
  if (stage.mechanics.includes('obstacle')) {
    let obsId = 1
    for (let i = 42; i < trackPoints.length - 48; i += 38) {
      const tp = trackPoints[i]
      if (tp.distance >= finishDistance - 100) break
      const sideSign = obsId % 2 === 0 ? 1 : -1
      const lat = sideSign * halfWidth * 0.45
      obstacles.push({
        id: obsId++,
        distance: tp.distance,
        lateralOffset: lat,
        radius: 6.5,
        position: {
          x: tp.position.x + tp.normal.x * lat,
          y: tp.position.y + tp.normal.y * lat,
        },
      })
    }
  }

  const guideLinePoints: Vec2[] = stage.hasGuideLine
    ? trackPoints.map((tp) => {
        const apexBias = clamp(tp.curvature * 1400, -1, 1) * (tp.halfWidth * 0.42)
        return {
          x: tp.position.x + tp.normal.x * apexBias,
          y: tp.position.y + tp.normal.y * apexBias,
        }
      })
    : []

  return {
    seed: stage.seed,
    halfWidth,
    points: trackPoints,
    totalLength,
    startDistance,
    finishDistance,
    apexZones,
    cornerWarnings,
    boostPads,
    obstacles,
    guideLinePoints,
  }
}

function extractApexes(
  points: TrackPoint[],
  minDist: number,
  maxDist: number,
): { apexZones: ApexZone[]; cornerWarnings: CornerWarning[] } {
  const apexZones: ApexZone[] = []
  const cornerWarnings: CornerWarning[] = []
  let nextId = 1
  let i = 8

  while (i < points.length - 12) {
    const pt = points[i]
    if (pt.distance < minDist || pt.distance > maxDist) {
      i++
      continue
    }
    const absCurv = Math.abs(pt.curvature)
    if (absCurv < 0.0065) {
      i++
      continue
    }

    const dir = pt.curvature >= 0 ? 1 : -1
    let peakIdx = i
    let peakCurv = absCurv
    let j = i + 1
    while (j < points.length - 8 && Math.sign(points[j].curvature) === dir && Math.abs(points[j].curvature) >= 0.004) {
      if (Math.abs(points[j].curvature) > peakCurv) {
        peakCurv = Math.abs(points[j].curvature)
        peakIdx = j
      }
      j++
    }

    const startIdx = Math.max(2, peakIdx - 5)
    const endIdx = Math.min(points.length - 2, peakIdx + 5)
    const innerArcPoints: Vec2[] = []
    for (let k = startIdx; k <= endIdx; k++) {
      const p = points[k]
      const offset = dir * (p.halfWidth - 6)
      innerArcPoints.push({
        x: p.position.x + p.normal.x * offset,
        y: p.position.y + p.normal.y * offset,
      })
    }

    const peakPt = points[peakIdx]
    const peakOffset = dir * (peakPt.halfWidth - 6)
    const apexId = nextId++
    apexZones.push({
      id: apexId,
      turnDirection: dir,
      startDistance: points[startIdx].distance,
      endDistance: points[endIdx].distance,
      peakDistance: peakPt.distance,
      peakPoint: {
        x: peakPt.position.x + peakPt.normal.x * peakOffset,
        y: peakPt.position.y + peakPt.normal.y * peakOffset,
      },
      innerArcPoints,
    })

    cornerWarnings.push({
      apexId,
      turnDirection: dir,
      triggerDistance: Math.max(0, points[startIdx].distance - 85),
      cornerDistance: points[startIdx].distance,
      anchorPoint: points[startIdx].position,
    })

    i = Math.max(j + 8, peakIdx + 12)
  }

  return { apexZones, cornerWarnings }
}

export function sampleTrackAtDistance(track: GeneratedTrack, distance: number): TrackPoint {
  const pts = track.points
  if (pts.length === 0) {
    return {
      position: { x: 0, y: 0 },
      tangent: { x: 0, y: -1 },
      normal: { x: 1, y: 0 },
      distance: 0,
      curvature: 0,
      halfWidth: track.halfWidth,
      surface: 'asphalt',
    }
  }
  const idx = clamp(Math.round(distance / 10), 0, pts.length - 1)
  return pts[idx]
}

export function queryTrack(track: GeneratedTrack, point: Vec2, hintIndex = 0): TrackQuery {
  const pts = track.points
  if (pts.length === 0) {
    return {
      segmentIndex: 0,
      centerlinePoint: { x: 0, y: 0 },
      tangent: { x: 0, y: -1 },
      normal: { x: 1, y: 0 },
      lateralOffset: 0,
      distanceAlongTrack: 0,
      wallClearance: track.halfWidth,
      halfWidth: track.halfWidth,
      surface: 'asphalt',
      progress: 0,
      isPastFinish: false,
      activeApex: null,
      upcomingWarning: null,
      activeBoostPad: null,
    }
  }

  const start = clamp(hintIndex - 16, 0, pts.length - 1)
  const end = clamp(hintIndex + 28, 0, pts.length - 1)
  let bestIdx = start
  let bestDistSq = Number.POSITIVE_INFINITY

  for (let i = start; i <= end; i++) {
    const dx = point.x - pts[i].position.x
    const dy = point.y - pts[i].position.y
    const dSq = dx * dx + dy * dy
    if (dSq < bestDistSq) {
      bestDistSq = dSq
      bestIdx = i
    }
  }

  // Fallback global search if drifted far away
  if (bestDistSq > 140 * 140) {
    for (let i = 0; i < pts.length; i++) {
      const dx = point.x - pts[i].position.x
      const dy = point.y - pts[i].position.y
      const dSq = dx * dx + dy * dy
      if (dSq < bestDistSq) {
        bestDistSq = dSq
        bestIdx = i
      }
    }
  }

  const tp = pts[bestIdx]
  const dx = point.x - tp.position.x
  const dy = point.y - tp.position.y
  const lateralOffset = dx * tp.normal.x + dy * tp.normal.y
  const wallClearance = tp.halfWidth - Math.abs(lateralOffset)
  const span = Math.max(1, track.finishDistance - track.startDistance)
  const progress = clamp((tp.distance - track.startDistance) / span, 0, 1)

  const activeApex =
    track.apexZones.find((z) => tp.distance >= z.startDistance && tp.distance <= z.endDistance) ?? null
  const upcomingWarning =
    track.cornerWarnings.find((w) => tp.distance >= w.triggerDistance && tp.distance <= w.cornerDistance) ?? null
  const activeBoostPad =
    track.boostPads.find(
      (p) =>
        Math.abs(tp.distance - p.distance) <= p.length * 0.55 &&
        Math.abs(lateralOffset - p.lateralOffset) <= p.width * 0.72,
    ) ?? null

  return {
    segmentIndex: bestIdx,
    centerlinePoint: tp.position,
    tangent: tp.tangent,
    normal: tp.normal,
    lateralOffset,
    distanceAlongTrack: tp.distance,
    wallClearance,
    halfWidth: tp.halfWidth,
    surface: tp.surface,
    progress,
    isPastFinish: tp.distance >= track.finishDistance,
    activeApex,
    upcomingWarning,
    activeBoostPad,
  }
}
