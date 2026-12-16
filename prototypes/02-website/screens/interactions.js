// Row 04 — Key Interaction States (04a Quick Reaction Demo Modal, 04b Nav / Language Overlay)
(function () {
  const { pin, bars, frame, header } = window.WEB_H

  // 04a — Quick Reaction Demo Modal
  window.SCREENS['interactions-demo'] = function (v) {
    const isPhone = v === 'phone'

    const inner = `
      ${header(v)}
      <div class="wp-scroll" style="opacity:0.28;pointer-events:none;">
        <div class="ph-box" style="height:140px;"><span class="ph-sub">Hero 背景变暗锁定滚动</span></div>
        <div class="ph-box" style="height:180px;"><span class="ph-sub">Video Demo 背景</span></div>
      </div>

      <div class="overlay-backdrop ${isPhone ? 'sheet-align' : ''}">
        <div class="modal-card">
          <div class="modal-head">
            <span class="modal-title">⚡ Quick Reaction Demo</span>
            <span class="btn-icon">×${pin(1, '点击 ×、遮罩空白处或按 Esc 关闭弹窗返回 Hero', 'top:-8px;right:-6px;', true)}</span>
          </div>

          <div class="step-strip">
            ${pin(2, '三段状态占位：Ready 待命 → Go! 亮灯触发 → Result 显示毫秒成绩', 'top:-10px;left:4px;')}
            <div class="step-pill">1. Ready 待命</div>
            <div class="step-pill">2. Go! 立即点击</div>
            <div class="step-pill active">3. Result 成绩</div>
          </div>

          <div class="ph-box ph-box-accent demo-arena">
            ${pin(3, '主交互热区：Desktop 支持 Space 键/点击，Tablet/iPhone 支持点击触发计时', 'top:8px;right:8px;', true)}
            <div class="ph-sub">REACTION TIME PLACEHOLDER</div>
            <div class="demo-score">184 ms</div>
            <div class="ph-sub">成绩提示占位 · “足够切进发卡弯甜点区”</div>
          </div>

          <div class="hero-ctas">
            <span class="btn btn-pri ${isPhone ? 'btn-block' : ''}" style="flex:1;">
              ↓ 下载 TestFlight 完整版
              ${pin(4, '试玩后转化主 CTA：直接跳转 TestFlight', 'top:-8px;right:-4px;', true)}
            </span>
            <span class="btn btn-ghost ${isPhone ? 'btn-block' : ''}">↻ 再试一次</span>
          </div>
        </div>
      </div>`

    return frame(v, inner, {
      notes: [
        '<strong>关闭方式：</strong>点击右上 ×、点击半透明遮罩或按 Esc 关闭（背景禁止滚动）。',
        '<strong>三段状态流：</strong>待命（随机等待）→ 信号触发 → 毫秒成绩展示（此处仅用占位块示意流程）。',
        '<strong>触发热区：</strong>Desktop 兼容鼠标点击与 Space 键；Tablet/iPhone 为大面积触控热区。',
        '<strong>转化出口：</strong>成绩态提供「下载 TestFlight」主转化按钮与「再试一次」重置按钮。',
      ],
    })
  }

  // 04b — Language Dropdown (Desktop/Tablet) & Mobile Drawer (iPhone)
  window.SCREENS['interactions-nav'] = function (v) {
    const isPhone = v === 'phone'

    if (isPhone) {
      const inner = `
        <header class="wp-header">
          <div class="wp-brand"><i class="wp-logo">H</i><span>Hairpin</span></div>
          <div class="wp-actions">
            <span class="btn-icon">×${pin(1, '点击 × 收起移动端全屏导航抽屉', 'bottom:-12px;right:0;', true)}</span>
          </div>
        </header>
        <div class="mobile-drawer">
          <div class="drawer-links">
            <div class="drawer-link"><span>Features</span><span>→</span></div>
            <div class="drawer-link"><span>Testimonials</span><span>→</span></div>
            <div class="drawer-link"><span>FAQ</span><span>→</span></div>
            <div class="drawer-link"><span>Support / Legal</span><span>→</span></div>
          </div>
          <div class="drawer-row">
            ${pin(2, '点击切换站点语言，即时更新文案并记忆偏好', 'top:-8px;right:8px;', true)}
            <span>🌐 语言 Language</span>
            <span class="seg"><span class="on">中文</span><span>EN</span><span>JP</span></span>
          </div>
          <div class="drawer-row">
            ${pin(3, 'Light / Dark / System 主题切换，与系统偏好同步', 'top:-8px;right:8px;', true)}
            <span>◐ 外观 Theme</span>
            <span class="seg"><span class="on">Light</span><span>Dark</span></span>
          </div>
          <div style="margin-top:auto;">
            <span class="btn btn-pri btn-block">↓ TestFlight 下载 (iOS / Watch)</span>
          </div>
        </div>`

      return frame(v, inner, {
        notes: [
          '<strong>抽屉开关：</strong>由顶栏 ☰ 触发，点击 × 或选定锚点后自动收起并滚动到目标区。',
          '<strong>多语言切换：</strong>抽屉内分段器切换（中 / EN / JP），持久化至本地偏好。',
          '<strong>Light / Dark 切换：</strong>支持浅色 / 深色即时切换（可在当前看板按 T 预览全站两套模式）。',
        ],
      })
    }

    const inner = `
      ${header(v)}
      <div class="dropdown-pop">
        ${pin(1, '点击顶栏 🌐 按钮展开语言菜单；选中后关闭菜单并切换页面文案与 URL/cookie', 'top:-8px;left:-8px;')}
        <div class="dd-item on"><span>简体中文</span><span>✓</span></div>
        <div class="dd-item"><span>English</span><span></span></div>
        <div class="dd-item"><span>日本語</span><span></span></div>
      </div>
      <div class="wp-scroll">
        <div class="ph-box" style="flex:1;align-items:flex-start;justify-content:flex-start;padding:18px;gap:10px;">
          ${pin(2, '点击顶栏 ◐ 图标在 Light / Dark 之间即时切换（当前看板按 T 键即可直接对比两套视觉）', 'top:10px;right:10px;', true)}
          <div class="ph-label">全局交互说明区（页面正文占位）</div>
          ${bars([78, 66, 52])}
          <div class="ph-sub">点击外部区域或按 Esc 自动收起语言下拉菜单。</div>
        </div>
      </div>`

    return frame(v, inner, {
      notes: [
        '<strong>语言下拉：</strong>锚定在顶栏 🌐 按钮下方，支持键盘上下选择与点击外部关闭。',
        '<strong>Light / Dark 切换：</strong>顶栏 ◐ 按钮一键切换，首次访问跟随系统 prefers-color-scheme。',
      ],
    })
  }
})()
