// Row 05 — Legal & Support Subpages (Privacy / Terms / Support shared template)
(function () {
  const { pin, bars, frame, header } = window.WEB_H

  window.SCREENS['subpages'] = function (v) {
    const isPhone = v === 'phone'
    const isDesk = v === 'desktop'

    const inner = `
      ${header(v)}
      <div class="wp-scroll">
        <div style="display:flex;align-items:center;justify-content:space-between;gap:8px;flex-wrap:wrap;">
          <span class="btn btn-sm btn-ghost">← 返回首页${pin(1, '返回 Landing Page 首页（/）', 'top:-8px;right:-8px;', true)}</span>
          <div class="sub-tabs">
            ${pin(2, '复用同一套子页模板：Privacy Policy / Terms / Support 互切', 'top:-8px;right:-8px;', true)}
            <span class="sub-tab on">Privacy</span>
            <span class="sub-tab">Terms</span>
            <span class="sub-tab">Support</span>
          </div>
        </div>

        <div class="doc-layout">
          ${
            isDesk
              ? `<aside class="doc-toc">
                  ${pin(3, 'Desktop 左侧固定目录，点击平滑跳转对应条款章节', 'top:-8px;right:-6px;', true)}
                  <div class="ph-sub" style="padding:0 6px;">ON THIS PAGE</div>
                  <div class="doc-toc-item on">1. 数据收集说明</div>
                  <div class="doc-toc-item">2. 本地存储与隐私</div>
                  <div class="doc-toc-item">3. TestFlight 诊断</div>
                  <div class="doc-toc-item">4. 联系与支持</div>
                </aside>`
              : `<div class="doc-toc" style="flex-direction:row;align-items:center;justify-content:space-between;">
                  <span class="ph-label">目录：1. 数据收集说明 ▾</span>
                  <span class="ph-sub">4 节</span>
                  ${pin(3, 'Tablet / iPhone 折叠为顶部目录选择器，点击展开章节列表', 'top:-8px;right:-6px;', true)}
                </div>`
          }

          <div class="doc-main">
            <div class="doc-block">
              <div class="doc-h">Privacy Policy · 文档正文占位</div>
              <div class="ph-sub">Last updated: 2026-12 · Hairpin iOS &amp; watchOS</div>
              ${bars([96, 88, 92, 64])}
            </div>
            <div class="doc-block">
              <div class="doc-h">2. 章节标题占位</div>
              ${bars([94, 82, 70])}
            </div>
            <div class="ph-box ph-box-accent" style="align-items:flex-start;text-align:left;padding:10px 12px;">
              ${pin(4, 'Support 入口占位：点击呼起邮件客户端或跳转 GitHub Issues / 表单', 'top:8px;right:8px;', true)}
              <div class="ph-label">Need Help? · Support 联系占位块</div>
              <div class="ph-sub">support@hairpin.app · GitHub Issues 反馈通道</div>
            </div>
          </div>
        </div>
      </div>`

    return frame(v, inner, {
      url: 'hairpin.app/privacy',
      notes: [
        '<strong>返回入口：</strong>顶部提供明确的「← 返回首页」与品牌 Logo 点击回首页。',
        '<strong>共用模板：</strong>Privacy / Terms / Support 三页共用同一套阅读与支持布局，仅切换正文内容。',
        '<strong>目录导航：</strong>Desktop 左侧 Sticky TOC；Tablet / iPhone 折叠为顶部下拉目录。',
        '<strong>支持联系：</strong>底部常驻 Support 卡片（邮件 + GitHub Issues），减少用户找入口成本。',
      ],
    })
  }
})()
