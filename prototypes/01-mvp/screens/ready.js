// Row 02 · 起跑与校准（双状态：02a 表冠发车 | 02b 旋腕 (0,0) 校准，均支持灵敏度 DPI Progress 调节）
window.SCREENS = window.SCREENS || {}

window.SCREENS['ready-crown'] = function () {
  const { pin } = window.HP

  return `
    <div class="w">
      <div class="hud-bar-top">
        <span class="w-cyan">表冠精控</span>
        <span class="w-mono w-dim">30.0s</span>
      </div>
      <div class="w-center" style="gap:4px; padding:6px 12px 8px;">
        <div class="w-big-num w-mono w-gold" style="font-size:34px;">3</div>
        <div class="w-crown-hint">
          ↕ 轻拧转向 · 松手回正
          ${pin(1, '关闭系统棘轮咔哒声，采用阻尼自动回正避免迷失方向', 'top:-8px; right:-6px;', true)}
        </div>
        <div class="w-sub" style="font-size:8.5px;">自动油门 · 轻点拉手刹</div>

        <!-- Steering sensitivity (DPI) progress control -->
        <div class="w-dpi-box" style="position:relative;">
          <div class="w-dpi-head">
            <span>转向灵敏度</span>
            <span class="w-mono w-cyan">1.0x</span>
          </div>
          <div class="w-dpi-ctrl">
            <span class="w-dpi-btn">−</span>
            <div class="w-dpi-track">
              <div class="w-dpi-fill cyan" style="width:55%;"></div>
            </div>
            <span class="w-dpi-btn">+</span>
          </div>
          ${pin(2, '类鼠标 DPI 灵敏度进度条（0.6x–1.6x）：点按 −/+ 实时调节并延后倒计时，值持久化同步 iPhone', 'top:-8px; right:-4px;', true)}
        </div>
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
      <div class="w-center" style="gap:4px; padding:5px 12px 8px;">
        <div class="w-big-num w-mono w-green" style="font-size:26px;">(0, 0)</div>
        <div class="w-sub" style="font-size:8.5px;">保持舒适握姿 · 自动零点锁定</div>
        <div class="w-cal-bar" style="height:14px; margin-top:0;">
          <div class="w-cal-zone"></div>
          <div class="w-cal-dot"></div>
          ${pin(1, '每局起跑采集当前姿态为零点，默认 ±25° 满舵防息屏与手酸', 'top:-8px; right:-8px;', true)}
        </div>
        <div class="w-cal-ticks w-mono">
          <span>-25°</span>
          <span class="w-green">已锁定</span>
          <span>+25°</span>
        </div>

        <!-- Roll sensitivity (full-lock angle) progress control -->
        <div class="w-dpi-box" style="position:relative;">
          <div class="w-dpi-head">
            <span>旋腕灵敏度</span>
            <span class="w-mono w-gold">±25°</span>
          </div>
          <div class="w-dpi-ctrl">
            <span class="w-dpi-btn">−</span>
            <div class="w-dpi-track">
              <div class="w-dpi-fill gold" style="width:60%;"></div>
            </div>
            <span class="w-dpi-btn">+</span>
          </div>
          ${pin(2, '旋腕 DPI 进度条（±35° 稳重 ～ ±18° 灵敏）：点按 −/+ 调整满舵角并延后发车，值持久化同步 iPhone', 'top:-8px; right:-4px;', true)}
        </div>
      </div>
    </div>
  `
}
