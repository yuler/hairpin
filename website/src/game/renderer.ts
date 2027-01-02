import type { RunSession } from './physics'
import { getChapterPalette, sampleTrackAtDistance } from './tracks'
import type { SurfaceType, Vec2 } from './types'

export const WATCH_CANVAS_W = 296
export const WATCH_CANVAS_H = 310

const SURFACE_OVERLAY: Record<SurfaceType, string | null> = {
  asphalt: null,
  wet: 'rgba(56, 189, 248, 0.18)',
  gravel: 'rgba(217, 160, 91, 0.22)',
  ice: 'rgba(186, 230, 253, 0.26)',
}

export function drawHairpinStage(
  ctx: CanvasRenderingContext2D,
  session: RunSession,
  options: { isHandbrakeActive: boolean; logicalWidth?: number; logicalHeight?: number },
): void {
  const width = options.logicalWidth ?? WATCH_CANVAS_W
  const height = options.logicalHeight ?? WATCH_CANVAS_H
  const palette = getChapterPalette(session.stage.chapterId)
  const cam = session.cameraCenter(height)
  const centerX = width * 0.5
  const centerY = height * 0.58
  const zoom = 1.15

  const toScreen = (w: Vec2): Vec2 => ({
    x: centerX + (w.x - cam.x) * zoom,
    y: centerY + (w.y - cam.y) * zoom,
  })

  // 0. Chapter OLED backdrop
  ctx.fillStyle = palette.background
  ctx.fillRect(0, 0, width, height)

  const pts = session.track.points
  if (pts.length < 2) return
  const idx = session.car.trackSegmentIndex
  const startIdx = Math.max(0, idx - 22)
  const endIdx = Math.min(pts.length - 1, idx + 44)

  // 1. Road asphalt polygon
  ctx.beginPath()
  for (let i = startIdx; i <= endIdx; i++) {
    const p = pts[i]
    const left = toScreen({
      x: p.position.x - p.normal.x * p.halfWidth,
      y: p.position.y - p.normal.y * p.halfWidth,
    })
    if (i === startIdx) ctx.moveTo(left.x, left.y)
    else ctx.lineTo(left.x, left.y)
  }
  for (let i = endIdx; i >= startIdx; i--) {
    const p = pts[i]
    const right = toScreen({
      x: p.position.x + p.normal.x * p.halfWidth,
      y: p.position.y + p.normal.y * p.halfWidth,
    })
    ctx.lineTo(right.x, right.y)
  }
  ctx.closePath()
  ctx.fillStyle = palette.asphalt
  ctx.fill()

  // 1a. Surface grip zones (wet / gravel / ice)
  for (let i = startIdx; i < endIdx; i++) {
    const p0 = pts[i]
    const p1 = pts[i + 1]
    const overlay = SURFACE_OVERLAY[p0.surface]
    if (!overlay) continue
    const l0 = toScreen({ x: p0.position.x - p0.normal.x * p0.halfWidth, y: p0.position.y - p0.normal.y * p0.halfWidth })
    const r0 = toScreen({ x: p0.position.x + p0.normal.x * p0.halfWidth, y: p0.position.y + p0.normal.y * p0.halfWidth })
    const r1 = toScreen({ x: p1.position.x + p1.normal.x * p1.halfWidth, y: p1.position.y + p1.normal.y * p1.halfWidth })
    const l1 = toScreen({ x: p1.position.x - p1.normal.x * p1.halfWidth, y: p1.position.y - p1.normal.y * p1.halfWidth })
    ctx.beginPath()
    ctx.moveTo(l0.x, l0.y)
    ctx.lineTo(r0.x, r0.y)
    ctx.lineTo(r1.x, r1.y)
    ctx.lineTo(l1.x, l1.y)
    ctx.closePath()
    ctx.fillStyle = overlay
    ctx.fill()
  }

  // 1b. Center dashed line
  ctx.save()
  ctx.beginPath()
  for (let i = startIdx; i <= endIdx; i++) {
    const c = toScreen(pts[i].position)
    if (i === startIdx) ctx.moveTo(c.x, c.y)
    else ctx.lineTo(c.x, c.y)
  }
  ctx.strokeStyle = 'rgba(255,255,255,0.14)'
  ctx.lineWidth = 1.5
  ctx.setLineDash([7, 9])
  ctx.stroke()
  ctx.restore()

  // 1c. Onboarding guide line
  if (session.track.guideLinePoints.length >= 2) {
    ctx.save()
    ctx.beginPath()
    const gEnd = Math.min(session.track.guideLinePoints.length - 1, endIdx)
    for (let i = startIdx; i <= gEnd; i++) {
      const g = toScreen(session.track.guideLinePoints[i])
      if (i === startIdx) ctx.moveTo(g.x, g.y)
      else ctx.lineTo(g.x, g.y)
    }
    ctx.strokeStyle = 'rgba(56, 189, 248, 0.36)'
    ctx.lineWidth = 1.8
    ctx.setLineDash([5, 6])
    ctx.stroke()
    ctx.restore()
  }

  // 1d. Guardrails
  ctx.strokeStyle = palette.rail
  ctx.lineWidth = 2.6
  ctx.lineCap = 'round'
  ctx.lineJoin = 'round'
  for (const side of [-1, 1] as const) {
    ctx.beginPath()
    for (let i = startIdx; i <= endIdx; i++) {
      const p = pts[i]
      const pt = toScreen({
        x: p.position.x + p.normal.x * p.halfWidth * side,
        y: p.position.y + p.normal.y * p.halfWidth * side,
      })
      if (i === startIdx) ctx.moveTo(pt.x, pt.y)
      else ctx.lineTo(pt.x, pt.y)
    }
    ctx.stroke()
  }

  // 1e. Boost Pads
  for (const pad of session.track.boostPads) {
    if (Math.abs(pad.distance - session.lastQuery.distanceAlongTrack) > 290) continue
    const pos = toScreen(pad.centerPoint)
    const angle = Math.atan2(pad.tangent.y, pad.tangent.x) + Math.PI / 2
    ctx.save()
    ctx.translate(pos.x, pos.y)
    ctx.rotate(angle)
    ctx.fillStyle = 'rgba(56, 189, 248, 0.22)'
    ctx.strokeStyle = '#38bdf8'
    ctx.lineWidth = 1.6
    ctx.beginPath()
    ctx.roundRect(-9, -15, 18, 30, 4)
    ctx.fill()
    ctx.stroke()
    // Double chevron inside pad
    const pulse = (session.elapsedTime * 28) % 10
    ctx.strokeStyle = '#7dd3fc'
    ctx.lineWidth = 2
    for (const oy of [-5, 5]) {
      const y = oy - pulse * 0.35 + 2
      ctx.beginPath()
      ctx.moveTo(-4.5, y + 3)
      ctx.lineTo(0, y - 2.5)
      ctx.lineTo(4.5, y + 3)
      ctx.stroke()
    }
    ctx.restore()
  }

  // 1f. Road Obstacles
  for (const obs of session.track.obstacles) {
    if (Math.abs(obs.distance - session.lastQuery.distanceAlongTrack) > 290) continue
    const p = toScreen(obs.position)
    ctx.beginPath()
    ctx.arc(p.x, p.y, obs.radius * zoom, 0, Math.PI * 2)
    ctx.fillStyle = '#ff453a'
    ctx.fill()
    ctx.lineWidth = 2
    ctx.strokeStyle = '#fbbf24'
    ctx.stroke()
  }

  // 1g. Checkered finish gate
  const finishDist = session.track.finishDistance
  if (
    finishDist >= session.lastQuery.distanceAlongTrack - 120 &&
    finishDist <= session.lastQuery.distanceAlongTrack + 340
  ) {
    const fp = sampleTrackAtDistance(session.track, finishDist)
    const cells = 6
    const cellW = (fp.halfWidth * 2) / cells
    const depth = 5.5
    for (let row = 0; row < 2; row++) {
      const along = (row - 0.5) * depth
      for (let col = 0; col < cells; col++) {
        const lat0 = -fp.halfWidth + col * cellW
        const lat1 = lat0 + cellW
        const a = toScreen({
          x: fp.position.x + fp.normal.x * lat0 + fp.tangent.x * (along - depth * 0.5),
          y: fp.position.y + fp.normal.y * lat0 + fp.tangent.y * (along - depth * 0.5),
        })
        const b = toScreen({
          x: fp.position.x + fp.normal.x * lat1 + fp.tangent.x * (along - depth * 0.5),
          y: fp.position.y + fp.normal.y * lat1 + fp.tangent.y * (along - depth * 0.5),
        })
        const c = toScreen({
          x: fp.position.x + fp.normal.x * lat1 + fp.tangent.x * (along + depth * 0.5),
          y: fp.position.y + fp.normal.y * lat1 + fp.tangent.y * (along + depth * 0.5),
        })
        const d = toScreen({
          x: fp.position.x + fp.normal.x * lat0 + fp.tangent.x * (along + depth * 0.5),
          y: fp.position.y + fp.normal.y * lat0 + fp.tangent.y * (along + depth * 0.5),
        })
        ctx.beginPath()
        ctx.moveTo(a.x, a.y)
        ctx.lineTo(b.x, b.y)
        ctx.lineTo(c.x, c.y)
        ctx.lineTo(d.x, d.y)
        ctx.closePath()
        ctx.fillStyle = (row + col) % 2 === 0 ? '#ffffff' : '#09090b'
        ctx.fill()
      }
    }
  }

  // 2. Golden dashed inner apex lines
  for (const zone of session.track.apexZones) {
    if (
      zone.endDistance < session.lastQuery.distanceAlongTrack - 120 ||
      zone.startDistance > session.lastQuery.distanceAlongTrack + 310 ||
      zone.innerArcPoints.length < 2
    ) {
      continue
    }
    ctx.save()
    ctx.beginPath()
    zone.innerArcPoints.forEach((p, i) => {
      const sp = toScreen(p)
      if (i === 0) ctx.moveTo(sp.x, sp.y)
      else ctx.lineTo(sp.x, sp.y)
    })
    ctx.strokeStyle = '#fbbf24'
    ctx.lineWidth = 2.4
    ctx.setLineDash([4, 4])
    ctx.stroke()
    ctx.restore()

    const peak = toScreen(zone.peakPoint)
    ctx.beginPath()
    ctx.arc(peak.x, peak.y, 4, 0, Math.PI * 2)
    ctx.fillStyle = 'rgba(251, 191, 36, 0.92)'
    ctx.fill()
    ctx.beginPath()
    ctx.arc(peak.x, peak.y, 9, 0, Math.PI * 2)
    ctx.strokeStyle = 'rgba(251, 191, 36, 0.45)'
    ctx.lineWidth = 1.3
    ctx.stroke()
  }

  // 3. Twin fading skid marks
  for (const seg of session.skidSegments) {
    const age = Math.max(0, session.elapsedTime - seg.createdAt)
    const alpha = Math.max(0.08, 0.78 - age * 0.25)
    const stroke =
      seg.color === 'apexGold'
        ? `rgba(251, 191, 36, ${alpha})`
        : seg.color === 'wallRed'
          ? `rgba(255, 69, 58, ${alpha * 0.85})`
          : `rgba(255, 255, 255, ${alpha * 0.55})`
    const ls = toScreen(seg.leftStart)
    const le = toScreen(seg.leftEnd)
    const rs = toScreen(seg.rightStart)
    const re = toScreen(seg.rightEnd)
    ctx.strokeStyle = stroke
    ctx.lineWidth = 2.2
    ctx.beginPath()
    ctx.moveTo(ls.x, ls.y)
    ctx.lineTo(le.x, le.y)
    ctx.moveTo(rs.x, rs.y)
    ctx.lineTo(re.x, re.y)
    ctx.stroke()
  }

  // 4. Sparks
  for (const sp of session.sparks) {
    const p = toScreen(sp.position)
    const tail = toScreen({
      x: sp.position.x - sp.velocity.x * 0.05,
      y: sp.position.y - sp.velocity.y * 0.05,
    })
    ctx.strokeStyle = sp.isGold ? '#fbbf24' : '#ff6961'
    ctx.lineWidth = 2
    ctx.beginPath()
    ctx.moveTo(p.x, p.y)
    ctx.lineTo(tail.x, tail.y)
    ctx.stroke()
  }

  // 5. Speed lines during Nitro / Boost Pad
  if (session.isNitroActive || session.isBoostPadActive) {
    ctx.save()
    ctx.strokeStyle = 'rgba(56, 189, 248, 0.32)'
    ctx.lineWidth = 1.5
    for (let i = 0; i < 6; i++) {
      const sideX = i < 3 ? 12 + i * 11 : width - 12 - (i - 3) * 11
      const y = ((session.elapsedTime * 360 + i * 57) % (height + 40)) - 20
      ctx.beginPath()
      ctx.moveTo(sideX, y)
      ctx.lineTo(sideX, y + 26)
      ctx.stroke()
    }
    ctx.restore()
  }

  // 6. Top-down sports car
  const carPos = toScreen(session.car.position)
  const isBoost = session.isNitroActive || session.isBoostPadActive
  ctx.save()
  ctx.translate(carPos.x, carPos.y)
  ctx.rotate(session.car.carHeading + Math.PI / 2)

  if (isBoost) {
    ctx.beginPath()
    ctx.moveTo(-4.5, 13)
    ctx.lineTo(0, 23)
    ctx.lineTo(4.5, 13)
    ctx.closePath()
    ctx.fillStyle = 'rgba(56, 189, 248, 0.92)'
    ctx.fill()
  }

  // Body
  ctx.fillStyle = '#ffffff'
  ctx.beginPath()
  ctx.roundRect(-8, -15, 16, 30, 5)
  ctx.fill()

  // Cabin
  ctx.fillStyle = '#09090b'
  ctx.beginPath()
  ctx.roundRect(-5.4, -7, 10.8, 10, 2.2)
  ctx.fill()

  // Taillights / Handbrake strip
  if (options.isHandbrakeActive) {
    ctx.fillStyle = 'rgba(255, 59, 48, 0.45)'
    ctx.beginPath()
    ctx.roundRect(-9, 11, 18, 7, 3)
    ctx.fill()
    ctx.fillStyle = '#ff6961'
    ctx.beginPath()
    ctx.roundRect(-7, 12.2, 14, 3.4, 1.5)
    ctx.fill()
  } else {
    ctx.fillStyle = '#ff3b30'
    ctx.beginPath()
    ctx.roundRect(-6.8, 12.6, 4.4, 2.6, 1)
    ctx.roundRect(2.4, 12.6, 4.4, 2.6, 1)
    ctx.fill()
  }
  ctx.restore()

  // 7. 0.5s pre-corner cyan chevrons
  if (session.lastQuery.upcomingWarning) {
    const isLeft = session.lastQuery.upcomingWarning.turnDirection < 0
    const baseX = isLeft ? width * 0.28 : width * 0.72
    const baseY = height * 0.22
    const dir = isLeft ? -1 : 1
    ctx.strokeStyle = 'rgba(56, 189, 248, 0.94)'
    ctx.lineWidth = 2.6
    ctx.lineCap = 'round'
    ctx.lineJoin = 'round'
    for (let k = 0; k < 2; k++) {
      const ox = baseX + k * dir * 9
      ctx.beginPath()
      ctx.moveTo(ox - dir * 5, baseY - 7)
      ctx.lineTo(ox + dir * 3.5, baseY)
      ctx.lineTo(ox - dir * 5, baseY + 7)
      ctx.stroke()
    }
  }
}
