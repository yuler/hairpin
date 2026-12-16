// Shared placeholder helpers for Hairpin Website Landing Page board.
(function () {
  window.SCREENS = window.SCREENS || {}

  function esc(str) {
    return String(str).replace(/"/g, '&quot;')
  }

  function pin(no, note, style, rev) {
    const cls = rev ? 'pin pin-r' : 'pin'
    return `<span class="${cls}" style="${style}" data-note="${esc(note)}">${no}</span>`
  }

  function bars(widths, cls) {
    const c = cls ? `bar ${cls}` : 'bar'
    return `<div class="bars">${widths.map(w => `<span class="${c}" style="width:${w}%"></span>`).join('')}</div>`
  }

  function noteList(items) {
    return `<ol class="note">${items.map(t => `<li>${t}</li>`).join('')}</ol>`
  }

  function frame(v, inner, opts) {
    const o = opts || {}
    const preset = v === 'desktop' ? 'browser' : v === 'tablet' ? 'tablet' : 'phone'
    const wpCls = `wp wp-${v}`
    const body = `<div class="${wpCls}">${inner}</div>`
    const fOpts = {
      url: o.url || 'hairpin.app',
      cls: o.tall ? 'bf-tall' : '',
    }
    return BOARD.frame(preset, body, fOpts) + (o.notes ? noteList(o.notes) : '')
  }

  function header(v, opts) {
    const o = opts || {}
    const isPhone = v === 'phone'
    const pNav = o.pinNav ? pin(o.pinNav.no, o.pinNav.note, o.pinNav.style, o.pinNav.rev) : ''
    const pCtrl = o.pinCtrl ? pin(o.pinCtrl.no, o.pinCtrl.note, o.pinCtrl.style, o.pinCtrl.rev) : ''
    const pMenu = o.pinMenu ? pin(o.pinMenu.no, o.pinMenu.note, o.pinMenu.style, o.pinMenu.rev) : ''

    if (isPhone) {
      return `
        <header class="wp-header">
          <div class="wp-brand"><i class="wp-logo">H</i><span>Hairpin</span></div>
          <div class="wp-actions">
            <span class="btn btn-pri btn-sm">TestFlight</span>
            <span class="btn-icon" aria-label="Menu">☰${pMenu}</span>
          </div>
        </header>`
    }

    return `
      <header class="wp-header">
        <div class="wp-brand"><i class="wp-logo">H</i><span>Hairpin</span></div>
        <nav class="wp-nav">
          <span>Features</span>
          <span>Testimonials</span>
          <span>FAQ</span>
          ${pNav}
        </nav>
        <div class="wp-actions">
          <span class="btn btn-sm">🌐 中/EN ▾</span>
          <span class="btn-icon" aria-label="Theme">◐</span>
          <span class="btn btn-pri btn-sm">TestFlight</span>
          ${pCtrl}
        </div>
      </header>`
  }

  window.WEB_H = { pin, bars, noteList, frame, header }
})()
