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
    const { pin } = window.HP

    const inner = `
      <div class="ios-app">
        <div class="ios-scroll">
          <div class="ios-nav-title">Hairpin</div>

          <!-- Watch Connection Status Card -->
          <div class="ios-card ios-status-card">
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
            ${pin(1, 'WatchConnectivity 实时连接状态卡，支持手动触发同步；手表仍可 100% 离线独立游玩', 'top:6px; right:6px;', true)}
          </div>

          <!-- Watch Settings Card: compact single-line rows (label left, icon controls right) -->
          <div class="ios-card ios-settings-card">
            <div class="ios-sec-head">
              <div class="ios-sec-title">手表设置</div>
              <div class="ios-sec-sub">修改后自动同步至 Apple Watch</div>
            </div>

            <!-- Theme: Moon / Sun pure icons (auto-reflects board dark/light mode) -->
            <div class="ios-row-setting" style="position:relative;">
              <span class="ios-row-key">主题</span>
              <div class="ios-seg-inline" aria-label="Theme">
                <span class="ios-seg-item ios-theme-dark-btn" title="Dark OLED">
                  <svg viewBox="0 0 24 24"><path d="M12 3a6 6 0 0 0 9 9 9 9 0 1 1-9-9Z"/></svg>
                </span>
                <span class="ios-seg-item ios-theme-light-btn" title="Light Ink">
                  <svg viewBox="0 0 24 24"><circle cx="12" cy="12" r="4"/><path d="M12 2v2M12 20v2m-7.07-17.07 1.41 1.41m11.32 11.32 1.41 1.41M2 12h2m16 0h2M6.34 17.66l-1.41 1.41M19.07 4.93l-1.41 1.41"/></svg>
                </span>
              </div>
              ${pin(2, '单行左键右值：纯月亮/太阳图标切黑白主题（随画板 T 键联动预览），1:1 同步手表含赛道画布', 'top:-6px; right:-4px;', true)}
            </div>

            <div class="ios-div"></div>

            <!-- Language: Globe + Flags -->
            <div class="ios-row-setting" style="position:relative;">
              <span class="ios-row-key">语言</span>
              <div class="ios-seg-inline" aria-label="Language">
                <span class="ios-seg-item" title="System">
                  <svg viewBox="0 0 24 24"><circle cx="12" cy="12" r="9"/><path d="M3.6 9h16.8M3.6 15h16.8M12 3a14 14 0 0 0 0 18M12 3a14 14 0 0 1 0 18"/></svg>
                </span>
                <span class="ios-seg-item active ios-flag" title="简体中文">🇨🇳</span>
                <span class="ios-seg-item ios-flag" title="English">🇺🇸</span>
              </div>
              ${pin(3, 'App 内即时切换语言（跟随系统 🌐 / 🇨🇳 / 🇺🇸），无需改系统语言或重启，自动同步至手表', 'top:-6px; right:-4px;', true)}
            </div>

            <div class="ios-div"></div>

            <!-- Control Mode: Icon + ultra-short text -->
            <div class="ios-row-setting">
              <span class="ios-row-key">操控</span>
              <div class="ios-seg-inline" aria-label="Control Mode">
                <span class="ios-seg-item active ios-ico-txt">
                  <svg viewBox="0 0 24 24"><circle cx="12" cy="12" r="7"/><path d="M12 2v3M12 19v3M2 12h3M19 12h3"/></svg>
                  表冠
                </span>
                <span class="ios-seg-item ios-ico-txt">
                  <svg viewBox="0 0 24 24"><path d="M21 12a9 9 0 1 1-3-6.7"/><path d="M21 3v6h-6"/></svg>
                  旋腕
                </span>
              </div>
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
            ${pin(4, '从手表同步的赛道最高分与金色弯心胎痕缩略图', 'top:6px; right:6px;', true)}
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

          <div class="ios-card ios-track-row">
            <div class="ios-mini-box">${miniSvg(false)}</div>
            <div class="ios-track-meta">
              <div class="ios-track-name"><i class="ios-stage-pill w-mono">S3</i>发卡连击</div>
              <div class="ios-track-tag w-mono">S3</div>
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
