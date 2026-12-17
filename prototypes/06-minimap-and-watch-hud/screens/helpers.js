// Shared frames, HUD components, and annotation pins for 06-minimap-and-watch-hud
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
    wifi: '<svg viewBox="0 0 24 24"><path d="M5 12.5a10 10 0 0 1 14 0"/><path d="M8.5 16a5 5 0 0 1 7 0"/><circle cx="12" cy="19.5" r="1" fill="currentColor"/></svg>',
    cam: '<svg viewBox="0 0 24 24"><path d="M15 3h6v6M9 21H3v-6M21 3l-7 7M3 21l7-7"/></svg>',
    water: '<svg viewBox="0 0 16 16" style="width:11px;height:11px;fill:currentColor;stroke:none"><path d="M8 1.5C8 1.5 3.2 6.8 3.2 10.2a4.8 4.8 0 0 0 9.6 0C12.8 6.8 8 1.5 8 1.5z"/></svg>',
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

  function watchFrame(innerHtml, showClock) {
    const clock = showClock ? '<div class="w-clock">01:10</div>' : ''
    return window.BOARD.frame('watch', `<div class="w-stage">${clock}${innerHtml}</div>`, { chrome: false })
  }

  function landHudSolo(opts = {}) {
    const isCountdown = Boolean(opts.countdown)
    const surfPill = opts.wet ? `<span class="surf-pill wet">${ICONS.water}WATER</span>` : ''
    const leftHtml = isCountdown
      ? `<span class="lg-circle dark" aria-label="返回">${ICONS.back}</span>`
      : `<div class="l-hud-left">
           <span class="lg-circle dark" aria-label="暂停">${ICONS.pause}</span>
           <span class="lg-pill dark" style="height:28px;font-size:10.5px;padding:0 10px;gap:5px;white-space:nowrap">${ICONS.cam}近景</span>
         </div>`
    const centerHtml = isCountdown
      ? ''
      : `<div class="l-hud-center">
           <span class="lg-pill dark l-score">
             <span class="p-mono">14.82s</span>
             <i class="l-sep"></i>
             <span class="p-mono" style="color:#fbbf24">38%</span>
           </span>
           ${surfPill}
         </div>`
    return `
      <div class="l-hud">
        ${leftHtml}
        ${centerHtml}
        <span class="lg-pill dark l-source">${ICONS.touch}触屏</span>
      </div>`
  }

  function landHudPK() {
    return `
      <div class="l-hud">
        <div class="l-hud-left">
          <span class="lg-circle dark" aria-label="退出">${ICONS.back}</span>
          <span class="lg-pill dark" style="height:28px;font-size:10.5px;padding:0 10px;gap:5px;white-space:nowrap">${ICONS.cam}近景</span>
        </div>
        <div class="l-hud-center">
          <span class="lg-pill dark l-score">
            <span class="p-mono">12.40s</span>
            <i class="l-sep"></i>
            <span class="p-mono" style="color:#fbbf24">你 38%</span>
            <i class="l-sep"></i>
            <span class="p-mono" style="color:#38bdf8">K 46%</span>
          </span>
        </div>
        <span class="lg-pill dark l-source" style="color:#30d158">${ICONS.wifi}<span class="p-mono">38ms</span></span>
      </div>`
  }

  function bottomTouchDock() {
    const r = 23
    const c = 2 * Math.PI * r
    const dashOffset = (c * 0.35).toFixed(1)
    return `
      <div class="l-bottom-dock">
        <div class="brake-fab">
          <svg viewBox="0 0 40 40" width="26" height="26" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round">
            <path d="M20 4 V11" stroke-width="3" />
            <path d="M8 12 H32 L35 33 Q35.3 36 32.3 36 H7.7 Q4.7 36 5 33 Z" fill="currentColor" fill-opacity="0.28" />
          </svg>
          <span class="bf-txt">BRAKE</span>
        </div>
        <div class="l-telem-card">
          <div class="l-telem-row">
            <span style="color:#fbbf24">⚡ 65%</span>
            <span style="color:#fbbf24">SWEET 34°</span>
          </div>
          <div class="l-steer-inline">
            <div class="l-steer-sweet" style="left:16%;width:20%"></div>
            <div class="l-steer-sweet" style="left:64%;width:20%"></div>
            <div class="l-steer-mid"></div>
            <div class="l-steer-thumb" style="left:72%"></div>
          </div>
        </div>
        <div class="nitro-fab">
          <svg class="nf-ring" viewBox="0 0 54 54">
            <circle cx="27" cy="27" r="${r}" fill="none" stroke="rgba(255,255,255,0.12)" stroke-width="3" />
            <circle cx="27" cy="27" r="${r}" fill="none" stroke="#fbbf24" stroke-width="3" stroke-linecap="round"
              stroke-dasharray="${c.toFixed(1)}" stroke-dashoffset="${dashOffset}" />
          </svg>
          <span class="nf-bolt">⚡</span>
          <span class="nf-txt">65%</span>
        </div>
      </div>`
  }

  function touchZones() {
    return `
      <div class="l-zone left"><span class="l-chev">‹</span></div>
      <div class="l-zone right"><span class="l-chev">›</span></div>`
  }

  window.MM = {
    pin, ICONS, phoneFrame, landFrame, watchFrame,
    landHudSolo, landHudPK, bottomTouchDock, touchZones,
    landTrackSvg: window.MM_TRACKS.landTrackSvg,
    watchTrackSvg: window.MM_TRACKS.watchTrackSvg,
    renderIphoneMiniMap: window.MM_MAP.renderIphoneMiniMap,
    renderWatchMiniMap: window.MM_MAP.renderWatchMiniMap,
  }
})()
