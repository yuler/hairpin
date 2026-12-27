// Vertical bottom-to-top Live Mini Map SVG renderer (iPhone full-detail card + Watch borderless simplified)
(function () {
  // Normalized vertical winding touge track (bottom y=132 start -> top y=10 finish)
  // Coordinates in 52x142 viewBox preserving realistic hairpin geometry
  const FULL_PATH = 'M 26 132 C 26 122, 12 118, 12 108 C 12 96, 40 96, 40 84 C 40 72, 10 74, 10 60 C 10 48, 42 50, 42 36 C 42 25, 16 26, 20 15 L 26 10'
  // Driven portion up to ~38% (from start y=132 up to y=84)
  const DRIVEN_PATH = 'M 26 132 C 26 122, 12 118, 12 108 C 12 96, 40 96, 40 84'
  // Upcoming portion from y=84 to finish y=10
  const UPCOMING_ASPHALT_1 = 'M 40 84 C 40 72, 10 74, 10 60'
  const UPCOMING_WET = 'M 10 60 C 10 48, 42 50, 42 36'
  const UPCOMING_ICE = 'M 42 36 C 42 25, 16 26, 20 15 L 26 10'

  // Sharp hairpin bends (high curvature apex zones) in upcoming road
  const HAIRPINS = [
    'M 16 71 C 10 69, 10 64, 10 60 C 10 56, 13 53, 18 51', // sharp left hairpin
    'M 34 46 C 41 44, 42 40, 42 36 C 42 31, 38 28, 33 26', // sharp right hairpin
  ]

  function renderIphoneMiniMap(opts = {}) {
    const progressPct = opts.progressPct == null ? 38 : opts.progressPct
    const isCountdown = Boolean(opts.countdown)
    const playerPt = isCountdown ? { x: 26, y: 130 } : (opts.player || { x: 38, y: 84 })
    const ghostPt = opts.ghost || null
    const opponentPt = opts.opponent || null

    const drivenSvg = isCountdown
      ? ''
      : `<path d="${DRIVEN_PATH}" fill="none" stroke="rgba(255,255,255,0.22)" stroke-width="4.2" stroke-linecap="round" stroke-linejoin="round" />`

    const upcomingRoadSvg = isCountdown
      ? `<path d="${FULL_PATH}" fill="none" stroke="rgba(255,255,255,0.52)" stroke-width="4.2" stroke-linecap="round" stroke-linejoin="round" />
         <path d="${UPCOMING_WET}" fill="none" stroke="#57c7ff" stroke-width="4.2" stroke-linecap="round" opacity="0.82" />
         <path d="${UPCOMING_ICE}" fill="none" stroke="#b8f2ff" stroke-width="4.2" stroke-linecap="round" opacity="0.88" />`
      : `<path d="${UPCOMING_ASPHALT_1}" fill="none" stroke="rgba(255,255,255,0.72)" stroke-width="4.2" stroke-linecap="round" />
         <path d="${UPCOMING_WET}" fill="none" stroke="#57c7ff" stroke-width="4.2" stroke-linecap="round" opacity="0.88" />
         <path d="${UPCOMING_ICE}" fill="none" stroke="#b8f2ff" stroke-width="4.2" stroke-linecap="round" opacity="0.92" />`

    const hairpinSvg = HAIRPINS.map((d) => `
      <path d="${d}" fill="none" stroke="#fb923c" stroke-width="6.8" stroke-linecap="round" opacity="0.28" />
      <path d="${d}" fill="none" stroke="#f97316" stroke-width="2.6" stroke-linecap="round" />`).join('')

    // Boost pads (cyan diamonds/dots on straight/exit)
    const boostSvg = `
      <circle cx="25" cy="68" r="2.2" fill="#38bdf8" stroke="#e0f2fe" stroke-width="0.7" />
      <circle cx="29" cy="43" r="2.2" fill="#38bdf8" stroke="#e0f2fe" stroke-width="0.7" />`

    const ghostSvg = ghostPt
      ? `<circle cx="${ghostPt.x}" cy="${ghostPt.y}" r="3.4" fill="rgba(56,189,248,0.42)" stroke="rgba(186,230,253,0.9)" stroke-width="1" />`
      : ''

    const opponentSvg = opponentPt
      ? `<circle cx="${opponentPt.x}" cy="${opponentPt.y}" r="5.8" fill="rgba(56,189,248,0.28)" />
         <circle cx="${opponentPt.x}" cy="${opponentPt.y}" r="3.6" fill="#38bdf8" stroke="#ffffff" stroke-width="1.1" />`
      : ''

    const playerSvg = `
      <circle cx="${playerPt.x}" cy="${playerPt.y}" r="6.8" fill="rgba(251,191,36,0.32)" />
      <circle cx="${playerPt.x}" cy="${playerPt.y}" r="3.9" fill="#fbbf24" stroke="#ffffff" stroke-width="1.2" />`

    return `
      <div class="mm-iphone-card">
        <svg viewBox="0 0 52 142">
          <!-- Outer soft silhouette -->
          <path d="${FULL_PATH}" fill="none" stroke="rgba(255,255,255,0.10)" stroke-width="7.5" stroke-linecap="round" stroke-linejoin="round" />
          ${drivenSvg}
          ${upcomingRoadSvg}
          ${hairpinSvg}
          ${boostSvg}
          <!-- Start (green) & Finish (red) -->
          <circle cx="26" cy="132" r="2.8" fill="#30d158" />
          <circle cx="26" cy="10" r="3.0" fill="#ff453a" stroke="#fff" stroke-width="0.8" />
          ${ghostSvg}
          ${opponentSvg}
          ${playerSvg}
        </svg>
        <span class="mm-iphone-foot">${isCountdown ? 'READY' : `${progressPct}%`}</span>
      </div>`
  }

  // Watch Ultra-Thin Edge Corner Progress Rail (only ~12px wide, hugs right bezel)
  function renderWatchMiniMap(opts = {}) {
    const progress = opts.progress == null ? 0.34 : opts.progress // 0 = bottom (y=110), 1 = top (y=8)
    const ghostProgress = opts.ghostProgress == null ? null : opts.ghostProgress
    const yStart = 110
    const yEnd = 8
    const yAt = (p) => yStart - p * (yStart - yEnd)
    const py = yAt(progress)

    // Hairpin ticks: { p: progress 0..1, dir: -1 (left) | +1 (right) }
    const hairpins = opts.hairpins || [
      { p: 0.18, dir: -1 },
      { p: 0.48, dir: -1 },
      { p: 0.68, dir: 1 },
      { p: 0.86, dir: -1 },
    ]

    const ticksSvg = hairpins.map(({ p, dir }) => {
      const ty = yAt(p)
      const passed = p < progress
      const x0 = 7
      const x1 = dir < 0 ? 2.2 : 11.8
      const color = passed ? 'rgba(255,255,255,0.22)' : '#f97316'
      const glow = passed ? '' : `<line x1="${x0}" y1="${ty.toFixed(1)}" x2="${x1}" y2="${ty.toFixed(1)}" stroke="#fb923c" stroke-width="4.2" stroke-linecap="round" opacity="0.28" />`
      return `${glow}<line x1="${x0}" y1="${ty.toFixed(1)}" x2="${x1}" y2="${ty.toFixed(1)}" stroke="${color}" stroke-width="2.0" stroke-linecap="round" />`
    }).join('')

    const ghostSvg = ghostProgress != null
      ? `<circle cx="7" cy="${yAt(ghostProgress).toFixed(1)}" r="2.4" fill="rgba(56,189,248,0.50)" stroke="#bae6fd" stroke-width="0.8" />`
      : ''

    return `
      <div class="mm-watch-rail">
        <svg viewBox="0 0 14 118">
          <!-- Soft dark halo behind hairline so it stays readable without any box -->
          <line x1="7" y1="${yStart}" x2="7" y2="${yEnd}" stroke="rgba(5,5,7,0.68)" stroke-width="5" stroke-linecap="round" />
          <!-- Driven lower segment (dimmed) -->
          <line x1="7" y1="${yStart}" x2="7" y2="${py.toFixed(1)}" stroke="rgba(255,255,255,0.22)" stroke-width="2" stroke-linecap="round" />
          <!-- Upcoming upper segment (soft bright) -->
          <line x1="7" y1="${py.toFixed(1)}" x2="7" y2="${yEnd}" stroke="rgba(255,255,255,0.68)" stroke-width="2" stroke-linecap="round" />
          <!-- Left / Right hairpin directional ticks -->
          ${ticksSvg}
          <!-- Start (green) & Finish (red) dots -->
          <circle cx="7" cy="${yStart}" r="2.0" fill="#30d158" />
          <circle cx="7" cy="${yEnd}" r="2.1" fill="#ff453a" />
          ${ghostSvg}
          <!-- Player glowing gold dot -->
          <circle cx="7" cy="${py.toFixed(1)}" r="4.8" fill="rgba(251,191,36,0.32)" />
          <circle cx="7" cy="${py.toFixed(1)}" r="2.7" fill="#fbbf24" stroke="#ffffff" stroke-width="0.9" />
        </svg>
      </div>`
  }

  window.MM_MAP = { renderIphoneMiniMap, renderWatchMiniMap }
})()
