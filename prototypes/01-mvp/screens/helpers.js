// Shared SVG helpers & pin builder for Hairpin Apple Watch MVP prototype
window.SCREENS = window.SCREENS || {}

window.HP = (function () {
  function esc(str) {
    return String(str).replace(/"/g, '&quot;')
  }

  function pin(num, note, style, right) {
    const cls = right ? 'pin pin-r' : 'pin'
    return `<span class="${cls}" style="${style}" data-note="${esc(note)}">${num}</span>`
  }

  // Daily Touge miniature silhouette (Hairpin + S-curve)
  function miniTrackSvg(goldTrace) {
    return `
      <svg viewBox="0 0 160 88" width="100%" height="100%" aria-hidden="true">
        <path d="M 18 72 C 42 72, 48 54, 42 36 C 36 18, 66 12, 74 28 C 82 44, 62 56, 86 64 C 110 72, 118 42, 108 24 C 102 14, 136 14, 142 30"
              fill="none" stroke="rgba(255,255,255,0.22)" stroke-width="11" stroke-linecap="round"/>
        <path d="M 18 72 C 42 72, 48 54, 42 36 C 36 18, 66 12, 74 28 C 82 44, 62 56, 86 64 C 110 72, 118 42, 108 24 C 102 14, 136 14, 142 30"
              fill="none" stroke="${goldTrace ? '#fbbf24' : '#ffffff'}" stroke-width="${goldTrace ? '2.6' : '2'}" stroke-linecap="round"
              ${goldTrace ? 'stroke-dasharray="140 12"' : ''}/>
        <circle cx="18" cy="72" r="3.5" fill="#30d158"/>
        <circle cx="142" cy="30" r="3.5" fill="#ff453a"/>
      </svg>
    `
  }

  // Main In-Run Hairpin Track SVG (180×224 viewBox, look-ahead camera offset ~25% forward)
  // state: 'apex' | 'wall', mode: 'arc' | 'diegetic' | 'bar'
  function runTrackSvg(state, mode) {
    const isWall = state === 'wall'
    const skidColor = isWall ? 'rgba(255,69,58,0.65)' : '#fbbf24'
    const carX = isWall ? 124 : 92
    const carY = isWall ? 128 : 138
    const carRot = isWall ? 52 : -28

    // Diegetic slip-angle halo around car for Variant B
    const diegeticRing = mode === 'diegetic'
      ? `
        <g transform="translate(${carX}, ${carY})">
          <path d="M -22 6 A 24 24 0 0 1 18 -14" fill="none" stroke="rgba(255,255,255,0.22)" stroke-width="3" stroke-linecap="round"/>
          <path d="M -10 -20 A 24 24 0 0 1 18 -14" fill="none" stroke="${isWall ? '#ff453a' : '#fbbf24'}" stroke-width="3.5" stroke-linecap="round"/>
        </g>
      `
      : ''

    // Wall sparks when wall-hit
    const sparks = isWall
      ? `
        <g stroke="#ff6961" stroke-width="1.8" stroke-linecap="round">
          <line x1="133" y1="122" x2="144" y2="112"/>
          <line x1="135" y1="129" x2="147" y2="128"/>
          <line x1="131" y1="135" x2="141" y2="144"/>
        </g>
      `
      : `
        <circle cx="62" cy="126" r="4" fill="#fbbf24" opacity="0.9"/>
        <circle cx="62" cy="126" r="9" fill="none" stroke="#fbbf24" stroke-width="1.2" opacity="0.55"/>
      `

    return `
      <svg class="track-svg" viewBox="0 0 180 224" preserveAspectRatio="xMidYMid slice" aria-hidden="true">
        <!-- Hairpin asphalt surface (shifted upward for 25% look-ahead) -->
        <path d="M 38 232 C 42 186, 126 164, 120 116 C 114 70, 36 68, 46 24 C 50 6, 92 -4, 124 -12"
              fill="none" stroke="#16161a" stroke-width="64" stroke-linecap="round"/>
        <!-- Outer & inner crisp OLED track walls -->
        <path d="M 38 232 C 42 186, 126 164, 120 116 C 114 70, 36 68, 46 24 C 50 6, 92 -4, 124 -12"
              fill="none" stroke="rgba(255,255,255,0.85)" stroke-width="66" stroke-linecap="round"/>
        <path d="M 38 232 C 42 186, 126 164, 120 116 C 114 70, 36 68, 46 24 C 50 6, 92 -4, 124 -12"
              fill="none" stroke="#000000" stroke-width="61" stroke-linecap="round"/>

        <!-- Upcoming hairpin 0.5s warning chevrons at top -->
        <g stroke="#38bdf8" stroke-width="2" fill="none" stroke-linecap="round" stroke-linejoin="round" opacity="0.9">
          <polyline points="58,42 51,36 58,30"/>
          <polyline points="66,42 59,36 66,30"/>
        </g>

        <!-- Inner Apex Kiss dashed line -->
        <path d="M 78 156 C 64 142, 58 128, 66 112"
              fill="none" stroke="#fbbf24" stroke-width="2.2" stroke-dasharray="4 4" stroke-linecap="round"/>

        <!-- Drift twin skid marks -->
        <path d="M 52 214 C 66 184, 96 166, ${carX - 6} ${carY + 8}"
              fill="none" stroke="${skidColor}" stroke-width="2.2" opacity="0.7" stroke-linecap="round"/>
        <path d="M 62 218 C 76 188, 106 170, ${carX + 4} ${carY + 12}"
              fill="none" stroke="${skidColor}" stroke-width="2.2" opacity="0.45" stroke-linecap="round"/>

        ${diegeticRing}
        ${sparks}

        <!-- Minimal top-down sports car with neon tail lights -->
        <g transform="translate(${carX}, ${carY}) rotate(${carRot})">
          <rect x="-8" y="-15" width="16" height="30" rx="4.5" fill="#ffffff"/>
          <rect x="-5.5" y="-7" width="11" height="10" rx="2" fill="#09090b"/>
          <rect x="-7" y="13" width="4.5" height="2.5" rx="1" fill="#ff3b30"/>
          <rect x="2.5" y="13" width="4.5" height="2.5" rx="1" fill="#ff3b30"/>
        </g>
      </svg>
    `
  }

  // Edge-Arc HUD SVG for Variant A
  function edgeArcSvg(isWall) {
    const gaugeColor = isWall ? '#ff453a' : '#fbbf24'
    const slipDash = isWall ? '66 140' : '46 140'
    return `
      <svg class="hud-arc-svg" viewBox="0 0 180 224" aria-hidden="true">
        <!-- Left edge: 30s track progress arc -->
        <path d="M 10 54 L 10 170" fill="none" stroke="rgba(255,255,255,0.14)" stroke-width="3.5" stroke-linecap="round"/>
        <path d="M 10 92 L 10 170" fill="none" stroke="#38bdf8" stroke-width="3.5" stroke-linecap="round"/>
        <!-- Right edge: Steering & Slip-Angle arc (20°-55° sweet spot highlighted) -->
        <path d="M 170 54 L 170 170" fill="none" stroke="rgba(255,255,255,0.14)" stroke-width="4" stroke-linecap="round"/>
        <path d="M 170 76 L 170 124" fill="none" stroke="rgba(251,191,36,0.35)" stroke-width="4" stroke-linecap="round"/>
        <path d="M 170 170 L 170 84" fill="none" stroke="${gaugeColor}" stroke-width="4" stroke-dasharray="${slipDash}" stroke-linecap="round"/>
      </svg>
    `
  }

  function globeIconSvg() {
    return `
      <svg viewBox="0 0 24 24" aria-hidden="true">
        <circle cx="12" cy="12" r="9"/>
        <path d="M3.6 9h16.8M3.6 15h16.8M12 3a14 14 0 0 0 0 18M12 3a14 14 0 0 1 0 18"/>
      </svg>
    `
  }

  // Distinct miniature track silhouettes for Curated Stages (S1–S4) grid thumbnails
  function miniStageSvg(tag, hasRecord) {
    const paths = {
      S1: 'M 14 54 C 34 54, 42 22, 68 24 C 94 26, 96 52, 124 38 C 136 32, 140 20, 146 18',
      S2: 'M 16 56 C 40 56, 44 38, 40 24 C 36 12, 68 10, 76 24 C 84 38, 66 48, 92 52 C 118 56, 122 24, 144 20',
      S3: 'M 18 56 L 52 54 C 66 54, 66 36, 46 36 L 34 36 C 20 36, 20 18, 42 18 L 106 18 C 122 18, 122 36, 102 36 L 96 36 C 82 36, 82 54, 106 54 L 144 48',
      S4: 'M 20 56 C 48 56, 36 40, 62 36 C 88 32, 58 16, 90 16 C 118 16, 104 42, 128 42 C 140 42, 142 26, 146 16',
    }
    const d = paths[tag] || paths.S2
    const roadWidth = tag === 'S1' ? 12 : (tag === 'S4' ? 7 : 9.5)
    return `
      <svg viewBox="0 0 160 72" width="100%" height="100%" aria-hidden="true">
        <path d="${d}" fill="none" stroke="rgba(255,255,255,0.22)" stroke-width="${roadWidth}" stroke-linecap="round" stroke-linejoin="round"/>
        <path d="${d}" fill="none" stroke="${hasRecord ? '#fbbf24' : 'rgba(255,255,255,0.65)'}" stroke-width="${hasRecord ? '2.4' : '1.6'}" stroke-linecap="round" stroke-linejoin="round" ${hasRecord ? 'stroke-dasharray="96 10"' : ''}/>
      </svg>
    `
  }

  // Digital Crown icon matching iOS SF Symbol `digitalcrown.arrow.clockwise`
  function crownIconSvg() {
    return `
      <svg viewBox="0 0 24 24" aria-hidden="true">
        <!-- Vertical Digital Crown cylinder -->
        <rect x="8.5" y="6.5" width="7" height="11" rx="2.4" stroke-width="1.8"/>
        <path d="M10.5 9.5h3M10.5 12h3M10.5 14.5h3" stroke-width="1.4" stroke-linecap="round" opacity="0.7"/>
        <!-- Clockwise rotation arrow curving around the crown -->
        <path d="M5.4 8.2A8 8 0 0 1 18.6 8.2" stroke-width="1.8" stroke-linecap="round"/>
        <path d="M16.2 8.2h2.8V5.4" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"/>
      </svg>
    `
  }

  // Unified Wrist Roll icon: tilted Apple Watch silhouette + curved left/right tilt arrows
  function wristRollIconSvg() {
    return `
      <svg viewBox="0 0 24 24" aria-hidden="true">
        <!-- Slightly tilted Apple Watch face + strap nubs -->
        <g transform="rotate(-14 12 12)">
          <path d="M10.2 5.4h3.6M10.2 18.6h3.6" stroke-width="1.7" stroke-linecap="round" opacity="0.7"/>
          <rect x="8.2" y="7.4" width="7.6" height="9.2" rx="2.1" stroke-width="1.85"/>
        </g>
        <!-- Left & right curved tilt arrows indicating wrist roll -->
        <path d="M5.4 8.6a8.2 8.2 0 0 0 0 6.8" stroke-width="1.75" stroke-linecap="round"/>
        <path d="M3.6 10.1l1.8-1.8 1.5 2" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round"/>
        <path d="M18.6 15.4a8.2 8.2 0 0 0 0-6.8" stroke-width="1.75" stroke-linecap="round"/>
        <path d="M20.4 13.9l-1.8 1.8-1.5-2" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round"/>
      </svg>
    `
  }

  return { pin, miniTrackSvg, miniStageSvg, runTrackSvg, edgeArcSvg, globeIconSvg, crownIconSvg, wristRollIconSvg }
})()
