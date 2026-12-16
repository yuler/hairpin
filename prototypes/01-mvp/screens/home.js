// Row 01 · Watch 首页（每日山道）、第二页（设置与入口）、二级页（精选赛道 S1–S4）
window.SCREENS = window.SCREENS || {}

window.SCREENS['home'] = function () {
  const { pin, miniTrackSvg } = window.HP

  const inner = `
    <div class="w">
      <div class="w-watch-nav" style="position:relative;">
        <span class="w-nav-title">每日山道</span>
        <span class="w-nav-clock w-mono" aria-hidden="true">9:41</span>
        ${pin(1, 'watchOS 一级页顶栏：左上角原生标题与右侧 9:41 同高，正文省出一整行空间', 'top:2px; left:62px;')}
      </div>
      <div class="w-pad" style="gap:5px; padding-top:2px;">
        <div class="w-top">
          <span class="w-dim w-mono">#1215</span>
          <span class="w-mono w-gold">14,820</span>
        </div>
        <div class="w-track-box borderless">
          ${miniTrackSvg(true)}
          ${pin(2, '纯黑 OLED 无边框剪影 + 金色最佳胎痕，抬腕即玩不干扰', 'top:4px; left:4px;')}
        </div>
        <div class="w-btn cyan" style="padding:8px 10px;">
          拧表冠 / 点按发车
          ${pin(3, '主操作区前置，旋腕模式下抬腕点按即进 (0,0) 校准', 'top:5px; right:6px;', true)}
        </div>
        <div class="w-top" style="justify-content:center; gap:8px; padding-top:1px;">
          <span class="w-badge cyan">● 表冠精控</span>
          <span class="w-dim" style="font-size:9px;">切换旋腕 ↻</span>
        </div>
        <div class="w-page-dots" aria-hidden="true">
          <i class="on"></i><i></i>
        </div>
      </div>
    </div>
  `

  return window.BOARD.frame('watch', inner, { chrome: false })
}

window.SCREENS['watch-settings'] = function () {
  const { pin, globeIconSvg, crownIconSvg, wristRollIconSvg } = window.HP

  const inner = `
    <div class="w">
      <div class="w-watch-nav">
        <span class="w-nav-title">设置</span>
        <span class="w-nav-clock w-mono" aria-hidden="true">9:41</span>
      </div>
      <div class="w-pad" style="gap:5px; padding-top:2px;">
        <div class="w-top" style="justify-content:flex-end;">
          <span class="w-sync-pill"><i class="w-dot green"></i>已连接</span>
        </div>

        <!-- Compact single-line key/value rows + unified entry rows (Watch stays pure OLED dark) -->
        <div class="w-set-list">
          <div class="w-set-row" style="position:relative;">
            <span class="w-set-key">语言</span>
            <div class="w-set-seg" aria-label="Language">
              <span class="w-set-ico">${globeIconSvg()}</span>
              <span class="w-set-ico active w-flag">🇨🇳</span>
              <span class="w-set-ico w-flag">🇺🇸</span>
            </div>
            ${pin(1, 'Watch 固定纯黑 OLED（去掉主题项），语言与操控保持单行左文字 + 右图标分段', 'top:-6px; right:-2px;', true)}
          </div>

          <div class="w-set-row" style="position:relative;">
            <span class="w-set-key">操控</span>
            <div class="w-set-seg" aria-label="Control Mode">
              <span class="w-set-ico active">${crownIconSvg()}</span>
              <span class="w-set-ico">${wristRollIconSvg()}</span>
            </div>
            ${pin(2, '表冠沿用 iOS digitalcrown.arrow.clockwise，旋腕统一为「微倾斜表盘 + 两侧弧形摆动箭头」', 'top:-6px; right:-2px;', true)}
          </div>

          <!-- Guide & Calibration unified with settings item style + current sensitivity readout -->
          <div class="w-entry-btn" style="position:relative;">
            <span class="w-entry-left">
              <svg class="cyan" viewBox="0 0 24 24" aria-hidden="true"><circle cx="12" cy="12" r="8"/><path d="M12 2v4M12 18v4M2 12h4M18 12h4"/></svg>
              引导与校准
            </span>
            <span class="w-entry-right w-mono">1.0x ›</span>
            ${pin(3, '右侧回显当前灵敏度（表冠 1.0x / 旋腕 ±25°），点开直达实操校准与灵敏度页', 'top:-6px; right:-2px;', true)}
          </div>

          <!-- Curated stages entry placed directly below Guide -->
          <div class="w-entry-btn" style="position:relative;">
            <span class="w-entry-left">
              <svg class="gold" viewBox="0 0 24 24" aria-hidden="true"><path d="M4 15s1-1 4-1 5 2 8 2 4-1 4-1V3s-1 1-4 1-5-2-8-2-4 1-4 1z"/><line x1="4" y1="22" x2="4" y2="15"/></svg>
              精选赛道
            </span>
            <span class="w-entry-right w-mono">4 ›</span>
            ${pin(4, '引导下方放「精选赛道 (4)」入口，点开进入 S1–S4（默认 Grid 缩略图，可切 List）', 'bottom:-6px; right:-2px;', true)}
          </div>
        </div>

        <div class="w-page-dots" aria-hidden="true" style="margin-top:auto;">
          <i></i><i class="on"></i>
        </div>
      </div>
    </div>
  `

  return window.BOARD.frame('watch', inner, { chrome: false })
}

