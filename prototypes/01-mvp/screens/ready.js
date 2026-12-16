// Row 03 · 起跑发车（已将灵敏度调节迁入「引导与校准」，发车页专注 3-2-1 倒计时与 (0,0) 锁定）
window.SCREENS = window.SCREENS || {}

window.SCREENS['ready-crown'] = function () {
  const { pin } = window.HP

  const inner = `
    <div class="w">
      <div class="w-watch-nav" style="position:relative;">
        <span class="w-glass-back" aria-label="返回">
          <svg viewBox="0 0 24 24"><path d="m15 18-6-6 6-6"/></svg>
        </span>
        <span class="w-nav-clock w-mono" aria-hidden="true">9:41</span>
        ${pin(1, '左上角液态玻璃返回按钮与 9:41 同高，发车倒计时中可随时取消返回', 'top:2px; left:28px;')}
      </div>
      <div class="hud-bar-top">
        <span class="w-cyan">表冠精控</span>
        <span class="w-mono w-dim">30.0s</span>
      </div>
      <div class="w-center" style="gap:7px; padding:10px 12px 14px;">
        <div class="w-big-num w-mono w-gold" style="font-size:46px;">3</div>
        <div class="w-crown-hint">
          ↕ 轻拧转向 · 松手回正
          ${pin(2, '关闭系统棘轮咔哒声，采用阻尼自动回正；轻点屏幕可立即发车', 'top:-8px; right:-6px;', true)}
        </div>
        <div class="w-sub" style="font-size:9px;">自动油门 · 轻点拉手刹</div>
      </div>
    </div>
  `

  return window.BOARD.frame('watch', inner, { chrome: false })
}

window.SCREENS['ready-roll'] = function () {
  const { pin } = window.HP

  const inner = `
    <div class="w">
      <div class="w-watch-nav">
        <span class="w-glass-back" aria-label="返回">
          <svg viewBox="0 0 24 24"><path d="m15 18-6-6 6-6"/></svg>
        </span>
        <span class="w-nav-clock w-mono" aria-hidden="true">9:41</span>
      </div>
      <div class="hud-bar-top">
        <span class="w-gold">纯单手旋腕</span>
        <span class="w-mono w-dim">±25°</span>
      </div>
      <div class="w-center" style="gap:7px; padding:10px 12px 14px;">
        <div class="w-big-num w-mono w-green" style="font-size:32px;">(0, 0)</div>
        <div class="w-sub" style="font-size:9px;">保持舒适握姿 · 自动零点锁定</div>
        <div class="w-cal-bar" style="height:16px; margin-top:2px;">
          <div class="w-cal-zone"></div>
          <div class="w-cal-dot"></div>
          ${pin(1, '每局起跑仅采集当前姿态为零点，灵敏度已在「引导与校准」中设定并持久化', 'top:-8px; right:-8px;', true)}
        </div>
        <div class="w-cal-ticks w-mono">
          <span>-25°</span>
          <span class="w-green">已锁定</span>
          <span>+25°</span>
        </div>
      </div>
    </div>
  `

  return window.BOARD.frame('watch', inner, { chrome: false })
}
