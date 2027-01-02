import { queryTrack } from './tracks'
import {
  type CarState,
  type GeneratedTrack,
  type SteeringInput,
  SURFACE_PHYSICS,
  type TrackQuery,
  type Vec2,
} from './types'

export const PHYSICS_CONFIG = {
  maxSpeed: 126,
  minSpeed: 54,
  handbrakeMinSpeed: 24,
  accelRate: 62,
  driftDragFactor: 42,
  handbrakeDragFactor: 138,
  baseTurnRate: 2.25,
  flickYawBoost: 1.2,
  velocityFollowRate: 5.4,
  gripRecoveryRate: 2.4,
  minDriftGrip: 0.24,
  sweetSpotMinDeg: 20,
  sweetSpotMaxDeg: 55,
  spinOutDeg: 70,
  sweetSpotSteerSoftening: 0.72,
  sweetSpotCounterDamping: 1.15,
  carHalfWidth: 7,
  wallTapMargin: 4.5,
  wallBounceSpeedRetention: 0.68,
  nitroSpeedMultiplier: 1.32,
  nitroAccelBonus: 88,
} as const

export function clamp(v: number, min: number, max: number): number {
  return Math.max(min, Math.min(max, v))
}

export function lerp(a: number, b: number, t: number): number {
  return a + (b - a) * t
}

export function normalizeAngle(rad: number): number {
  let a = rad
  while (a > Math.PI) a -= Math.PI * 2
  while (a < -Math.PI) a += Math.PI * 2
  return a
}

export function radToDeg(rad: number): number {
  return (rad * 180) / Math.PI
}

export function degToRad(deg: number): number {
  return (deg * Math.PI) / 180
}

export interface CarStepResult {
  query: TrackQuery
  didSpinOut: boolean
  didHitWall: boolean
  hitObstacleId: number | null
  isWallTapping: boolean
  wallContact: Vec2 | null
  finalSlipDeg: number
  isInSweetSpot: boolean
  isDrifting: boolean
}

