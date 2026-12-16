// Shared icons, device frames, landscape track & touch-zone helpers for 04-phone-control
(function () {
  window.SCREENS = window.SCREENS || {}

  function pin(n, text, posStyle, rightAligned) {
    const safe = String(text).replace(/"/g, '&quot;')
    const cls = rightAligned ? 'pin-r' : 'pin'
    return `<span class="${cls}" style="${posStyle}" data-note="${safe}">${n}</span>`
  }

  const ICONS = {
    back: '<svg viewBox="0 0 24 24"><path d="m15 18-6-6 6-6"/></svg>',
    gear: '<svg viewBox="0 0 24 24"><circle cx="12" cy="12" r="3"/><path d="M12 2v3M12 19v3M4.2 4.2l2.1 2.1M17.7 17.7l2.1 2.1M2 12h3M19 12h3M4.2 19.8l2.1-2.1M17.7 6.3l2.1-2.1"/></svg>',
    pause: '<svg viewBox="0 0 24 24"><rect x="6" y="4" width="4.5" height="16" rx="1.5"/><rect x="13.5" y="4" width="4.5" height="16" rx="1.5"/></svg>',
    play: '<svg viewBox="0 0 24 24"><path d="M8 5.5v13l11-6.5-11-6.5z"/></svg>',
    restart: '<svg viewBox="0 0 24 24"><path d="M3 12a9 9 0 1 0 3-6.7L3 8"/><path d="M3 3v5h5"/></svg>',
    close: '<svg viewBox="0 0 24 24"><path d="M18 6 6 18M6 6l12 12"/></svg>',
    watch: '<svg viewBox="0 0 24 24"><rect x="6" y="5" width="12" height="14" rx="3"/><path d="M9 5V2h6v3M9 19v3h6v-3"/></svg>',
    remote: '<svg viewBox="0 0 24 24"><rect x="2" y="6" width="20" height="12" rx="4"/><path d="M6 12h4M8 10v4"/><circle cx="15.5" cy="11" r="1"/><circle cx="17.5" cy="13" r="1"/></svg>',
    phone: '<svg viewBox="0 0 24 24"><rect x="3" y="7" width="18" height="10" rx="2.5"/><path d="M6 10v4"/></svg>',
    touch: '<svg viewBox="0 0 24 24"><path d="M9 11V5a2 2 0 0 1 4 0v6"/><path d="M13 10a2 2 0 0 1 4 0v4a7 7 0 0 1-7 7h-.5a6 6 0 0 1-4.6-2.2L3 16a2 2 0 0 1 3-2.6L9 16"/></svg>',
    tilt: '<svg viewBox="0 0 24 24"><rect x="4" y="8" width="16" height="8" rx="2" transform="rotate(-14 12 12)"/><path d="M2 19a10 10 0 0 0 20 0" stroke-dasharray="2 2.5"/></svg>',
    users: '<svg viewBox="0 0 24 24"><circle cx="9" cy="8" r="3.5"/><path d="M2.5 20a6.5 6.5 0 0 1 13 0"/><circle cx="17" cy="9" r="2.6"/><path d="M16 14.2a5 5 0 0 1 6 4.8"/></svg>',
    link: '<svg viewBox="0 0 24 24"><path d="M10 13a5 5 0 0 0 7.5.5l3-3a5 5 0 0 0-7-7l-1.7 1.7"/><path d="M14 11a5 5 0 0 0-7.5-.5l-3 3a5 5 0 0 0 7 7l1.7-1.7"/></svg>',
    copy: '<svg viewBox="0 0 24 24"><rect x="9" y="9" width="12" height="12" rx="2"/><path d="M5 15H4a1 1 0 0 1-1-1V4a1 1 0 0 1 1-1h10a1 1 0 0 1 1 1v1"/></svg>',
    share: '<svg viewBox="0 0 24 24"><path d="M12 3v13M7 8l5-5 5 5"/><path d="M5 12v7a2 2 0 0 0 2 2h10a2 2 0 0 0 2-2v-7"/></svg>',
    wifi: '<svg viewBox="0 0 24 24"><path d="M2 8.8a15 15 0 0 1 20 0M5 12.6a10 10 0 0 1 14 0M8.5 16.3a5 5 0 0 1 7 0"/><circle cx="12" cy="20" r="1"/></svg>',
    trophy: '<svg viewBox="0 0 24 24"><path d="M8 21h8M12 17v4M7 4h10v5a5 5 0 0 1-10 0V4z"/><path d="M17 5h3v2a3 3 0 0 1-3 3M7 5H4v2a3 3 0 0 0 3 3"/></svg>',
  }

  // Portrait iPhone (app shell pages: home / settings / PK lobby; pass glass=true for Liquid Glass backdrop)
  function phoneFrame(innerHtml, glass) {
    const wrapped = `
      <div class="p${glass ? ' lg-page' : ''}">
        ${glass ? '<div class="lg-ambient" aria-hidden="true"></div>' : ''}
        <div class="p-statusbar">
          <span class="p-mono">9:41</span>
          <div class="p-island"></div>
          <span class="p-mono" style="font-size:10px">5G · 100%</span>
        </div>
        <div style="flex:1;min-height:0;display:flex;flex-direction:column;position:relative;z-index:2">${innerHtml}</div>
        <div class="p-home-ind adaptive"></div>
      </div>`
    return window.BOARD.frame('phone', wrapped, { chrome: false })
  }

  // Landscape iPhone (all race pages: solo touch / tilt / Watch remote / PK)
  function landFrame(innerHtml) {
    const wrapped = `
      <div class="l-stage">
        <div class="l-island"></div>
        ${innerHtml}
        <div class="l-home-ind"></div>
      </div>`
    return window.BOARD.frame('tablet-landscape', wrapped, { chrome: false, cls: 'phone-land' })
  }

  function carSvg(x, y, angle, body, cabin) {
    return `
      <g transform="translate(${x}, ${y}) rotate(${angle})">
        <rect x="-22" y="-13" width="44" height="26" rx="7" fill="${body}" />
        <rect x="-2" y="-8" width="12" height="16" rx="3" fill="${cabin}" />
        <rect x="-21" y="-11" width="4" height="7" rx="1.5" fill="#ff453a" />
        <rect x="-21" y="4" width="4" height="7" rx="1.5" fill="#ff453a" />
      </g>`
  }

  // Landscape full-bleed track. opts: { skid, carAngle, opponent: {x,y,angle}, sparks:[[x,y]], ghostCar }
  function landTrackSvg(opts = {}) {
    const skid = opts.skid || '#fbbf24'
    const angle = opts.carAngle == null ? 18 : opts.carAngle
    const road = 'M -60 300 C 120 300, 200 330, 330 280 C 470 225, 520 110, 660 100 C 760 92, 820 150, 920 170'
    const opp = opts.opponent
      ? carSvg(opts.opponent.x, opts.opponent.y, opts.opponent.angle, '#38bdf8', '#082f49')
      : ''
    const sparks = (opts.sparks || [])
      .map(([sx, sy]) => `<circle cx="${sx}" cy="${sy}" r="3.2" fill="#fde68a" /><circle cx="${sx + 9}" cy="${sy - 6}" r="2.2" fill="#fbbf24" />`)
      .join('')
    return `
      <svg viewBox="0 0 852 393" preserveAspectRatio="xMidYMid slice" style="position:absolute;inset:0;width:100%;height:100%;pointer-events:none">
        <path d="${road}" fill="none" stroke="rgba(255,255,255,0.84)" stroke-width="128" stroke-linecap="round" />
        <path d="${road}" fill="none" stroke="#08080c" stroke-width="116" stroke-linecap="round" />
        <path d="M 470 205 C 520 150, 570 128, 640 124" fill="none" stroke="#fbbf24" stroke-width="4" stroke-dasharray="8 7" />
        <circle cx="560" cy="142" r="7" fill="#fbbf24" />
        ${opts.noSkid ? '' : `
          <path d="M 170 312 C 230 318, 280 306, 330 288" fill="none" stroke="${skid}" stroke-width="4.5" stroke-opacity="0.76" stroke-linecap="round" />
          <path d="M 170 296 C 230 302, 280 290, 326 272" fill="none" stroke="${skid}" stroke-width="4.5" stroke-opacity="0.76" stroke-linecap="round" />`}
        ${opp}
        ${carSvg(348, 276, -angle, '#ffffff', '#18181b')}
        ${sparks}
      </svg>`
  }

  // Top HUD: pause · timer/score/combo pill · input-source pill
  function landHud(sourceHtml, centerHtml) {
    return `
      <div class="l-hud">
        <span class="lg-circle dark" aria-label="暂停">${ICONS.pause}</span>
        ${centerHtml || `<span class="lg-pill dark l-score"><span class="p-mono">0:18.4</span><i class="l-sep"></i><span class="p-mono">12,480</span><i class="l-sep"></i><span class="p-mono" style="color:#fbbf24">×3</span></span>`}
        ${sourceHtml}
      </div>`
  }

  function sourcePill(kind) {
    const map = {
      touch: [ICONS.touch, '触屏'],
      tilt: [ICONS.tilt, '重力'],
      watch: [ICONS.watch, 'Watch'],
    }
    const [icon, label] = map[kind]
    return `<span class="lg-pill dark l-source">${icon}${label}</span>`
  }

  // Bottom steering gauge (same semantics as Watch steering bar: thumb + 20°–55° gold sweet zone)
  function steerGauge(thumbPct) {
    return `
      <div class="l-steer">
        <div class="l-steer-sweet" style="left:62%;width:20%"></div>
        <div class="l-steer-sweet" style="left:18%;width:20%"></div>
        <div class="l-steer-mid"></div>
        <div class="l-steer-thumb" style="left:${thumbPct}%"></div>
      </div>`
  }

  // Left / right touch hot zones. state: idle | left | right | flick | both | hint
  function touchZones(state) {
    const l = state === 'left' || state === 'both'
    const r = state === 'right' || state === 'both' || state === 'flick'
    const red = state === 'both'
    const cls = (on) => `l-zone${on ? ' on' : ''}${on && red ? ' red' : ''}${state === 'hint' ? ' hint' : ''}`
    return `
      <div class="${cls(l)} left"><span class="l-chev">‹</span></div>
      <div class="${cls(r)} right"><span class="l-chev">›</span>${state === 'flick' ? '<span class="l-ripple"></span>' : ''}</div>`
  }

  window.PC = { pin, ICONS, phoneFrame, landFrame, landTrackSvg, landHud, sourcePill, steerGauge, touchZones, carSvg }
})()
