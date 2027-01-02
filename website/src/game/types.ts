export type SurfaceType = 'asphalt' | 'wet' | 'gravel' | 'ice'

export type RunMode = 'scoreAttack30s' | 'timeTrial'

export type ControlMode = 'roll' | 'crown'

export type TrackMechanicTag = 'apex' | 'boostPad' | 'wet' | 'gravel' | 'ice' | 'obstacle'

export interface Vec2 {
  x: number
  y: number
}

export interface TrackPoint {
  position: Vec2
  tangent: Vec2
  normal: Vec2
  distance: number
  curvature: number
  halfWidth: number
  surface: SurfaceType
}

export interface ApexZone {
  id: number
  /** -1 for left turn (inner apex on left), +1 for right turn. */
  turnDirection: number
  startDistance: number
  endDistance: number
  peakDistance: number
  peakPoint: Vec2
  innerArcPoints: Vec2[]
}

export interface CornerWarning {
  apexId: number
  turnDirection: number
  triggerDistance: number
  cornerDistance: number
  anchorPoint: Vec2
}

export interface BoostPad {
  id: number
  distance: number
  length: number
  lateralOffset: number
  width: number
  centerPoint: Vec2
  tangent: Vec2
}

export interface TrackObstacle {
  id: number
  distance: number
  lateralOffset: number
  radius: number
  position: Vec2
}

export interface TrackQuery {
  segmentIndex: number
  centerlinePoint: Vec2
  tangent: Vec2
  normal: Vec2
  lateralOffset: number
  distanceAlongTrack: number
  wallClearance: number
  halfWidth: number
  surface: SurfaceType
  progress: number
  isPastFinish: boolean
  activeApex: ApexZone | null
  upcomingWarning: CornerWarning | null
  activeBoostPad: BoostPad | null
}

export interface GeneratedTrack {
  seed: number
  halfWidth: number
  points: TrackPoint[]
  totalLength: number
  startDistance: number
  finishDistance: number
  apexZones: ApexZone[]
  cornerWarnings: CornerWarning[]
  boostPads: BoostPad[]
  obstacles: TrackObstacle[]
  guideLinePoints: Vec2[]
}

export interface ChapterPalette {
  id: number
  code: string
  background: string
  asphalt: string
  rail: string
  accent: string
}

export interface StageSpec {
  id: string
  kind: 'daily' | 'campaign'
  levelNumber: number | null
  chapterId: number
  runMode: RunMode
  durationSeconds: number
  seed: number
  hasGuideLine: boolean
  mechanics: TrackMechanicTag[]
  starThresholds: { threeStar: number; twoStar: number; oneStar: number } | null
  names: { en: string; zh: string }
  subtitles: { en: string; zh: string }
}

export interface CampaignChapterMeta {
  id: number
  badge: string
  startLevel: number
  endLevel: number
  names: { en: string; zh: string }
  palette: ChapterPalette
}

export interface SteeringInput {
  /** Normalized steering in [-1, 1] (-1 left, +1 right). */
  steering: number
  /** Quick flick impulse in [-1, 1] to kick the tail out. */
  flickImpulse: number
  handbrake: boolean
  nitroBoost: boolean
}

export interface CarState {
  position: Vec2
  carHeading: number
  velocityAngle: number
  slipAngle: number
  grip: number
  speed: number
  trackSegmentIndex: number
}

export type SkidColorState = 'normal' | 'apexGold' | 'wallRed'

export interface SkidSegment {
  leftStart: Vec2
  leftEnd: Vec2
  rightStart: Vec2
  rightEnd: Vec2
  color: SkidColorState
  createdAt: number
}

export interface SparkParticle {
  position: Vec2
  velocity: Vec2
  remainingLife: number
  isGold: boolean
}

export interface TraceSample {
  x: number
  y: number
  isApex: boolean
}

export interface RunSummary {
  stageId: string
  runMode: RunMode
  score: number
  maxCombo: number
  maxSlipDegrees: number
  apexCount: number
  wallTapCount: number
  nitroCount: number
  elapsedTime: number
  starsEarned: number
  trace: TraceSample[]
}

export type DriftSfxEvent =
  | 'apex'
  | 'wallTap'
  | 'wallHit'
  | 'nitro'
  | 'boostPad'
  | 'finish'
  | 'driftTick'

export const SURFACE_PHYSICS: Record<SurfaceType, { grip: number; drag: number; label: string | null }> = {
  asphalt: { grip: 1.0, drag: 1.0, label: null },
  wet: { grip: 0.78, drag: 1.04, label: 'WATER' },
  gravel: { grip: 0.72, drag: 1.16, label: 'GRAVEL' },
  ice: { grip: 0.52, drag: 0.94, label: 'ICE' },
}
