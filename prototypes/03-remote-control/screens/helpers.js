// Shared SVG & widget helpers for Hairpin 03-remote-control layout board
(function () {
  window.SCREENS = window.SCREENS || {}

  function pin(n, text, posStyle, rightAligned) {
    const safe = String(text).replace(/"/g, '&quot;')
    const cls = rightAligned ? 'pin-r' : 'pin'
    return `<span class="${cls}" style="${posStyle}" data-note="${safe}">${n}</span>`
  }

  function watchNav(leftHtml, clock) {
    return `
      <div class="w-nav">
        <div>${leftHtml}</div>
        <div class="w-clock w-mono">${clock || '9:41'}</div>
      </div>`
  }

  function steerGauge(thumbPct, sweetStartPct, sweetWidthPct) {
    return `
      <div class="w-steer-bar">
        <div class="w-steer-sweet" style="left:${sweetStartPct}%;width:${sweetWidthPct}%"></div>
        <div class="w-steer-thumb" style="left:${thumbPct}%"></div>
      </div>`
  }

  function nitroGauge(pct, active) {
    return `
      <div class="w-nitro-bar">
        <div class="w-nitro-fill ${active ? 'active' : ''}" style="width:${pct}%"></div>
      </div>`
  }

  function trackStageSvg(mode) {
    // mode: 'drift' | 'brake' | 'nitro' | 'ready'
    const isNitro = mode === 'nitro'
    const isBrake = mode === 'brake'
    const isReady = mode === 'ready'
    const skidColor = isNitro ? '#38bdf8' : isBrake ? '#ff453a' : '#fbbf24'
    const carAngle = isNitro ? -8 : isBrake ? -38 : -26

    const speedLines = isNitro
      ? `<g stroke="#38bdf8" stroke-opacity="0.45" stroke-width="2">
           <line x1="28" y1="60" x2="28" y2="180" />
           <line x1="54" y1="140" x2="54" y2="290" />
           <line x1="336" y1="90" x2="336" y2="230" />
           <line x1="312" y1="190" x2="312" y2="330" />
         </g>`
      : ''

    const flame = isNitro
      ? `<polygon points="-6,14 0,34 6,14" fill="#38bdf8" opacity="0.92" />
         <polygon points="-3,14 0,26 3,14" fill="#e0f2fe" />`
      : ''

    const sparks = isBrake
      ? `<g fill="#ff6961">
           <circle cx="212" cy="366" r="3" />
           <circle cx="222" cy="378" r="2.4" />
           <circle cx="204" cy="382" r="2" />
         </g>`
      : ''

    return `
      <svg viewBox="0 0 360 520" style="position:absolute;inset:0;width:100%;height:100%;pointer-events:none">
        ${speedLines}
        <!-- Road walls & asphalt -->
        <path d="M 180 540 C 180 430, 260 390, 240 300 C 220 210, 95 200, 115 110 C 130 45, 220 20, 250 -30"
              fill="none" stroke="rgba(255,255,255,0.82)" stroke-width="116" stroke-linecap="round" />
        <path d="M 180 540 C 180 430, 260 390, 240 300 C 220 210, 95 200, 115 110 C 130 45, 220 20, 250 -30"
              fill="none" stroke="#09090d" stroke-width="106" stroke-linecap="round" />
        <!-- Apex golden dashed inner arc -->
        <path d="M 164 215 C 122 182, 114 134, 146 92"
              fill="none" stroke="#fbbf24" stroke-width="3.5" stroke-dasharray="7 6" />
        <circle cx="132" cy="152" r="6" fill="#fbbf24" />
        <!-- Skid marks -->
        ${!isReady ? `
          <path d="M 188 470 C 194 420, 218 392, 212 356" fill="none" stroke="${skidColor}" stroke-width="4" stroke-opacity="0.72" stroke-linecap="round" />
          <path d="M 174 472 C 180 422, 204 396, 198 360" fill="none" stroke="${skidColor}" stroke-width="4" stroke-opacity="0.72" stroke-linecap="round" />
        ` : ''}
        ${sparks}
        <!-- Car body -->
        <g transform="translate(206, 352) rotate(${carAngle})">
          ${flame}
          <rect x="-11" y="-18" width="22" height="36" rx="6" fill="#ffffff" />
          <rect x="-7" y="-10" width="14" height="10" rx="2.5" fill="#18181b" />
          <rect x="-9" y="13" width="6" height="3.5" rx="1.5" fill="#ff453a" />
          <rect x="3" y="13" width="6" height="3.5" rx="1.5" fill="#ff453a" />
        </g>
      </svg>`
  }

  function miniTrackSvg() {
    return `
      <svg viewBox="0 0 120 72" style="width:100%;height:100%">
        <path d="M 18 58 C 28 24, 58 52, 68 28 C 76 10, 96 20, 102 48"
              fill="none" stroke="rgba(255,255,255,0.22)" stroke-width="9" stroke-linecap="round" />
        <path d="M 18 58 C 28 24, 58 52, 68 28 C 76 10, 96 20, 102 48"
              fill="none" stroke="#fbbf24" stroke-width="2.5" stroke-linecap="round" />
        <circle cx="18" cy="58" r="3.5" fill="#30d158" />
        <circle cx="102" cy="48" r="3.5" fill="#ff453a" />
      </svg>`
  }

  window.RC_HELPERS = { pin, watchNav, steerGauge, nitroGauge, trackStageSvg, miniTrackSvg }
})()
