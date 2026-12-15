// Row 05 · iOS 伴侣面板（iPhone Companion · 深色 OLED / 浅色高反差）
window.SCREENS = window.SCREENS || {}

;(function () {
  function miniSvg(isDark, hasRecord) {
    const road = isDark ? 'rgba(255,255,255,0.20)' : 'rgba(0,0,0,0.14)'
    const gold = isDark ? '#fbbf24' : '#d97706'
    const green = isDark ? '#30d158' : '#15803d'
    const red = isDark ? '#ff453a' : '#dc2626'
    return `
      <svg viewBox="0 0 160 88" width="100%" height="100%" aria-hidden="true">
        <path d="M 18 72 C 42 72, 48 54, 42 36 C 36 18, 66 12, 74 28 C 82 44, 62 56, 86 64 C 110 72, 118 42, 108 24 C 102 14, 136 14, 142 30"
              fill="none" stroke="${road}" stroke-width="10" stroke-linecap="round"/>
        <path d="M 18 72 C 42 72, 48 54, 42 36 C 36 18, 66 12, 74 28 C 82 44, 62 56, 86 64 C 110 72, 118 42, 108 24 C 102 14, 136 14, 142 30"
              fill="none" stroke="${gold}" stroke-width="2.6" stroke-linecap="round"
              ${hasRecord ? 'stroke-dasharray="140 12"' : 'opacity="0.7"'}/>
        <circle cx="18" cy="72" r="3.5" fill="${green}"/>
        <circle cx="142" cy="30" r="3.5" fill="${red}"/>
      </svg>
    `
  }

  function renderCompanion(theme) {
    const { pin } = window.HP
    const isDark = theme === 'dark'
    const cls = isDark ? 'ios-dark' : 'ios-light'

    const inner = `
      <div class="ios-app ${cls}">
        <div class="ios-scroll">
          <div class="ios-nav-title">Hairpin</div>

          <!-- Watch Connection Status Card -->
          <div class="ios-card ios-status-card">
            <div class="ios-watch-ico" aria-hidden="true">
              <svg viewBox="0 0 24 24"><rect x="6" y="5" width="12" height="14" rx="3"/><path d="M9 5V2h6v3M9 19v3h6v-3"/></svg>
            </div>
            <div class="ios-status-text">
              <div class="ios-status-title">${isDark ? 'Apple Watch 已连接' : 'Apple Watch Connected'}</div>
              <div class="ios-status-sub">${isDark ? '设置与赛道成绩实时同步中' : 'Live sync active for settings & scores'}</div>
            </div>
            <div class="ios-sync-btn" aria-hidden="true">
              <svg viewBox="0 0 24 24"><path d="M21 12a9 9 0 0 0-9-9 9.75 9.75 0 0 0-6.74 2.74L3 8"/><path d="M3 3v5h5"/><path d="M3 12a9 9 0 0 0 9 9 9.75 9.75 0 0 0 6.74-2.74L21 16"/><path d="M16 16h5v5"/></svg>
            </div>
            ${pin(1, 'WatchConnectivity 实时连接状态卡，支持手动触发同步；手表仍可 100% 离线独立游玩', 'top:6px; right:6px;', true)}
          </div>

          <!-- Watch Settings Card -->
          <div class="ios-card ios-settings-card">
            <div class="ios-sec-head">
              <div class="ios-sec-title">${isDark ? '手表设置' : 'Watch Settings'}</div>
              <div class="ios-sec-sub">${isDark ? '修改后自动同步到你的 Apple Watch' : 'Changes sync automatically with your Apple Watch.'}</div>
            </div>

            <!-- Theme -->
            <div class="ios-field" style="position:relative;">
              <div class="ios-label">${isDark ? '外观主题' : 'Theme'}</div>
              <div class="ios-grid-2">
                <div class="ios-theme-opt ${isDark ? 'active' : ''}">
                  <span class="ios-swatch dark"><i></i></span>
                  <span>${isDark ? '深色 OLED' : 'Dark OLED'}</span>
                </div>
                <div class="ios-theme-opt ${!isDark ? 'active' : ''}">
                  <span class="ios-swatch light"><i></i></span>
                  <span>${isDark ? '浅色高反差' : 'Light Ink'}</span>
                </div>
              </div>
              ${pin(2, '黑白主题 1:1 双向同步至手表（含 60fps 赛道画布）', 'top:-2px; right:0;', true)}
            </div>

            <div class="ios-div"></div>

            <!-- Language -->
            <div class="ios-field" style="position:relative;">
              <div class="ios-label">${isDark ? '语言' : 'Language'}</div>
              <div class="ios-grid-3">
                <div class="ios-seg-opt">${isDark ? '跟随系统' : 'System'}</div>
                <div class="ios-seg-opt ${isDark ? 'active' : ''}">简体中文</div>
                <div class="ios-seg-opt ${!isDark ? 'active' : ''}">English</div>
              </div>
              ${pin(3, 'App 内即时切换中英文，无需修改系统语言或重启，自动同步至手表', 'top:-2px; right:0;', true)}
            </div>

            <div class="ios-div"></div>

            <!-- Control Mode -->
            <div class="ios-field">
              <div class="ios-label">${isDark ? '默认操控模式' : 'Default Control Mode'}</div>
              <div class="ios-grid-2">
                <div class="ios-seg-opt active">${isDark ? '表冠精控' : 'Crown Precision'}</div>
                <div class="ios-seg-opt">${isDark ? '纯单手旋腕' : 'One-Handed Roll'}</div>
              </div>
            </div>
          </div>

          <!-- Tracks & Watch Records -->
          <div class="ios-tracks-head">${isDark ? '赛道与手表成绩' : 'Tracks & Watch Records'}</div>

          <div class="ios-card ios-track-row" style="position:relative;">
            <div class="ios-mini-box">${miniSvg(isDark, true)}</div>
            <div class="ios-track-meta">
              <div class="ios-track-name">${isDark ? '每日山道 #1215' : 'Daily Touge #1215'}</div>
              <div class="ios-track-tag w-mono">#1215</div>
            </div>
            <div class="ios-track-score">
              <b class="w-mono">14,820</b>
              <span>${isDark ? '最高分' : 'BEST'}</span>
            </div>
            ${pin(4, '从手表同步的赛道最高分与金色弯心胎痕缩略图', 'top:6px; right:6px;', true)}
          </div>

          <div class="ios-card ios-track-row">
            <div class="ios-mini-box">${miniSvg(isDark, true)}</div>
            <div class="ios-track-meta">
              <div class="ios-track-name"><i class="ios-stage-pill w-mono">S1</i>${isDark ? '宽道热身' : 'Warmup Flow'}</div>
              <div class="ios-track-tag w-mono">S1</div>
            </div>
            <div class="ios-track-score">
              <b class="w-mono">11,450</b>
              <span>${isDark ? '最高分' : 'BEST'}</span>
            </div>
          </div>

          <div class="ios-card ios-track-row">
            <div class="ios-mini-box">${miniSvg(isDark, false)}</div>
            <div class="ios-track-meta">
              <div class="ios-track-name"><i class="ios-stage-pill w-mono">S2</i>${isDark ? '经典山道' : 'Classic Touge'}</div>
              <div class="ios-track-tag w-mono">S2</div>
            </div>
            <div class="ios-track-score dim">
              <b class="w-mono">--</b>
              <span>${isDark ? '最高分' : 'BEST'}</span>
            </div>
          </div>
        </div>
      </div>
    `

    return window.BOARD.frame('phone', inner, { cls })
  }

  window.SCREENS['ios-dark'] = () => renderCompanion('dark')
  window.SCREENS['ios-light'] = () => renderCompanion('light')
})()
