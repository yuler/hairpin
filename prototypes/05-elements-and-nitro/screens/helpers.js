// Shared frames, HUD, icons, and Nitro dock helpers for 05-elements-and-nitro (SVG tracks in tracks.js)
(function () {
  window.SCREENS = window.SCREENS || {}

  function pin(n, text, posStyle, rightAligned) {
    const safe = String(text).replace(/"/g, '&quot;')
    const cls = rightAligned ? 'pin-r' : 'pin'
    return `<span class="${cls}" style="${posStyle}" data-note="${safe}">${n}</span>`
  }

  const ICONS = {
    back: '<svg viewBox="0 0 24 24"><path d="m15 18-6-6 6-6"/></svg>',
    pause: '<svg viewBox="0 0 24 24"><rect x="6" y="4" width="4.5" height="16" rx="1.5"/><rect x="13.5" y="4" width="4.5" height="16" rx="1.5"/></svg>',
    touch: '<svg viewBox="0 0 24 24"><path d="M9 11V5a2 2 0 0 1 4 0v6"/><path d="M13 10a2 2 0 0 1 4 0v4a7 7 0 0 1-7 7h-.5a6 6 0 0 1-4.6-2.2L3 16a2 2 0 0 1 3-2.6L9 16"/></svg>',
    tilt: '<svg viewBox="0 0 24 24"><rect x="4" y="8" width="16" height="8" rx="2" transform="rotate(-14 12 12)"/><path d="M2 19a10 10 0 0 0 20 0" stroke-dasharray="2 2.5"/></svg>',
    water: '<svg viewBox="0 0 16 16" style="width:11px;height:11px;fill:currentColor;stroke:none"><path d="M8 1.5C8 1.5 3.2 6.8 3.2 10.2a4.8 4.8 0 0 0 9.6 0C12.8 6.8 8 1.5 8 1.5zm-1.6 8.9a.7.7 0 0 1-.9-.3 3.1 3.1 0 0 1-.3-1.4.7.7 0 1 1 1.4 0c0 .4.1.7.2 1a.7.7 0 0 1-.4.7z"/></svg>',
    gravel: '<svg viewBox="0 0 16 16" style="width:11px;height:11px;fill:currentColor;stroke:none"><polygon points="2.2,11.8 4.5,7.4 8.2,8.1 9.0,12.5 5.0,13.6"/><polygon points="8.6,6.8 11.4,4.2 14.3,6.1 13.6,9.4 9.7,9.2"/><polygon points="9.8,10.6 12.6,10.2 14.1,12.8 11.2,13.8"/><polygon points="2.6,6.1 5.0,3.6 7.6,5.0 6.2,7.0"/></svg>',
    ice: '<svg viewBox="0 0 16 16" style="width:11px;height:11px;fill:none;stroke:currentColor;stroke-width:1.5;stroke-linecap:round"><path d="M8 1.5v13M2.4 4.8l11.2 6.4M13.6 4.8L2.4 11.2M6.4 2.8L8 4.2l1.6-1.4M6.4 13.2L8 11.8l1.6 1.4"/></svg>',
  }

  function phoneFrame(innerHtml) {
    const wrapped = `
      <div class="p">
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

  function landFrame(innerHtml) {
    const wrapped = `
      <div class="l-stage">
        <div class="l-island"></div>
        ${innerHtml}
        <div class="l-home-ind"></div>
      </div>`
    return window.BOARD.frame('tablet-landscape', wrapped, { chrome: false, cls: 'phone-land' })
  }

  function watchFrame(innerHtml) {
    return window.BOARD.frame('watch', `<div class="w-stage"><div class="w-clock">10:09</div>${innerHtml}</div>`, { chrome: false })
  }

  function landHud(sourceKind, centerExtra, isBoost) {
    const src = sourceKind === 'tilt'
      ? `<span class="lg-pill dark l-source">${ICONS.tilt}重力</span>`
      : `<span class="lg-pill dark l-source">${ICONS.touch}触屏</span>`
    const rightText = isBoost
      ? `<span class="p-mono" style="color:#38bdf8;font-weight:900">⚡ BOOST</span>`
      : `<span class="p-mono" style="color:#fbbf24">64%</span>`
    return `
      <div class="l-hud">
        <span class="lg-circle dark" aria-label="暂停">${ICONS.pause}</span>
        <div class="l-hud-center">
          <span class="lg-pill dark l-score" style="${isBoost ? 'border-color:rgba(56,189,248,0.8)' : ''}">
            <span class="p-mono" style="${isBoost ? 'color:#38bdf8' : ''}">14.82s</span>
            <i class="l-sep"></i>
            ${rightText}
          </span>
          ${centerExtra || ''}
        </div>
        ${src}
      </div>`
  }

  function nitroFab(state, progress) {
    const r = 25
    const c = 2 * Math.PI * r
    const dashOffset = c * (1 - Math.max(0, Math.min(1, progress)))
    const stroke = state === 'charging' ? '#fbbf24' : '#38bdf8'
    const label = state === 'active' ? 'BOOST' : (state === 'ready' ? 'NITRO' : `${Math.round(progress * 100)}%`)
    return `
      <div class="nitro-fab ${state}">
        <svg class="nf-ring" viewBox="0 0 58 58">
          <circle cx="29" cy="29" r="${r}" fill="none" stroke="rgba(255,255,255,0.12)" stroke-width="3.2" />
          <circle cx="29" cy="29" r="${r}" fill="none" stroke="${stroke}" stroke-width="3.2" stroke-linecap="round"
            stroke-dasharray="${c.toFixed(1)}" stroke-dashoffset="${dashOffset.toFixed(1)}" />
        </svg>
        <span class="nf-bolt">⚡</span>
        <span class="nf-txt">${label}</span>
      </div>`
  }

  function brakeFab(pressed) {
    return `
      <div class="brake-fab${pressed ? ' pressed' : ''}">
        <svg class="bf-icon" viewBox="0 0 40 40" width="34" height="34" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round">
          <path d="M20 3 V11" stroke-width="3" />
          <path d="M8 12 H32 L35 33 Q35.3 36 32.3 36 H7.7 Q4.7 36 5 33 Z" fill="currentColor" fill-opacity="0.3" />
          <path d="M10 19 H30 M9.4 25 H30.6 M8.8 31 H31.2" stroke-width="3" />
        </svg>
        <span class="bf-txt">BRAKE</span>
      </div>`
  }

  function bottomTouchDock(thumbPct, slipText, nitroState, nitroProg, brakePressed) {
    return `
      <div class="l-bottom-dock">
        ${brakeFab(brakePressed)}
        <div class="l-telem-card${nitroState === 'active' ? ' boost' : ''}">
          <div class="l-telem-row">
            <span style="color:${nitroState === 'charging' ? '#fbbf24' : '#38bdf8'}">⚡ ${Math.round(nitroProg * 100)}%</span>
            <span style="color:${brakePressed ? '#f87171' : '#fbbf24'}">${slipText}</span>
          </div>
          <div class="l-steer-inline">
            <div class="l-steer-sweet" style="left:16%;width:20%"></div>
            <div class="l-steer-sweet" style="left:64%;width:20%"></div>
            <div class="l-steer-mid"></div>
            <div class="l-steer-thumb" style="left:${thumbPct}%"></div>
          </div>
        </div>
        ${nitroFab(nitroState, nitroProg)}
      </div>`
  }

  function bottomTiltDock(deg, slipText, nitroState, nitroProg, brakePressed) {
    const a = (deg / 25) * 65
    return `
      <div class="l-bottom-dock">
        ${brakeFab(brakePressed)}
        <div class="l-tilt-card${nitroState === 'active' ? ' boost' : ''}">
          <svg width="112" height="44" viewBox="0 0 170 64">
            <path d="M 15 60 A 70 70 0 0 1 155 60" fill="none" stroke="rgba(255,255,255,0.18)" stroke-width="6" stroke-linecap="round" />
            <path d="M 108 12 A 70 70 0 0 1 145 38" fill="none" stroke="rgba(251,191,36,0.55)" stroke-width="6" stroke-linecap="round" />
            <path d="M 62 12 A 70 70 0 0 0 25 38" fill="none" stroke="rgba(251,191,36,0.55)" stroke-width="6" stroke-linecap="round" />
            <g transform="translate(85,62) rotate(${a})">
              <line x1="0" y1="0" x2="0" y2="-54" stroke="#fff" stroke-width="2.5" stroke-linecap="round" />
              <circle cx="0" cy="-54" r="5" fill="#fbbf24" />
            </g>
            <text x="85" y="58" text-anchor="middle" fill="#fbbf24" font-size="13" font-weight="800" font-family="ui-monospace">${deg > 0 ? '+' : ''}${deg}°</text>
          </svg>
          <span style="font-size:10.5px;font-weight:900;font-family:ui-monospace;color:${brakePressed ? '#f87171' : '#fbbf24'}">${slipText}</span>
        </div>
        ${nitroFab(nitroState, nitroProg)}
      </div>`
  }

  function touchZones(state) {
    const l = state === 'left' || state === 'both'
    const r = state === 'right' || state === 'both'
    const cls = (on) => `l-zone${on ? ' on' : ''}`
    return `
      <div class="${cls(l)} left"><span class="l-chev">‹</span></div>
      <div class="${cls(r)} right"><span class="l-chev">›</span></div>`
  }

  window.EN = {
    pin, ICONS, phoneFrame, landFrame, watchFrame,
    landTrackSvg: window.EN_TRACKS.landTrackSvg,
    watchTrackSvg: window.EN_TRACKS.watchTrackSvg,
    landHud, nitroFab, brakeFab, bottomTouchDock, bottomTiltDock, touchZones,
  }
})()