const CURATED_STAGES = [
  { tag: 'S1', name: '宽道热身', score: '11,450', hasScore: true },
  { tag: 'S2', name: '经典山道', score: '--', hasScore: false },
  { tag: 'S3', name: '发卡连击', score: '--', hasScore: false },
  { tag: 'S4', name: '窄道峡谷', score: '--', hasScore: false },
]

window.SCREENS['watch-stages-grid'] = function () {
  const { pin, miniStageSvg } = window.HP

  const inner = `
    <div class="w">
      <!-- watchOS 26 Liquid Glass back button aligned with top-right 9:41 clock -->
      <div class="w-watch-nav" style="position:relative;">
        <span class="w-glass-back" aria-label="返回">
          <svg viewBox="0 0 24 24"><path d="m15 18-6-6 6-6"/></svg>
        </span>
        <span class="w-nav-clock w-mono" aria-hidden="true">9:41</span>
        ${pin(1, 'watchOS 26 液态玻璃圆形返回按钮，位于左上角与右侧 9:41 系统时间同高', 'top:2px; left:28px;')}
      </div>
      <div class="w-pad" style="gap:5px; padding-top:3px;">
        <div class="w-top" style="position:relative;">
          <span style="font-size:11px; font-weight:800; color:#fff;">精选赛道</span>
          <span class="w-glass-pill" title="切换列表视图" aria-label="Switch to List">
            <svg viewBox="0 0 24 24"><path d="M8 6h13M8 12h13M8 18h13M3 6h.01M3 12h.01M3 18h.01"/></svg>
          </span>
          ${pin(2, '默认 2×2 Grid 网格：每格带线路缩略图 + S1–S4 徽章 + 最高分，右侧液态玻璃按钮切换 List', 'top:-4px; right:-2px;', true)}
        </div>

        <div class="w-stage-grid">
          ${CURATED_STAGES.map((st, idx) => `
            <div class="w-stage-card${idx === 0 ? ' highlight' : ''}">
              <div class="w-stage-card-top">
                <span class="w-stage-tag w-mono">${st.tag}</span>
                <span class="w-stage-score w-mono${st.hasScore ? '' : ' dim'}">${st.score}</span>
              </div>
              <div class="w-stage-thumb">${miniStageSvg(st.tag, st.hasScore)}</div>
              <div class="w-stage-card-name">${st.name}</div>
            </div>
          `).join('')}
        </div>
      </div>
    </div>
  `

  return window.BOARD.frame('watch', inner, { chrome: false })
}

window.SCREENS['watch-stages-list'] = function () {
  const { pin } = window.HP

  const inner = `
    <div class="w">
      <!-- watchOS 26 Liquid Glass back button aligned with top-right 9:41 clock -->
      <div class="w-watch-nav">
        <span class="w-glass-back" aria-label="返回">
          <svg viewBox="0 0 24 24"><path d="m15 18-6-6 6-6"/></svg>
        </span>
        <span class="w-nav-clock w-mono" aria-hidden="true">9:41</span>
      </div>
      <div class="w-pad" style="gap:5px; padding-top:3px;">
        <div class="w-top" style="position:relative;">
          <span style="font-size:11px; font-weight:800; color:#fff;">精选赛道</span>
          <span class="w-glass-pill" title="切换网格视图" aria-label="Switch to Grid">
            <svg viewBox="0 0 24 24"><rect x="3" y="3" width="7" height="7" rx="1.5"/><rect x="14" y="3" width="7" height="7" rx="1.5"/><rect x="3" y="14" width="7" height="7" rx="1.5"/><rect x="14" y="14" width="7" height="7" rx="1.5"/></svg>
          </span>
          ${pin(1, 'List 列表模式：紧凑单行展示 S1–S4 与最高分，点选即发车，右侧液态玻璃按钮切回 Grid', 'top:-4px; right:-2px;', true)}
        </div>

        <div class="w-stage-list">
          ${CURATED_STAGES.map((st, idx) => `
            <div class="w-stage-row${idx === 0 ? ' highlight' : ''}">
              <span class="w-stage-tag w-mono">${st.tag}</span>
              <span class="w-stage-name">${st.name}</span>
              <span class="w-stage-score w-mono${st.hasScore ? '' : ' dim'}">${st.score}</span>
              <span class="w-stage-chev">›</span>
            </div>
          `).join('')}
        </div>
      </div>
    </div>
  `

  return window.BOARD.frame('watch', inner, { chrome: false })
}
