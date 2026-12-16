// Row 05 · 30 秒结算（左上角液态玻璃返回 + 宽敞底部重开与切模式按钮）
window.SCREENS = window.SCREENS || {}

window.SCREENS['result'] = function () {
  const { pin, miniTrackSvg } = window.HP

  const inner = `
    <div class="w">
      <div class="w-watch-nav" style="position:relative;">
        <span class="w-glass-back" aria-label="返回">
          <svg viewBox="0 0 24 24"><path d="m15 18-6-6 6-6"/></svg>
        </span>
        <span class="w-nav-clock w-mono" aria-hidden="true">9:41</span>
        ${pin(1, '左上角液态玻璃返回按钮回到来源页（每日山道 / 精选赛道），解放底部按钮区', 'top:2px; left:28px;')}
      </div>
      <div class="w-pad" style="gap:5px; padding-top:2px;">
        <div class="w-top">
          <span class="w-badge gold">NEW BEST</span>
          <span class="w-mono w-dim">#1215</span>
        </div>
        <div class="w-result-score w-mono" style="font-size:21px;">16,240</div>
        <div class="w-track-box" style="flex:0 0 42px;">
          ${miniTrackSvg(true)}
          ${pin(2, '本局胎痕路线缩略图，金色段标出贴弯心高光', 'top:4px; left:5px;')}
        </div>
        <div class="w-stat-grid">
          <div class="w-stat"><b class="w-gold w-mono">x5</b><span>最高连击</span></div>
          <div class="w-stat"><b class="w-mono">48°</b><span>最大侧滑</span></div>
          <div class="w-stat"><b class="w-cyan w-mono">7</b><span>贴弯心</span></div>
        </div>
        <div class="w-btn-row" style="margin-top:auto;">
          <div class="w-btn">再来一局</div>
          <div class="w-btn ghost" style="padding:7px 9px;">↻</div>
          ${pin(3, '1 秒速启重开 + 右侧快速切换表冠/旋腕模式', 'top:-10px; right:4px;', true)}
        </div>
      </div>
    </div>
  `

  return window.BOARD.frame('watch', inner, { chrome: false })
}
