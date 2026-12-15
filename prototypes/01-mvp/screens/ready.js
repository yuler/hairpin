// Row 02 · 起跑与校准（双状态：02a 表冠发车 | 02b 旋腕 (0,0) 校准）
window.SCREENS = window.SCREENS || {}

window.SCREENS['ready-crown'] = function () {
  const { pin } = window.HP

  return `
    <div class="w">
      <div class="hud-bar-top">
        <span class="w-cyan">表冠精控</span>
        <span class="w-mono w-dim">30.0s</span>
      </div>
      <div class="w-center">
        <div class="w-big-num w-mono w-gold" style="margin:2px 0;">3</div>
        <div class="w-crown-hint">
          ↕ 轻拧转向 · 松手回正
          ${pin(1, '关闭系统棘轮咔哒声，采用阻尼自动回正避免迷失方向', 'top:-10px; right:-6px;', true)}
        </div>
        <div class="w-sub" style="margin-top:4px;">全局自动油门 · 急拧起漂<br/>轻点屏幕拉手刹</div>
      </div>
    </div>
  `
}

window.SCREENS['ready-roll'] = function () {
  const { pin } = window.HP

  return `
    <div class="w">
      <div class="hud-bar-top">
        <span class="w-gold">纯单手旋腕</span>
        <span class="w-mono w-dim">±25°</span>
      </div>
      <div class="w-center">
        <div class="w-big-num w-mono w-green" style="font-size:32px; margin:2px 0;">(0, 0)</div>
        <div class="w-sub">保持舒适握姿 · 自动零点校准</div>
        <div class="w-cal-bar">
          <div class="w-cal-zone"></div>
          <div class="w-cal-dot"></div>
          ${pin(1, '每局起跑采集当前姿态为零点，满舵限制在 ±25° 防息屏与手酸', 'top:-10px; right:-8px;', true)}
        </div>
        <div class="w-cal-ticks w-mono">
          <span>-25°</span>
          <span class="w-green">已锁定</span>
          <span>+25°</span>
        </div>
        <div class="w-sub">全局自动油门 · 甩腕自动起漂</div>
      </div>
    </div>
  `
}
