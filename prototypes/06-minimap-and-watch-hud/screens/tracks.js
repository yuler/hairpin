// SVG road renderers for iPhone landscape (solo + PK) & Apple Watch run stage
(function () {
  function carSvg(x, y, angle, color, isGhost) {
    const bodyFill = color || '#ffffff'
    const opacity = isGhost ? '0.45' : '1'
    const dash = isGhost ? 'stroke="#38bdf8" stroke-width="1.6" stroke-dasharray="4 3"' : ''
    return `
      <g transform="translate(${x}, ${y}) rotate(${angle})" opacity="${opacity}">
        <rect x="-20" y="-12" width="40" height="24" rx="6.5" fill="${bodyFill}" ${dash} />
        <rect x="-2" y="-7.5" width="11" height="15" rx="2.8" fill="#18181b" />
        <rect x="-19" y="-10" width="3.8" height="6.5" rx="1.2" fill="#ff453a" />
        <rect x="-19" y="3.5" width="3.8" height="6.5" rx="1.2" fill="#ff453a" />
      </g>`
  }

  function landTrackSvg(opts = {}) {
    const road = 'M -40 310 C 140 305, 240 325, 360 260 C 480 195, 515 95, 650 88 C 750 84, 810 148, 910 170'
    const wetZone = 'M 360 260 C 480 195, 515 95, 650 88'
    const carAngle = opts.carAngle == null ? -24 : opts.carAngle
    const showWet = Boolean(opts.wet)
    const showChevrons = opts.chevrons !== false

    const wetLayer = showWet
      ? `<path d="${wetZone}" fill="none" stroke="rgba(19, 102, 168, 0.45)" stroke-width="112" stroke-linecap="round" />
         <ellipse cx="478" cy="182" rx="24" ry="12" transform="rotate(-32 478 182)" fill="rgba(56,189,248,0.34)" stroke="rgba(186,230,253,0.45)" stroke-width="1.2" />
         <ellipse cx="556" cy="124" rx="22" ry="11" transform="rotate(-18 556 124)" fill="rgba(56,189,248,0.30)" stroke="rgba(186,230,253,0.42)" stroke-width="1.2" />`
      : ''

    const ghostLayer = opts.ghost
      ? carSvg(462, 198, -34, 'rgba(56,189,248,0.35)', true)
      : ''

    const opponentLayer = opts.opponent
      ? carSvg(486, 178, -36, '#38bdf8', false)
      : ''

    const chevrons = showChevrons
      ? `<g stroke="#38bdf8" stroke-width="3.2" stroke-linecap="round" stroke-linejoin="round" fill="none" opacity="0.88">
           <path d="M 556 64 L 568 74 L 556 84" />
           <path d="M 570 64 L 582 74 L 570 84" />
         </g>`
      : ''

    return `
      <svg class="l-track-svg" viewBox="0 0 852 393" preserveAspectRatio="xMidYMid slice">
        <rect width="852" height="393" fill="#050507" />
        <path d="${road}" fill="none" stroke="rgba(255,255,255,0.82)" stroke-width="124" stroke-linecap="round" />
        <path d="${road}" fill="none" stroke="#0b0b10" stroke-width="116" stroke-linecap="round" />
        ${wetLayer}
        <path d="${road}" fill="none" stroke="rgba(255,255,255,0.20)" stroke-width="2.5" stroke-dasharray="16 14" />
        <path d="M 190 296 C 275 304, 330 282, 372 254" fill="none" stroke="#fbbf24" stroke-width="3.4" stroke-linecap="round" opacity="0.78" />
        <path d="M 194 312 C 280 318, 336 296, 380 268" fill="none" stroke="#fbbf24" stroke-width="3.0" stroke-linecap="round" opacity="0.62" />
        ${chevrons}
        ${ghostLayer}
        ${opponentLayer}
        ${carSvg(376, 252, carAngle, '#ffffff', false)}
      </svg>`
  }

  function watchTrackSvg(opts = {}) {
    const chevronY = opts.chevronY == null ? 58 : opts.chevronY
    const carY = opts.carY == null ? 132 : opts.carY
    return `
      <svg viewBox="0 0 198 242" style="position:absolute;inset:0;width:100%;height:100%;display:block">
        <rect width="198" height="242" fill="#050507" />
        <path d="M -20 220 C 30 165, 165 155, 195 105 C 212 76, 120 52, 42 74 C -10 88, 12 36, 98 18"
          fill="none" stroke="rgba(232,190,104,0.84)" stroke-width="86" stroke-linecap="round" />
        <path d="M -20 220 C 30 165, 165 155, 195 105 C 212 76, 120 52, 42 74 C -10 88, 12 36, 98 18"
          fill="none" stroke="#110f0c" stroke-width="80" stroke-linecap="round" />
        <path d="M -20 220 C 30 165, 165 155, 195 105 C 212 76, 120 52, 42 74 C -10 88, 12 36, 98 18"
          fill="none" stroke="rgba(232,190,104,0.22)" stroke-width="1.6" stroke-dasharray="8 8" />
        <path d="M 38 178 C 52 156, 62 146, 70 136" fill="none" stroke="#fbbf24" stroke-width="2.2" stroke-linecap="round" opacity="0.72" />
        <path d="M 48 184 C 62 162, 72 152, 80 142" fill="none" stroke="#fbbf24" stroke-width="2.0" stroke-linecap="round" opacity="0.56" />
        <g stroke="#38bdf8" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round" fill="none" opacity="0.88">
          <path d="M 118 ${chevronY - 5} L 125 ${chevronY} L 118 ${chevronY + 5}" />
          <path d="M 126 ${chevronY - 5} L 133 ${chevronY} L 126 ${chevronY + 5}" />
        </g>
        <g transform="translate(68, ${carY}) rotate(-38)">
          <rect x="-12" y="-7.5" width="24" height="15" rx="4.2" fill="#e5e7eb" />
          <rect x="-1" y="-4.6" width="6.5" height="9.2" rx="1.8" fill="#18181b" />
          <rect x="-11.5" y="-6" width="2.4" height="4" rx="0.8" fill="#ff453a" />
          <rect x="-11.5" y="2" width="2.4" height="4" rx="0.8" fill="#ff453a" />
        </g>
      </svg>`
  }

  window.MM_TRACKS = { landTrackSvg, watchTrackSvg }
})()
