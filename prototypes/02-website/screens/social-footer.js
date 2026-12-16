// Row 03 — Testimonials + FAQ + Footer
(function () {
  const { pin, bars, frame } = window.WEB_H

  const REVIEWS = [
    { name: 'TestFlight 玩家 #01', role: 'Apple Watch Ultra 2', widths: [96, 82, 54] },
    { name: 'TestFlight 玩家 #02', role: 'Series 9 · 表冠模式', widths: [92, 78, 60] },
    { name: 'TestFlight 玩家 #03', role: 'Series 8 · 旋腕通勤', widths: [94, 74, 48] },
  ]

  const FAQS = [
    { q: '如何通过 TestFlight 安装 iOS / Apple Watch 版？', open: true },
    { q: '目前支持哪些 iPhone 与 Apple Watch 机型？', open: false },
    { q: '会有 Android 或桌面端版本吗？', open: false },
    { q: '没有 Apple Watch 可以在 iPhone 上玩吗？', open: false },
  ]

  window.SCREENS['social-footer'] = function (v) {
    const isPhone = v === 'phone'
    const visibleReviews = isPhone ? REVIEWS.slice(0, 1) : v === 'tablet' ? REVIEWS.slice(0, 2) : REVIEWS

    const testiHtml = visibleReviews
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
      .join('')

    const faqHtml = FAQS.map(
      (f, i) => `
      <div class="faq-item">
        <div class="faq-q">
          <span>${f.q}</span>
          <span class="faq-chev">${f.open ? '−' : '+'}</span>
        </div>
        ${f.open ? bars([96, 72], 'bar-sm') : ''}
        ${i === 0 ? pin(2, '手风琴交互：点击任意问题行展开/收起答案（默认第 1 条展开）', 'top:6px;right:26px;', true) : ''}
      </div>`
    ).join('')

    const inner = `
      <div class="wp-scroll">
        <section>
          <div class="sec-head" style="margin-bottom:8px;">
            <span class="sec-eyebrow">Testimonials</span>
            <div class="sec-title">来自早期 TestFlight 玩家</div>
          </div>
          <div class="testi-grid">
            ${pin(1, isPhone ? 'iPhone 端支持左右横滑切换评价卡片 + 底部圆点指示' : 'Desktop 3 列 / Tablet 2 列卡片网格占位，可后续接真实评价', 'top:-8px;right:6px;', true)}
            ${testiHtml}
          </div>
          ${isPhone ? '<div class="carousel-dots"><i class="on"></i><i></i><i></i></div>' : ''}
        </section>

        <section>
          <div class="sec-head" style="margin-bottom:8px;">
            <span class="sec-eyebrow">FAQ</span>
            <div class="sec-title">常见问题</div>
          </div>
          <div class="faq-list">${faqHtml}</div>
        </section>
      </div>

      <footer class="wp-footer">
        <div class="footer-cols">
          <div class="footer-col">
            <div class="wp-brand"><i class="wp-logo">H</i><span>Hairpin</span></div>
            ${bars([86, 64], 'bar-sm')}
          </div>
          <div class="footer-col">
            <h4>Product</h4>
            <span>TestFlight (iOS)</span>
            <span>Features</span>
            <span>Quick Demo</span>
          </div>
          <div class="footer-col">
            ${pin(3, '站内跳转至 Legal / Support 子页模板（见 Row 05）', 'top:-6px;right:0;', true)}
            <h4>Legal</h4>
            <span>Privacy Policy</span>
            <span>Terms of Service</span>
            <span>Support</span>
          </div>
          <div class="footer-col">
            ${pin(4, '外部链接新标签打开（GitHub / X / Email / Press）', 'top:-6px;right:0;', true)}
            <h4>Others</h4>
            <span>GitHub ↗</span>
            <span>X (Twitter) ↗</span>
            <span>Email Contact ↗</span>
          </div>
        </div>
        <div class="footer-bottom">
          <span>© 2026 Hairpin · iOS &amp; watchOS</span>
          <span>🌐 中/EN · ◐ Theme</span>
        </div>
      </footer>`

    return frame(v, inner, {
      tall: true,
      notes: [
        '<strong>Testimonials：</strong>Desktop 3 列、Tablet 2 列、iPhone 单卡横滑 + 分页指示点。',
        '<strong>FAQ 手风琴：</strong>点击单条展开/收起答案，默认展开第一条 TestFlight 安装指引。',
        '<strong>Legal &amp; Support：</strong>Privacy / Terms / Support 跳转站内子页（见 Row 05）。',
        '<strong>Others Links：</strong>GitHub、X、Email 等外部链接新标签打开，底栏同步提供语言/主题快捷入口。',
      ],
    })
  }
})()
