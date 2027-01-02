// Vehicle slip-angle and collision solver lives in ./carStep.ts.
import { clamp, normalizeAngle, radToDeg, stepCarPhysics } from './carStep'
import { generateTrackForStage, queryTrack, sampleTrackAtDistance } from './tracks'
import type {
  CarState,
  DriftSfxEvent,
  GeneratedTrack,
  RunSummary,
  SkidColorState,
  SkidSegment,
  SparkParticle,
  StageSpec,
  SteeringInput,
  TraceSample,
  TrackQuery,
  Vec2,
} from './types'

export { PHYSICS_CONFIG } from './carStep'

export const FIXED_DT = 1 / 60

const COMBO_LADDER = [1, 2, 3, 5] as const
const MAX_SKIDS = 110
const MAX_SPARKS = 24

export interface StepOutcome {
  events: DriftSfxEvent[]
  bannerEvent: 'apex' | 'wallTap' | 'nitro' | 'boostPad' | 'wallHit' | null
  finishedNow: boolean
}

export class RunSession {
  public readonly stage: StageSpec
  public readonly track: GeneratedTrack
  public car: CarState
  public lastQuery: TrackQuery
  public elapsedTime = 0
  public isFinished = false
  public score = 0
  public comboIndex = 0
  public maxCombo = 1
  public maxSlipDegrees = 0
  public apexCount = 0
  public wallTapCount = 0
  public nitroCount = 0
  public nitroCharge = 0.25
  public nitroTimer = 0
  public boostPadTimer = 0
  public apexExitBoostTimer = 0
  public driftChainTimer = 0
  public lastDriftSign = 0
  public skidSegments: SkidSegment[] = []
  public sparks: SparkParticle[] = []
  public trace: TraceSample[] = []
  public isDrifting = false
  public isInSweetSpot = false

  private prevRearLeft: Vec2 | null = null
  private prevRearRight: Vec2 | null = null
  private scoredApexIds = new Set<number>()
  private triggeredBoostPadIds = new Set<number>()
  private ignoredObstacles = new Map<number, number>()
  private wallTapCooldown = 0
  private driftTickAccum = 0
  private traceAccum = 0

  constructor(stage: StageSpec, track?: GeneratedTrack) {
    this.stage = stage
    this.track = track ?? generateTrackForStage(stage)
    const startPt = sampleTrackAtDistance(this.track, this.track.startDistance)
    const heading = Math.atan2(startPt.tangent.y, startPt.tangent.x)
    this.car = {
      position: { ...startPt.position },
      carHeading: heading,
      velocityAngle: heading,
      slipAngle: 0,
      grip: 1,
      speed: 78,
      trackSegmentIndex: Math.round(this.track.startDistance / 10),
    }
    this.lastQuery = queryTrack(this.track, this.car.position, this.car.trackSegmentIndex)
  }

  public get combo(): number {
    return COMBO_LADDER[this.comboIndex]
  }

  public get remainingTime(): number {
    return Math.max(0, this.stage.durationSeconds - this.elapsedTime)
  }

  public get isNitroActive(): boolean {
    return this.nitroTimer > 0
  }

  public get isNitroReady(): boolean {
    return this.nitroCharge >= 1 && this.nitroTimer <= 0
  }

  public get isBoostPadActive(): boolean {
    return this.boostPadTimer > 0
  }

  public get slipDegrees(): number {
    return radToDeg(this.car.slipAngle)
  }

  public triggerNitro(): boolean {
    if (!this.isNitroReady || this.isFinished) return false
    this.nitroCharge = 0
    this.nitroTimer = 1.5
    this.nitroCount += 1
    return true
  }

  public computeAutopilotInput(): SteeringInput {
    const lookAheadDist = Math.min(this.track.totalLength - 40, this.lastQuery.distanceAlongTrack + 90)
    const targetPt = sampleTrackAtDistance(this.track, lookAheadDist)
    const toTarget = Math.atan2(targetPt.position.y - this.car.position.y, targetPt.position.x - this.car.position.x)
    const err = normalizeAngle(toTarget - this.car.carHeading)
    const curvatureBoost = clamp(targetPt.curvature * 32, -0.45, 0.45)
    const steering = clamp(err * 2.1 + curvatureBoost, -1, 1)
    const sharp = Math.abs(targetPt.curvature) > 0.011
    return {
      steering,
      flickImpulse: sharp ? Math.sign(steering) * 0.45 : 0,
      handbrake: false,
      nitroBoost: this.isNitroReady && Math.abs(targetPt.curvature) < 0.005,
    }
  }

  public cameraCenter(viewportHeight: number): Vec2 {
    const lookAhead = Math.min(72, viewportHeight * 0.22)
    return {
      x: this.car.position.x + this.lastQuery.tangent.x * lookAhead,
      y: this.car.position.y + this.lastQuery.tangent.y * lookAhead,
    }
  }

