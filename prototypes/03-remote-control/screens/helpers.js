// Shared SVG icons, Liquid Glass chrome & track helpers for 03-remote-control v2
(function () {
  window.SCREENS = window.SCREENS || {}

  function pin(n, text, posStyle, rightAligned) {
    const safe = String(text).replace(/"/g, '&quot;')
    const cls = rightAligned ? 'pin-r' : 'pin'
    return `<span class="${cls}" style="${posStyle}" data-note="${safe}">${n}</span>`
  }

  const ICONS = {
    back: '<svg viewBox="0 0 24 24"><path d="m15 18-6-6 6-6"/></svg>',
    gear: '<svg viewBox="0 0 24 24"><circle cx="12" cy="12" r="3"/><path d="M19.4 15a1.65 1.65 0 0 0 .33 1.82l.06.06a2 2 0 1 1-2.83 2.83l-.06-.06a1.65 1.65 0 0 0-1.82-.33 1.65 1.65 0 0 0-1 1.51V21a2 2 0 1 1-4 0v-.09a1.65 1.65 0 0 0-1-1.51 1.65 1.65 0 0 0-1.82.33l-.06.06a2 2 0 1 1-2.83-2.83l.06-.06a1.65 1.65 0 0 0 .33-1.82 1.65 1.65 0 0 0-1.51-1H3a2 2 0 1 1 0-4h.09a1.65 1.65 0 0 0 1.51-1 1.65 1.65 0 0 0-.33-1.82l-.06-.06a2 2 0 1 1 2.83-2.83l.06.06a1.65 1.65 0 0 0 1.82.33h.01a1.65 1.65 0 0 0 1-1.51V3a2 2 0 1 1 4 0v.09a1.65 1.65 0 0 0 1 1.51h.01a1.65 1.65 0 0 0 1.82-.33l.06-.06a2 2 0 1 1 2.83 2.83l-.06.06a1.65 1.65 0 0 0-.33 1.82v.01a1.65 1.65 0 0 0 1.51 1H21a2 2 0 1 1 0 4h-.09a1.65 1.65 0 0 0-1.51 1z"/></svg>',
    pause: '<svg viewBox="0 0 24 24"><rect x="6" y="4" width="4.5" height="16" rx="1.5"/><rect x="13.5" y="4" width="4.5" height="16" rx="1.5"/></svg>',
    play: '<svg viewBox="0 0 24 24"><path d="M8 5.5v13l11-6.5-11-6.5z"/></svg>',
    restart: '<svg viewBox="0 0 24 24"><path d="M3 12a9 9 0 1 0 3-6.7L3 8"/><path d="M3 3v5h5"/></svg>',
    close: '<svg viewBox="0 0 24 24"><path d="M18 6 6 18M6 6l12 12"/></svg>',
    watch: '<svg viewBox="0 0 24 24"><rect x="6" y="5" width="12" height="14" rx="3"/><path d="M9 5V2h6v3M9 19v3h6v-3"/></svg>',
    remote: '<svg viewBox="0 0 24 24"><rect x="2" y="6" width="20" height="12" rx="4"/><path d="M6 12h4M8 10v4"/><circle cx="15.5" cy="11" r="1" fill="currentColor"/><circle cx="17.5" cy="13" r="1" fill="currentColor"/></svg>',
    watchOff: '<svg viewBox="0 0 24 24"><rect x="6" y="5" width="12" height="14" rx="3"/><path d="M2 2l20 20"/></svg>',
    sync: '<svg viewBox="0 0 24 24"><path d="M21 12a9 9 0 0 0-9-9 9.75 9.75 0 0 0-6.74 2.74L3 8"/><path d="M3 3v5h5"/><path d="M3 12a9 9 0 0 0 9 9 9.75 9.75 0 0 0 6.74-2.74L21 16"/><path d="M16 16h5v5"/></svg>',
    moon: '<svg viewBox="0 0 24 24"><path d="M12 3a6 6 0 0 0 9 9 9 9 0 1 1-9-9Z"/></svg>',
    sun: '<svg viewBox="0 0 24 24"><circle cx="12" cy="12" r="4"/><path d="M12 2v2M12 20v2M4.93 4.93l1.41 1.41M17.66 17.66l1.41 1.41M2 12h2M20 12h2M6.34 17.66l-1.41 1.41M19.07 4.93l-1.41 1.41"/></svg>',
    globe: '<svg viewBox="0 0 24 24"><circle cx="12" cy="12" r="9"/><path d="M3 12h18M12 3a14 14 0 0 1 0 18M12 3a14 14 0 0 0 0 18"/></svg>',
    camera: '<svg viewBox="0 0 24 24"><path d="M15 3h6v6M9 21H3v-6M21 3l-7 7M3 21l7-7"/></svg>',
    crown: '<svg viewBox="0 0 24 24"><rect x="9" y="5" width="6" height="14" rx="2"/><path d="M18 9v6"/></svg>',
    wrist: '<svg viewBox="0 0 24 24" style="width:17px;height:17px"><rect x="6" y="5" width="12" height="14" rx="3" transform="rotate(-12 12 12)"/><path d="M2 10a10 10 0 0 1 2.5-5M22 14a10 10 0 0 1-2.5 5"/></svg>',
  }

  function watchNav(leftHtml, clock) {
    return `
      <div class="w-nav">
        <div style="display:flex;align-items:center;gap:5px">${leftHtml}</div>
        <div class="w-clock w-mono">${clock || '9:41'}</div>
      </div>`
  }

  function phoneChromeFrame(innerHtml, overDark) {
    const wrapped = `
      <div class="p" style="${overDark ? 'background:#050507;color:#fff;' : ''}">
        <div class="p-statusbar ${overDark ? 'over-dark' : ''}">
          <span class="p-mono">9:41</span>
          <div class="p-island"></div>
          <span class="p-mono" style="font-size:10px">5G · 100%</span>
        </div>
        <div style="flex:1;min-height:0;display:flex;flex-direction:column;position:relative">
          ${innerHtml}
        </div>
        <div class="p-home-ind ${overDark ? '' : 'adaptive'}"></div>
      </div>`
    return window.BOARD.frame('phone', wrapped, { chrome: false })
  }

  function phoneFullStageFrame(stageHtml) {
    const wrapped = `
      <div class="p-full-stage">
        ${stageHtml}
        <div class="p-home-ind"></div>
      </div>`
    return window.BOARD.frame('phone', wrapped, { chrome: false })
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
    const isNitro = mode === 'nitro'
    const isBrake = mode === 'brake'
    const isReady = mode === 'ready'
    const skidColor = isNitro ? '#38bdf8' : isBrake ? '#ff453a' : '#fbbf24'
    const carAngle = isNitro ? -8 : isBrake ? -38 : -26

    const speedLines = isNitro
      ? `<g stroke="#38bdf8" stroke-opacity="0.45" stroke-width="2.5">
           <line x1="24" y1="70" x2="24" y2="230" />
           <line x1="50" y1="220" x2="50" y2="410" />
           <line x1="366" y1="110" x2="366" y2="290" />
           <line x1="340" y1="290" x2="340" y2="480" />
         </g>`
      : ''

    const flame = isNitro
      ? `<polygon points="-7,16 0,40 7,16" fill="#38bdf8" opacity="0.92" />
         <polygon points="-3.5,16 0,30 3.5,16" fill="#e0f2fe" />`
      : ''

    const sparks = isBrake
      ? `<g fill="#ff6961">
           <circle cx="232" cy="542" r="3.5" />
           <circle cx="244" cy="558" r="2.8" />
           <circle cx="222" cy="564" r="2.4" />
         </g>`
      : ''

    return `
      <svg viewBox="0 0 393 852" preserveAspectRatio="xMidYMid slice" style="position:absolute;inset:0;width:100%;height:100%;pointer-events:none">
        ${speedLines}
        <path d="M 196 890 C 196 720, 292 640, 266 500 C 240 360, 96 340, 124 190 C 146 72, 244 40, 276 -50"
              fill="none" stroke="rgba(255,255,255,0.84)" stroke-width="132" stroke-linecap="round" />
        <path d="M 196 890 C 196 720, 292 640, 266 500 C 240 360, 96 340, 124 190 C 146 72, 244 40, 276 -50"
              fill="none" stroke="#08080c" stroke-width="120" stroke-linecap="round" />
        <path d="M 182 365 C 132 318, 122 246, 160 176"
              fill="none" stroke="#fbbf24" stroke-width="4" stroke-dasharray="8 7" />
        <circle cx="144" cy="268" r="7" fill="#fbbf24" />
        ${!isReady ? `
          <path d="M 206 720 C 216 645, 240 595, 232 536" fill="none" stroke="${skidColor}" stroke-width="4.5" stroke-opacity="0.76" stroke-linecap="round" />
          <path d="M 190 722 C 200 647, 224 599, 216 540" fill="none" stroke="${skidColor}" stroke-width="4.5" stroke-opacity="0.76" stroke-linecap="round" />
        ` : ''}
        ${sparks}
        <g transform="translate(226, 526) rotate(${carAngle})">
          ${flame}
          <rect x="-13" y="-22" width="26" height="44" rx="7" fill="#ffffff" />
          <rect x="-8" y="-12" width="16" height="12" rx="3" fill="#18181b" />
          <rect x="-11" y="16" width="7" height="4" rx="1.5" fill="#ff453a" />
          <rect x="4" y="16" width="7" height="4" rx="1.5" fill="#ff453a" />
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

  window.RC_HELPERS = {
    pin, ICONS, watchNav, phoneChromeFrame, phoneFullStageFrame,
    steerGauge, nitroGauge, trackStageSvg, miniTrackSvg,
  }
})()
