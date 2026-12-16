// Shared full-page placeholder helpers for Hairpin Website Landing Page board.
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

  function frame(device, styleCls, inner, notes) {
    const preset = device === 'desktop' ? 'browser' : device === 'tablet' ? 'tablet' : 'phone'
    const body = `<div class="wp wp-${device} ${styleCls}">${inner}</div>`
    const fOpts = { url: 'hairpin.app', cls: 'bf-full' }
    return BOARD.frame(preset, body, fOpts) + (notes ? noteList(notes) : '')
  }

  // Header: NO TestFlight button on top-right (Hero already has primary download CTA)
  function header(device) {
    if (device === 'phone') {
      return `
        <header class="wp-header">
          <div class="wp-brand"><i class="wp-logo">H</i><span>Hairpin</span></div>
          <div class="wp-actions">
            <span class="btn-icon" aria-label="Menu">☰${pin(1, '点击展开移动端菜单抽屉（含锚点、语言切换、Light/Dark 切换；顶栏不放重复下载按钮）', 'bottom:-12px;right:0;', true)}</span>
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
          ${pin(1, 'Sticky 顶栏锚点：点击平滑滚动至对应区块', 'bottom:-14px;right:-14px;')}
        </nav>
        <div class="wp-actions">
          <span class="btn btn-sm">🌐 中/EN ▾</span>
          <span class="btn-icon" aria-label="Theme">◐</span>
          ${pin(2, '仅保留语言下拉（中/EN/JP）与 Light/Dark 切换，去掉右上角重复下载按钮', 'bottom:-14px;right:0;', true)}
        </div>
      </header>`
  }

  // Hero: NO "in development" badge; Left = Title + TestFlight CTA + Watch Video CTA; Right = Embedded Quick Reaction Demo
  function hero(device, isStyleB) {
    const isPhone = device === 'phone'
    const pDl = isPhone ? 2 : 3
    const pVid = isPhone ? 3 : 4
    const pDemo = isPhone ? 4 : 5

    return `
      <section class="wp-sec">
        <div class="hero-grid">
          <div class="hero-copy">
            ${isStyleB ? '<span class="sec-eyebrow">01 // HAIRPIN · IOS &amp; WATCHOS</span>' : ''}
            <div class="hero-title">Hero Title Placeholder<br/>抬腕 30 秒极简漂移</div>
            ${bars(isPhone ? [96, 80] : [92, 84, 62])}
            <div class="hero-ctas">
              <span class="btn btn-pri ${isPhone ? 'btn-block' : ''}">
                ↓ TestFlight 下载 (iOS)
                ${pin(pDl, '主 CTA：跳转 Apple TestFlight 公开测试页（目前仅支持 iOS / Apple Watch）', 'top:-8px;right:-4px;', true)}
              </span>
              <span class="btn btn-ghost ${isPhone ? 'btn-block' : ''}">
                ▶ 查看演示视频
                ${pin(pVid, '次 CTA：点击弹出 Video Demo 播放弹窗（iOS / Apple Watch 实机演示占位）', 'top:-8px;right:-4px;', true)}
              </span>
            </div>
            <div class="hero-meta">
              <span>iOS 17+ / watchOS 10+</span>
              <span>·</span>
              <span>TestFlight</span>
            </div>
          </div>

          <div class="demo-card">
            ${pin(pDemo, '默认内嵌动态交互 Demo：点击/按 Space 体验 Ready → Go! → 毫秒成绩，不需跳转弹窗', 'top:8px;right:8px;', true)}
            <div class="demo-top">
              <span class="ph-label">${isStyleB ? 'QUICK_REACTION_DEMO' : '⚡ Quick Reaction Demo'}</span>
              <span class="ph-sub">LIVE INTERACTIVE BLOCK</span>
            </div>
            <div class="demo-steps">
              <span class="demo-step">1. Ready</span>
              <span class="demo-step">2. Go!</span>
              <span class="demo-step on">3. Result</span>
            </div>
            <div class="ph-box ph-box-acc demo-stage">
              <span class="ph-sub">REACTION TIME PLACEHOLDER</span>
              <span class="demo-ms">184 ms</span>
              <span class="ph-sub">点击区域 / Space 键触发测试</span>
            </div>
            <div class="demo-foot">
              <span>Best: 162 ms</span>
              <span>↻ 点击重试占位</span>
            </div>
          </div>
        </div>
      </section>`
  }

  const REVIEWS = [
    { name: 'TestFlight 玩家 #01', role: 'Watch Ultra 2', widths: [96, 82, 54] },
    { name: 'TestFlight 玩家 #02', role: 'Series 9 · 表冠', widths: [92, 78, 60] },
    { name: 'TestFlight 玩家 #03', role: 'Series 8 · 旋腕', widths: [94, 74, 48] },
  ]

  const FAQS = [
    { q: '如何通过 TestFlight 安装 iOS / Apple Watch 版？', open: true },
    { q: '目前支持哪些 iPhone 与 Apple Watch 机型？', open: false },
    { q: '没有 Apple Watch 可以在 iPhone 上玩吗？', open: false },
    { q: '后续会支持 Android 或桌面端吗？', open: false },
  ]

  function testimonials(device, pinNo, isStyleB) {
    const isPhone = device === 'phone'
    const list = isPhone ? REVIEWS.slice(0, 1) : device === 'tablet' ? REVIEWS.slice(0, 2) : REVIEWS
    return `
      <section class="wp-sec">
        <div class="sec-head">
          <span class="sec-eyebrow">${isStyleB ? '03 // TESTIMONIALS' : 'Testimonials'}</span>
          <div class="sec-title">来自早期 TestFlight 玩家</div>
        </div>
        <div class="testi-wrap">
          ${pin(pinNo, isPhone ? '移动端单卡横滑切换 + 底部圆点指示器' : 'Desktop 3 列 / Tablet 2 列评价卡片占位', 'top:-8px;right:6px;', true)}
          <div class="testi-grid">
          ${list
            .map(
              r => `
            <div class="testi-card">
              <div class="testi-author">
                <span class="avatar"></span>
                <div class="author-meta">
                  <span class="author-name">${r.name}</span>
                  <span class="author-role">${r.role}</span>
                </div>
              </div>
              ${bars(r.widths, 'bar-sm')}
            </div>`
            )
            .join('')}
          </div>
        </div>
        ${isPhone ? '<div class="carousel-dots"><i class="on"></i><i></i><i></i></div>' : ''}
      </section>`
  }

  function faq(pinNo, isStyleB) {
    const listHtml = `
      <div class="faq-list">
        ${FAQS.map(
          (f, i) => `
          <div class="faq-item">
            <div class="faq-q">
              <span>${f.q}</span>
              <span class="faq-chev">${f.open ? '−' : '+'}</span>
            </div>
            ${f.open ? bars([96, 74], 'bar-sm') : ''}
            ${i === 0 ? pin(pinNo, '手风琴交互：点击任意行展开/收起答案（默认第 1 条展开）', 'top:7px;right:28px;', true) : ''}
          </div>`
        ).join('')}
      </div>`

    return `
      <section class="wp-sec">
        <div class="${isStyleB ? '' : 'faq-wrap'}">
          <div class="sec-head" style="margin-bottom:12px;">
            <span class="sec-eyebrow">${isStyleB ? '04 // FAQ' : 'FAQ'}</span>
            <div class="sec-title">常见问题</div>
          </div>
          ${listHtml}
        </div>
      </section>`
  }

  // Footer: PC/Tablet = 3 vertical columns; Mobile = 2 columns per row (no left-nav subpage needed)
  function footer(device, pinNo) {
    const isPhone = device === 'phone'
    const colsHtml = isPhone
      ? `
        <div class="footer-col">
          <h4>Product</h4>
          <span>Features</span>
          <span>Quick Demo</span>
          <span>TestFlight (iOS)</span>
        </div>
        <div class="footer-col">
          <h4>Legal</h4>
          <span>Privacy Policy</span>
          <span>Terms of Service</span>
        </div>
        <div class="footer-col">
          <h4>Support</h4>
          <span>Help &amp; FAQ</span>
          <span>Email Support ↗</span>
        </div>
        <div class="footer-col">
          <h4>Others</h4>
          <span>GitHub ↗</span>
          <span>X (Twitter) ↗</span>
        </div>`
      : `
        <div class="footer-col">
          <h4>Product</h4>
          <span>Features</span>
          <span>Quick Reaction Demo</span>
          <span>TestFlight (iOS / Watch)</span>
        </div>
        <div class="footer-col">
          <h4>Legal &amp; Support</h4>
          <span>Privacy Policy</span>
          <span>Terms of Service</span>
          <span>Support · support@hairpin.app</span>
        </div>
        <div class="footer-col">
          <h4>Others</h4>
          <span>GitHub ↗</span>
          <span>X (Twitter) ↗</span>
          <span>Press / Contact ↗</span>
        </div>`

    return `
      <footer class="wp-footer">
        <div class="footer-cols">
          ${pin(pinNo, isPhone ? '移动端 Footer：一行两列直接列出（Product / Legal / Support / Others），无需独立侧栏子页' : 'PC / Tablet Footer：一行三列垂直排布，直接列出 Privacy / Terms / Support / Others 链接', 'top:-8px;right:0;', true)}
          ${colsHtml}
        </div>
        <div class="footer-bottom">
          <div class="wp-brand"><i class="wp-logo">H</i><span>Hairpin · © 2026</span></div>
          <span>🌐 中/EN · ◐ Theme</span>
        </div>
      </footer>`
  }

  window.WEB_H = { pin, bars, frame, header, hero, testimonials, faq, footer }
})()