  public step(input: SteeringInput, dt = FIXED_DT, attractMode = false): StepOutcome {
    if (this.isFinished) {
      return { events: [], bannerEvent: null, finishedNow: false }
    }

    const clampedDt = clamp(dt, 1 / 240, 1 / 20)
    const events: DriftSfxEvent[] = []
    let bannerEvent: StepOutcome['bannerEvent'] = null

    if (input.nitroBoost && this.triggerNitro()) {
      events.push('nitro')
      bannerEvent = 'nitro'
    }

    this.elapsedTime += clampedDt
    this.nitroTimer = Math.max(0, this.nitroTimer - clampedDt)
    this.boostPadTimer = Math.max(0, this.boostPadTimer - clampedDt)
    this.apexExitBoostTimer = Math.max(0, this.apexExitBoostTimer - clampedDt)
    this.driftChainTimer = Math.max(0, this.driftChainTimer - clampedDt)
    this.wallTapCooldown = Math.max(0, this.wallTapCooldown - clampedDt)

    for (const [obsId, until] of this.ignoredObstacles) {
      if (this.elapsedTime >= until) this.ignoredObstacles.delete(obsId)
    }

    const extMult = Math.max(
      this.boostPadTimer > 0 ? 1.28 : 1,
      this.apexExitBoostTimer > 0 ? 1.18 : 1,
    )

    const phys = stepCarPhysics({
      car: this.car,
      lastQuery: this.lastQuery,
      track: this.track,
      input,
      dt: clampedDt,
      nitroActive: this.nitroTimer > 0,
      externalSpeedMultiplier: extMult,
      ignoredObstacles: this.ignoredObstacles,
    })

    if (phys.hitObstacleId !== null) {
      this.ignoredObstacles.set(phys.hitObstacleId, this.elapsedTime + 0.65)
    }

    const query = phys.query
    this.lastQuery = query
    this.isInSweetSpot = phys.isInSweetSpot
    this.isDrifting = phys.isDrifting
    this.maxSlipDegrees = Math.max(this.maxSlipDegrees, Math.round(phys.finalSlipDeg))

    let skidColor: SkidColorState = 'normal'

    if (query.activeBoostPad && !this.triggeredBoostPadIds.has(query.activeBoostPad.id)) {
      this.triggeredBoostPadIds.add(query.activeBoostPad.id)
      this.boostPadTimer = 0.85
      this.score += 120 * this.combo
      events.push('boostPad')
      bannerEvent = 'boostPad'
    }

    if (phys.didHitWall || phys.didSpinOut) {
      this.comboIndex = 0
      skidColor = 'wallRed'
      if (phys.wallContact) this.spawnSparks(phys.wallContact, false, 6)
      events.push('wallHit')
      bannerEvent = 'wallHit'
    } else {
      if (this.isDrifting) {
        const driftSign = Math.sign(this.car.slipAngle)
        if (this.lastDriftSign !== 0 && driftSign !== 0 && driftSign !== this.lastDriftSign && this.driftChainTimer > 0) {
          this.bumpCombo()
        }
        this.lastDriftSign = driftSign
        this.driftChainTimer = 1.4

        const mult = this.isInSweetSpot ? 1.5 : 1
        this.score += Math.round(phys.finalSlipDeg * 0.45 * mult * this.combo * clampedDt * 12)
        this.nitroCharge = Math.min(1, this.nitroCharge + clampedDt * (this.isInSweetSpot ? 0.24 : 0.14))

        this.driftTickAccum += clampedDt
        if (this.driftTickAccum >= 0.18) {
          this.driftTickAccum = 0
          events.push('driftTick')
        }
      }

      if (query.activeApex) {
        const innerSide = query.activeApex.turnDirection
        const nearInner = innerSide * query.lateralOffset >= query.halfWidth * 0.22
        if (nearInner && (this.isDrifting || phys.finalSlipDeg >= 10)) {
          skidColor = 'apexGold'
          if (!this.scoredApexIds.has(query.activeApex.id)) {
            this.scoredApexIds.add(query.activeApex.id)
            this.apexCount += 1
            this.bumpCombo()
            this.score += 250 * this.combo
            this.nitroCharge = Math.min(1, this.nitroCharge + 0.28)
            this.apexExitBoostTimer = 0.65
            this.spawnSparks(query.activeApex.peakPoint, true, 7)
            events.push('apex')
            bannerEvent = 'apex'
          }
        }
      }

      if (phys.isWallTapping && this.wallTapCooldown <= 0) {
        this.wallTapCooldown = 0.45
        this.wallTapCount += 1
        this.score += 150 * this.combo
        this.nitroCharge = Math.min(1, this.nitroCharge + 0.15)
        if (phys.wallContact) this.spawnSparks(phys.wallContact, true, 5)
        events.push('wallTap')
        if (!bannerEvent) bannerEvent = 'wallTap'
      }
    }

    this.recordSkids(skidColor)
    this.updateSparks(clampedDt)

    this.traceAccum += clampedDt
    if (this.traceAccum >= 0.12) {
      this.traceAccum = 0
      this.trace.push({ x: this.car.position.x, y: this.car.position.y, isApex: skidColor === 'apexGold' })
    }

    if (attractMode) {
      if (query.distanceAlongTrack >= this.track.finishDistance - 40) {
        const reset = new RunSession(this.stage, this.track)
        this.car = reset.car
        this.lastQuery = reset.lastQuery
        this.skidSegments = []
        this.sparks = []
        this.scoredApexIds.clear()
        this.triggeredBoostPadIds.clear()
      }
      return { events: [], bannerEvent: null, finishedNow: false }
    }

    const finishedNow =
      this.stage.runMode === 'timeTrial'
        ? query.isPastFinish || this.elapsedTime >= 60
        : this.elapsedTime >= this.stage.durationSeconds || query.isPastFinish

    if (finishedNow) {
      this.isFinished = true
      events.push('finish')
    }

    return { events, bannerEvent, finishedNow }
  }

