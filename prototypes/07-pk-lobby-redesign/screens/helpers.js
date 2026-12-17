// Shared icons, pin helper, and iPhone Liquid Glass frame for 07-pk-lobby-redesign
(function () {
  window.SCREENS = window.SCREENS || {}

  function pin(n, text, posStyle, rightAligned) {
    const safe = String(text).replace(/"/g, '&quot;')
    const cls = rightAligned ? 'pin-r' : 'pin'
    return `<span class="${cls}" style="${posStyle}" data-note="${safe}">${n}</span>`
  }

  const ICONS = {
    back: '<svg viewBox="0 0 24 24"><path d="m15 18-6-6 6-6"/></svg>',
    close: '<svg viewBox="0 0 24 24"><path d="M18 6 6 18M6 6l12 12"/></svg>',
    chevronRight: '<svg viewBox="0 0 24 24"><path d="m9 6 6 6-6 6"/></svg>',
    refresh: '<svg viewBox="0 0 24 24"><path d="M21 12a9 9 0 1 1-2.64-6.36"/><path d="M21 3v6h-6"/></svg>',
    copy: '<svg viewBox="0 0 24 24"><rect x="9" y="9" width="12" height="12" rx="2"/><path d="M5 15H4a1 1 0 0 1-1-1V4a1 1 0 0 1 1-1h10a1 1 0 0 1 1 1v1"/></svg>',
    share: '<svg viewBox="0 0 24 24"><path d="M12 3v13M7 8l5-5 5 5"/><path d="M5 12v7a2 2 0 0 0 2 2h10a2 2 0 0 0 2-2v-7"/></svg>',
    link: '<svg viewBox="0 0 24 24"><path d="M10 13a5 5 0 0 0 7.5.5l3-3a5 5 0 0 0-7-7l-1.7 1.7"/><path d="M14 11a5 5 0 0 0-7.5-.5l-3 3a5 5 0 0 0 7 7l1.7-1.7"/></svg>',
    check: '<svg viewBox="0 0 24 24"><path d="m5 12.5 4.5 4.5L19 7.5"/></svg>',
    flame: '<svg viewBox="0 0 24 24"><path d="M12 2c1.5 3 4.5 5 4.5 9.2A5.5 5.5 0 0 1 11 17c-2.8 0-5-2.1-5-4.9 0-2.1 1.2-3.9 2.5-5.1.1 1.4.8 2.4 1.8 2.7-.2-2.7.5-5.4 1.7-7.7Z"/><path d="M12 22c3.8 0 7-3 7-7.2"/></svg>',
    flag: '<svg viewBox="0 0 24 24"><path d="M5 21V4"/><path d="M5 4h11l-2 4.5L16 13H5"/></svg>',
    lock: '<svg viewBox="0 0 24 24"><rect x="5" y="11" width="14" height="10" rx="2"/><path d="M8 11V7a4 4 0 0 1 8 0v4"/></svg>',
  }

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

  function nav(title) {
    return `
      <div class="p-navbar">
        <span class="lg-circle" aria-label="返回">${ICONS.back}</span>
        <div class="p-nav-center">${title}</div>
        <span style="width:36px"></span>
      </div>`
  }

  window.PKH = { pin, ICONS, phoneFrame, nav }
})()
