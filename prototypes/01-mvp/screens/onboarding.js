// Row 02 · 引导与校准（首次 1/2 选模式 → 2/2 实操测试与灵敏度调节；从设置页进入直达 2/2）
window.SCREENS = window.SCREENS || {}

window.SCREENS['onboarding-mode'] = function () {
  const { pin } = window.HP

  const inner = `
    <div class="w">
      <div class="w-watch-nav" style="position:relative;">
        <span class="w-nav-step w-mono">1/2</span>
        <span class="w-nav-clock w-mono" aria-hidden="true">9:41</span>
        ${pin(1, '首次启动走 1/2 选模式 → 2/2 校准与灵敏度；左上角与 9:41 同高展示步骤指示', 'top:2px; left:28px;')}
      </div>
      <div class="w-pad" style="gap:5px; padding-top:2px;">
        <div class="w-top">
          <span style="font-size:11px; font-weight:800; color:#fff;">选择操控方式</span>
          <span class="w-dim" style="font-size:9px;">跳过</span>
        </div>

        <div class="w-ob-card active-cyan">
          <div class="w-ob-card-head">
            <span class="w-cyan">表冠精控</span>
            <span class="w-cyan">✓</span>
          </div>
          <div class="w-ob-card-sub">拧表冠精准转向，松手自动回正</div>
        </div>

        <div class="w-ob-card">
          <div class="w-ob-card-head">
            <span style="color:#fff;">纯单手旋腕</span>
          </div>
          <div class="w-ob-card-sub">单手微转手腕即可起漂贴弯</div>
        </div>

        <div class="w-btn cyan" style="margin-top:auto; padding:7px 10px;">下一步</div>
      </div>
    </div>
  `

  return window.BOARD.frame('watch', inner, { chrome: false })
}

window.SCREENS['onboarding-crown'] = function () {
  const { pin } = window.HP

  const inner = `
    <div class="w">
      <div class="w-watch-nav" style="position:relative;">
        <span class="w-glass-back" aria-label="返回">
          <svg viewBox="0 0 24 24"><path d="m15 18-6-6 6-6"/></svg>
        </span>
        <span class="w-nav-clock w-mono" aria-hidden="true">9:41</span>
        ${pin(1, '从设置页进入直达此实操页，左上角液态玻璃返回按钮与 9:41 同高', 'top:2px; left:28px;')}
      </div>
      <div class="w-pad" style="gap:5px; padding-top:2px;">
        <div class="w-top">
          <span class="w-cyan" style="font-size:10px; font-weight:800;">表冠精控</span>
          <span class="w-dim" style="font-size:8.5px;">切旋腕 ↻</span>
        </div>

        <div class="w-ob-gauge" style="position:relative;">
          <div class="steer-track" style="height:7px;">
            <div class="steer-sweet"></div>
            <div class="steer-thumb" style="left:68%;"></div>
          </div>
          <div class="w-ob-ticks w-mono"><span>L</span><span>C</span><span>R</span></div>
          <div class="w-ob-checks">
            <span class="w-ob-check ok"><i></i>L</span>
            <span class="w-ob-check ok"><i></i>R</span>
            <span class="w-ob-check"><i></i>甩尾</span>
          </div>
          ${pin(2, '实时转向刻度条：拧表冠立即看到手感与甜点区反馈，边调灵敏度边试手感', 'top:-6px; right:-2px;', true)}
        </div>

        <div class="w-dpi-box" style="position:relative; margin-top:2px;">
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
          ${pin(3, '从起跑倒计时页迁入此处：从容调节 DPI（0.6x–1.6x），持久化并同步 iPhone', 'top:-8px; right:-2px;', true)}
        </div>

        <div class="w-btn" style="margin-top:auto; padding:6px 10px;">完成</div>
      </div>
    </div>
  `

  return window.BOARD.frame('watch', inner, { chrome: false })
}

window.SCREENS['onboarding-roll'] = function () {
  const { pin } = window.HP

  const inner = `
    <div class="w">
      <div class="w-watch-nav">
        <span class="w-glass-back" aria-label="返回">
          <svg viewBox="0 0 24 24"><path d="m15 18-6-6 6-6"/></svg>
        </span>
        <span class="w-nav-clock w-mono" aria-hidden="true">9:41</span>
      </div>
      <div class="w-pad" style="gap:5px; padding-top:2px;">
        <div class="w-top">
          <span class="w-gold" style="font-size:10px; font-weight:800;">纯单手旋腕</span>
          <span class="w-dim" style="font-size:8.5px;">切表冠 ↻</span>
        </div>

        <div class="w-ob-gauge">
          <div class="steer-track" style="height:7px;">
            <div class="steer-sweet"></div>
            <div class="steer-thumb" style="left:36%;"></div>
          </div>
          <div class="w-ob-ticks w-mono"><span>-25°</span><span>0°</span><span>+25°</span></div>
          <div class="w-ob-checks">
            <span class="w-ob-check ok"><i></i>L</span>
            <span class="w-ob-check ok"><i></i>R</span>
            <span class="w-ob-check ok"><i></i>甩尾</span>
          </div>
        </div>

        <div class="w-dpi-box" style="position:relative; margin-top:2px;">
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
          ${pin(1, '调整满舵角（±33° 稳重 ～ ±18° 灵敏）立即生效，刻度标签同步更新', 'top:-8px; right:-2px;', true)}
        </div>

        <div class="w-btn-row" style="margin-top:auto;">
          <div class="w-btn ghost" style="padding:6px 9px;">↺</div>
          <div class="w-btn" style="padding:6px 10px;">完成</div>
          ${pin(2, '左侧 ↺ 重新采集舒适握姿 (0,0) 零点', 'top:-8px; left:2px;')}
        </div>
      </div>
    </div>
  `

  return window.BOARD.frame('watch', inner, { chrome: false })
}