  public getSummary(): RunSummary {
    let starsEarned = 1
    if (this.stage.runMode === 'timeTrial' && this.stage.starThresholds) {
      const { threeStar, twoStar } = this.stage.starThresholds
      starsEarned = this.elapsedTime <= threeStar ? 3 : this.elapsedTime <= twoStar ? 2 : 1
    } else {
      starsEarned = this.score >= 4500 ? 3 : this.score >= 2200 ? 2 : 1
    }

    return {
      stageId: this.stage.id,
      runMode: this.stage.runMode,
      score: this.score,
      maxCombo: this.maxCombo,
      maxSlipDegrees: this.maxSlipDegrees,
      apexCount: this.apexCount,
      wallTapCount: this.wallTapCount,
      nitroCount: this.nitroCount,
      elapsedTime: this.elapsedTime,
      starsEarned,
      trace: this.trace,
    }
  }

  private bumpCombo() {
    this.comboIndex = Math.min(COMBO_LADDER.length - 1, this.comboIndex + 1)
    this.maxCombo = Math.max(this.maxCombo, this.combo)
  }

  private recordSkids(color: SkidColorState) {
    const cosH = Math.cos(this.car.carHeading)
    const sinH = Math.sin(this.car.carHeading)
    const rearX = this.car.position.x - cosH * 10
    const rearY = this.car.position.y - sinH * 10
    const rightX = -sinH * 5
    const rightY = cosH * 5
    const rearLeft = { x: rearX - rightX, y: rearY - rightY }
    const rearRight = { x: rearX + rightX, y: rearY + rightY }

    if (this.isDrifting && this.prevRearLeft && this.prevRearRight) {
      const stepDist = Math.hypot(rearLeft.x - this.prevRearLeft.x, rearLeft.y - this.prevRearLeft.y)
      if (stepDist > 1 && stepDist < 28) {
        this.skidSegments.push({
          leftStart: this.prevRearLeft,
          leftEnd: rearLeft,
          rightStart: this.prevRearRight,
          rightEnd: rearRight,
          color,
          createdAt: this.elapsedTime,
        })
        if (this.skidSegments.length > MAX_SKIDS) {
          this.skidSegments.splice(0, this.skidSegments.length - MAX_SKIDS)
        }
      }
    }

    this.prevRearLeft = rearLeft
    this.prevRearRight = rearRight
  }

  private spawnSparks(origin: Vec2, isGold: boolean, count: number) {
    for (let i = 0; i < count; i++) {
      const angle = (Math.PI * 2 * i) / count + ((this.elapsedTime * 7) % 1)
      const speed = 35 + (i % 3) * 24
      this.sparks.push({
        position: { ...origin },
        velocity: { x: Math.cos(angle) * speed, y: Math.sin(angle) * speed },
        remainingLife: 0.28 + (i % 2) * 0.12,
        isGold,
      })
    }
    if (this.sparks.length > MAX_SPARKS) {
      this.sparks.splice(0, this.sparks.length - MAX_SPARKS)
    }
  }

  private updateSparks(dt: number) {
    for (let i = this.sparks.length - 1; i >= 0; i--) {
      const s = this.sparks[i]
      s.position.x += s.velocity.x * dt
      s.position.y += s.velocity.y * dt
      s.remainingLife -= dt
      if (s.remainingLife <= 0) this.sparks.splice(i, 1)
    }
  }
}
