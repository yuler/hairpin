// Row 05 · iOS 伴侣面板（iPhone Companion · 随画板 body.light 自动切换深色 OLED / 浅色高反差）
window.SCREENS = window.SCREENS || {}

;(function () {
  function miniSvg(hasRecord) {
    return `
      <svg viewBox="0 0 160 88" width="100%" height="100%" aria-hidden="true">
        <path d="M 18 72 C 42 72, 48 54, 42 36 C 36 18, 66 12, 74 28 C 82 44, 62 56, 86 64 C 110 72, 118 42, 108 24 C 102 14, 136 14, 142 30"
              fill="none" stroke="var(--ios-road)" stroke-width="10" stroke-linecap="round"/>
        <path d="M 18 72 C 42 72, 48 54, 42 36 C 36 18, 66 12, 74 28 C 82 44, 62 56, 86 64 C 110 72, 118 42, 108 24 C 102 14, 136 14, 142 30"
              fill="none" stroke="var(--ios-gold)" stroke-width="2.6" stroke-linecap="round"
              ${hasRecord ? 'stroke-dasharray="140 12"' : 'opacity="0.7"'}/>
        <circle cx="18" cy="72" r="3.5" fill="var(--ios-green)"/>
        <circle cx="142" cy="30" r="3.5" fill="var(--ios-red)"/>
      </svg>
    `
  }

  window.SCREENS['ios-companion'] = function () {
    const { pin, globeIconSvg, crownIconSvg, wristRollIconSvg } = window.HP

    const inner = `
      <div class="ios-app">
        <div class="ios-scroll">
          <div class="ios-nav-title">Hairpin</div>

          <!-- Watch Connection Status Card + Smart Launch/Ping CTA -->
          <div class="ios-card ios-status-wrap">
            <div class="ios-status-card">
              <div class="ios-watch-ico" aria-hidden="true">
                <svg viewBox="0 0 24 24"><rect x="6" y="5" width="12" height="14" rx="3"/><path d="M9 5V2h6v3M9 19v3h6v-3"/></svg>
              </div>
              <div class="ios-status-text">
                <div class="ios-status-title">Apple Watch 已连接</div>
                <div class="ios-status-sub">设置与赛道成绩实时同步中</div>
              </div>
              <div class="ios-sync-btn" aria-hidden="true">
                <svg viewBox="0 0 24 24"><path d="M21 12a9 9 0 0 0-9-9 9.75 9.75 0 0 0-6.74 2.74L3 8"/><path d="M3 3v5h5"/><path d="M3 12a9 9 0 0 0 9 9 9.75 9.75 0 0 0 6.74-2.74L21 16"/><path d="M16 16h5v5"/></svg>
              </div>
            </div>

            <div class="ios-div"></div>

            <div class="ios-launch-watch-btn" style="position:relative;">
              <svg viewBox="0 0 24 24" aria-hidden="true"><rect x="6" y="5" width="12" height="14" rx="3"/><path d="M9 5V2h6v3M9 19v3h6v-3"/><path d="M10.5 9.8l3.8 2.2-3.8 2.2z" fill="currentColor" stroke="none"/></svg>
              <span>在手表上打开 Hairpin</span>
              ${pin(1, '状态卡下方全宽智能按钮：未安装时跳转系统 Watch App；已配对待机时轻提示「抬腕打开手表上的 Hairpin」并同步配置；已连接前台时向手表发送触感震动提示（Ping）', 'top:-6px; right:6px;', true)}
            </div>
          </div>

          <!-- Watch & Companion Settings Card: compact single-line rows -->
          <div class="ios-card ios-settings-card">
            <div class="ios-sec-head">
              <div class="ios-sec-title">手表与伴侣设置</div>
              <div class="ios-sec-sub">语言与操控修改后自动同步至 Apple Watch</div>
            </div>

            <!-- Theme: iPhone only, with ? tip explaining Watch stays pure OLED dark -->
            <div class="ios-row-setting" style="position:relative;">
              <span class="ios-row-key ios-key-tip">
                主题
                <i class="ios-tip-badge" title="仅作用于 iPhone 伴侣页，Apple Watch 固定纯黑 OLED 模式">?</i>
              </span>
              <div class="ios-seg-inline" aria-label="Theme">
                <span class="ios-seg-item ios-theme-dark-btn" title="Dark OLED">
                  <svg viewBox="0 0 24 24"><path d="M12 3a6 6 0 0 0 9 9 9 9 0 1 1-9-9Z"/></svg>
                </span>
                <span class="ios-seg-item ios-theme-light-btn" title="Light Ink">
                  <svg viewBox="0 0 24 24"><circle cx="12" cy="12" r="4"/><path d="M12 2v2M12 20v2m-7.07-17.07 1.41 1.41m11.32 11.32 1.41 1.41M2 12h2m16 0h2M6.34 17.66l-1.41 1.41M19.07 4.93l-1.41 1.41"/></svg>
                </span>
              </div>
              ${pin(2, '仅控制 iPhone 伴侣页浅/深色外观；旁侧「?」提示说明 Apple Watch 遵循 watchOS 规范固定纯黑 OLED', 'top:-6px; right:-4px;', true)}
            </div>

            <div class="ios-div"></div>

            <!-- Language: Globe + Flags (fixed row height prevents vertical jump on locale switch) -->
            <div class="ios-row-setting" style="position:relative;">
              <span class="ios-row-key">语言</span>
              <div class="ios-seg-inline" aria-label="Language">
                <span class="ios-seg-item" title="System">
                  ${globeIconSvg()}
                </span>
                <span class="ios-seg-item active ios-flag" title="简体中文">🇨🇳</span>
                <span class="ios-seg-item ios-flag" title="English">🇺🇸</span>
              </div>
              ${pin(3, 'App 内即时切换语言（🌐 / 🇨🇳 / 🇺🇸）并同步手表；固定标题与副标题单行高度，修复切换中英文时页面上下跳动', 'top:-6px; right:-4px;', true)}
            </div>

            <div class="ios-div"></div>

            <!-- Control Mode: Crown + new Wrist-Roll icon -->
            <div class="ios-row-setting" style="position:relative;">
              <span class="ios-row-key">操控</span>
              <div class="ios-seg-inline" aria-label="Control Mode">
                <span class="ios-seg-item active ios-ico-txt">
                  ${crownIconSvg()}
                  表冠
                </span>
                <span class="ios-seg-item ios-ico-txt">
                  ${wristRollIconSvg()}
                  旋腕
                </span>
              </div>
              ${pin(4, '表冠沿用 iOS digitalcrown.arrow.clockwise，旋腕统一为「微倾斜表盘 + 两侧弧形摆动箭头」，与手表设置页一致', 'bottom:-6px; right:-4px;', true)}
            </div>
          </div>

          <!-- Tracks & Watch Records -->
          <div class="ios-tracks-head">赛道与手表成绩</div>

          <div class="ios-card ios-track-row" style="position:relative;">
            <div class="ios-mini-box">${miniSvg(true)}</div>
            <div class="ios-track-meta">
              <div class="ios-track-name">每日山道 #1215</div>
              <div class="ios-track-tag w-mono">#1215</div>
            </div>
            <div class="ios-track-score">
              <b class="w-mono">14,820</b>
              <span>最高分</span>
            </div>
            ${pin(5, '从手表同步的赛道最高分与金色弯心胎痕缩略图', 'top:6px; right:6px;', true)}
          </div>

          <div class="ios-card ios-track-row">
            <div class="ios-mini-box">${miniSvg(true)}</div>
            <div class="ios-track-meta">
              <div class="ios-track-name"><i class="ios-stage-pill w-mono">S1</i>宽道热身</div>
              <div class="ios-track-tag w-mono">S1</div>
            </div>
            <div class="ios-track-score">
              <b class="w-mono">11,450</b>
              <span>最高分</span>
            </div>
          </div>

          <div class="ios-card ios-track-row">
            <div class="ios-mini-box">${miniSvg(false)}</div>
            <div class="ios-track-meta">
              <div class="ios-track-name"><i class="ios-stage-pill w-mono">S2</i>经典山道</div>
              <div class="ios-track-tag w-mono">S2</div>
            </div>
            <div class="ios-track-score dim">
              <b class="w-mono">--</b>
              <span>最高分</span>
            </div>
          </div>
        </div>
      </div>
    `

    return window.BOARD.frame('phone', inner, { cls: 'ios-companion' })
  }
})()