export function stepCarPhysics(params: {
  car: CarState
  lastQuery: TrackQuery
  track: GeneratedTrack
  input: SteeringInput
  dt: number
  nitroActive: boolean
  externalSpeedMultiplier: number
  ignoredObstacles: Map<number, number>
}): CarStepResult {
  const { car, track, input, dt, nitroActive, externalSpeedMultiplier, ignoredObstacles } = params
  const cfg = PHYSICS_CONFIG
  const steer = clamp(input.steering, -1, 1)
  const currentSlipDeg = Math.abs(radToDeg(car.slipAngle))
  const wasInSweetSpot = currentSlipDeg >= cfg.sweetSpotMinDeg && currentSlipDeg <= cfg.sweetSpotMaxDeg

  const surfaceInfo = SURFACE_PHYSICS[params.lastQuery.surface]
  const surfaceGrip = surfaceInfo.grip
  const surfaceDrag = surfaceInfo.drag

  // 1. Dynamic rear-tire grip
  let targetGrip = surfaceGrip
  const effectiveMinGrip = Math.max(0.14, cfg.minDriftGrip * surfaceGrip)
  if (input.handbrake) {
    targetGrip = effectiveMinGrip
  } else if (Math.abs(input.flickImpulse) > 0.1) {
    targetGrip = effectiveMinGrip + 0.08 * surfaceGrip
  } else if (Math.abs(steer) > 0.55 || currentSlipDeg >= 16) {
    const slipFactor = clamp(currentSlipDeg / 48, 0, 1)
    targetGrip = lerp(0.62 * surfaceGrip, effectiveMinGrip + 0.1 * surfaceGrip, slipFactor)
  }

  const gripRate = targetGrip < car.grip ? cfg.gripRecoveryRate * 2.6 : cfg.gripRecoveryRate * surfaceGrip
  car.grip = clamp(
    car.grip + (targetGrip - car.grip) * Math.min(1, gripRate * dt),
    effectiveMinGrip,
    Math.max(effectiveMinGrip, surfaceGrip),
  )

  // 2. Yaw rate with 20°-55° sweet-spot assist
  const steerScale = wasInSweetSpot ? cfg.sweetSpotSteerSoftening : 1
  let yawRate = steer * cfg.baseTurnRate * steerScale
  if (Math.abs(input.flickImpulse) > 0.1) {
    yawRate += input.flickImpulse * cfg.flickYawBoost
  }
  if (input.handbrake && Math.abs(steer) > 0.05) {
    yawRate *= 1.32
  }
  if (wasInSweetSpot) {
    const targetSlipRad = degToRad(34) * (car.slipAngle >= 0 ? 1 : -1)
    const slipError = normalizeAngle(targetSlipRad - car.slipAngle)
    yawRate += slipError * cfg.sweetSpotCounterDamping
  }

  car.carHeading = normalizeAngle(car.carHeading + yawRate * dt)

  // 3. Velocity chases heading based on dynamic rear grip
  const headingDelta = normalizeAngle(car.carHeading - car.velocityAngle)
  const follow = Math.min(1, cfg.velocityFollowRate * car.grip * dt)
  car.velocityAngle = normalizeAngle(car.velocityAngle + headingDelta * follow)
  car.slipAngle = normalizeAngle(car.carHeading - car.velocityAngle)

  // 4. Forgiving spin-out (> 70°)
  const postSlipDeg = Math.abs(radToDeg(car.slipAngle))
  let didSpinOut = false
  if (postSlipDeg > cfg.spinOutDeg) {
    didSpinOut = true
    car.speed = Math.max(cfg.minSpeed, car.speed * 0.72)
    const sign = car.slipAngle >= 0 ? 1 : -1
    car.carHeading = normalizeAngle(car.velocityAngle + sign * degToRad(36))
    car.slipAngle = normalizeAngle(car.carHeading - car.velocityAngle)
    car.grip = Math.max(car.grip, 0.65)
  }

  // 5. Auto-throttle + drift drag + nitro/boost
  const slipNorm = clamp(Math.abs(radToDeg(car.slipAngle)) / 60, 0, 1)
  let accel = input.handbrake ? 0 : cfg.accelRate * (1 - 0.55 * slipNorm)
  accel -= slipNorm * slipNorm * cfg.driftDragFactor * surfaceDrag
  if (surfaceDrag > 1.01) accel -= (surfaceDrag - 1) * 65
  if (input.handbrake) accel -= cfg.handbrakeDragFactor

  const extMult = Math.max(1, externalSpeedMultiplier)
  const effectiveNitro = nitroActive || extMult > 1.01
  if (nitroActive) accel += cfg.nitroAccelBonus
  else if (extMult > 1.01) accel += cfg.nitroAccelBonus * 0.72

  const targetMax = nitroActive
    ? cfg.maxSpeed * Math.max(cfg.nitroSpeedMultiplier, extMult)
    : cfg.maxSpeed * extMult
  const floorSpeed = input.handbrake ? cfg.handbrakeMinSpeed : Math.min(car.speed, cfg.minSpeed)

  if (!effectiveNitro && car.speed > cfg.maxSpeed) {
    car.speed = Math.max(cfg.maxSpeed, car.speed - 56 * dt)
  } else {
    car.speed = clamp(car.speed + accel * dt, floorSpeed, targetMax)
  }

  // 6. Integrate position + resolve obstacles & guardrails
  car.position = {
    x: car.position.x + Math.cos(car.velocityAngle) * car.speed * dt,
    y: car.position.y + Math.sin(car.velocityAngle) * car.speed * dt,
  }

  let query = queryTrack(track, car.position, car.trackSegmentIndex)
  car.trackSegmentIndex = query.segmentIndex

  let didHitWall = false
  let hitObstacleId: number | null = null
  let isWallTapping = false
  let wallContact: Vec2 | null = null

  for (const obs of track.obstacles) {
    if (ignoredObstacles.has(obs.id)) continue
    if (Math.abs(obs.distance - query.distanceAlongTrack) > obs.radius + 14) continue
    const dx = car.position.x - obs.position.x
    const dy = car.position.y - obs.position.y
    const minDist = obs.radius + cfg.carHalfWidth
    const dSq = dx * dx + dy * dy
    if (dSq < minDist * minDist) {
      didHitWall = true
      hitObstacleId = obs.id
      const openSide = obs.lateralOffset >= 0 ? -1 : 1
      const d = Math.sqrt(dSq) || 1
      const pushX = dx / d + query.normal.x * openSide * 1.15 + query.tangent.x * 0.35
      const pushY = dy / d + query.normal.y * openSide * 1.15 + query.tangent.y * 0.35
      const pushLen = Math.hypot(pushX, pushY) || 1
      car.position = {
        x: obs.position.x + (pushX / pushLen) * (minDist + 2.5),
        y: obs.position.y + (pushY / pushLen) * (minDist + 2.5),
      }
      const tangentAngle = Math.atan2(query.tangent.y, query.tangent.x)
      car.velocityAngle = normalizeAngle(tangentAngle + openSide * degToRad(14))
      car.carHeading = normalizeAngle(
        car.velocityAngle + normalizeAngle(car.carHeading - car.velocityAngle) * 0.35,
      )
      car.slipAngle = normalizeAngle(car.carHeading - car.velocityAngle)
      car.speed = Math.max(Math.min(car.speed, cfg.minSpeed), car.speed * 0.65)
      wallContact = obs.position
      query = queryTrack(track, car.position, car.trackSegmentIndex)
      car.trackSegmentIndex = query.segmentIndex
      break
    }
  }

  const maxLat = Math.max(4, query.halfWidth - cfg.carHalfWidth)
  if (Math.abs(query.lateralOffset) > maxLat) {
    didHitWall = true
    const side = query.lateralOffset >= 0 ? 1 : -1
    const clampedOffset = side * (maxLat - 1.5)
    car.position = {
      x: query.centerlinePoint.x + query.normal.x * clampedOffset,
      y: query.centerlinePoint.y + query.normal.y * clampedOffset,
    }
    wallContact = {
      x: query.centerlinePoint.x + query.normal.x * side * query.halfWidth,
      y: query.centerlinePoint.y + query.normal.y * side * query.halfWidth,
    }
    const tangentAngle = Math.atan2(query.tangent.y, query.tangent.x)
    car.velocityAngle = normalizeAngle(tangentAngle - side * degToRad(12))
    car.carHeading = normalizeAngle(
      car.velocityAngle + normalizeAngle(car.carHeading - car.velocityAngle) * 0.35,
    )
    car.slipAngle = normalizeAngle(car.carHeading - car.velocityAngle)
    car.speed = Math.max(cfg.minSpeed, car.speed * cfg.wallBounceSpeedRetention)
    car.grip = Math.max(car.grip, 0.72)
    query = queryTrack(track, car.position, car.trackSegmentIndex)
    car.trackSegmentIndex = query.segmentIndex
  } else {
    const finalSlipDeg = Math.abs(radToDeg(car.slipAngle))
    const clearance = query.wallClearance - cfg.carHalfWidth
    if (finalSlipDeg >= 18 && clearance <= cfg.wallTapMargin) {
      isWallTapping = true
      const side = query.lateralOffset >= 0 ? 1 : -1
      wallContact = {
        x: query.centerlinePoint.x + query.normal.x * side * query.halfWidth,
        y: query.centerlinePoint.y + query.normal.y * side * query.halfWidth,
      }
    }
  }

  const finalSlipDeg = Math.abs(radToDeg(car.slipAngle))
  return {
    query,
    didSpinOut,
    didHitWall,
    hitObstacleId,
    isWallTapping,
    wallContact,
    finalSlipDeg,
    isInSweetSpot: finalSlipDeg >= cfg.sweetSpotMinDeg && finalSlipDeg <= cfg.sweetSpotMaxDeg,
    isDrifting: finalSlipDeg >= 14,
  }
}
