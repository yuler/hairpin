// Apple Watch Remote Controller screens for 03-remote-control v2
(function () {
  const { pin, ICONS, watchNav, steerGauge, nitroGauge } = window.RC_HELPERS

  window.SCREENS['watch-entry'] = () => `
    <div class="w">
      <div class="w-pad">
        ${watchNav('<span class="w-nav-title">每日山道</span>')}
        <div class="w-card" style="flex:1;justify-content:center;gap:6px">
          <div style="display:flex;align-items:center;justify-content:space-between;font-size:9px">
            <span class="w-mono" style="color:#8e8e93">#20261216</span>
            <span class="w-mono" style="color:#fbbf24;font-weight:700">12,480</span>
          </div>
          <div style="flex:1;display:flex;align-items:center;justify-content:center;font-size:10px;color:#8e8e93">
            手表单机赛道缩略
          </div>
        </div>
        <div style="position:relative;display:flex;gap:6px;align-items:center">
          <div class="w-btn" style="flex:1">开跑</div>
          <span class="lg-circle dark" style="width:32px;height:32px;color:#30d158;border-color:#30d158;background:rgba(255,255,255,0.06)">${ICONS.remote}</span>
          ${pin(1, '纯透明液态玻璃 + 绿色描边线框图标：一键切入 iPhone 遥控模式，修复连续多次点击拉起', 'right:-4px;top:-6px', true)}
        </div>
      </div>
    </div>`

  window.SCREENS['watch-settings'] = () => `
    <div class="w">
      <div class="w-pad">
        ${watchNav('<span class="w-nav-title">设置</span>', '14:48')}
        <div class="w-card" style="gap:7px">
          <div style="display:flex;justify-content:space-between;align-items:center;font-size:9.5px">
            <span style="color:#e4e4e7;font-weight:700">语言</span>
            <span class="w-pill cyan">🇨🇳 中文</span>
          </div>
          <div style="display:flex;justify-content:space-between;align-items:center;font-size:9.5px">
            <span style="color:#e4e4e7;font-weight:700">默认操控</span>
            <span style="display:inline-flex;align-items:center;gap:6px">
              <span style="color:#38bdf8;display:inline-flex">${ICONS.crown}</span>
              <span style="color:#a1a1aa;display:inline-flex">${ICONS.wrist}</span>
            </span>
          </div>
          <div style="display:flex;justify-content:space-between;align-items:center;font-size:9.5px">
            <span style="color:#e4e4e7;font-weight:700">引导与校准</span>
            <span class="w-mono" style="color:#98989f">1.0x ›</span>
          </div>
          <div style="display:flex;justify-content:space-between;align-items:center;font-size:9.5px">
            <span style="color:#e4e4e7;font-weight:700">精选赛道</span>
            <span class="w-mono" style="color:#98989f">4 ›</span>
          </div>
          ${pin(1, '「设置」与右侧 14:48 同高对齐；顶部去掉连接胶囊消除留白；旋腕图标视觉放大至与表冠等大', 'right:6px;top:4px', true)}
        </div>
        <div style="position:relative;display:flex;justify-content:center;padding-top:2px">
          <span class="w-pill green"><span class="w-dot"></span>已连手机</span>
          ${pin(2, '「● 已连手机」移至设置页最底部作为轻量页脚状态行', 'right:6px;top:-4px', true)}
        </div>
      </div>
    </div>`

  window.SCREENS['watch-lobby'] = () => `
    <div class="w">
      <div class="w-pad">
        ${watchNav(`<span class="lg-circle dark sm">${ICONS.back}</span>`)}
        <div class="w-card" style="flex:1;align-items:center;justify-content:center;text-align:center;gap:6px">
          <span class="w-pill green"><span class="w-dot"></span>iPhone 已连接</span>
          <div style="font-size:12px;font-weight:800">遥控就绪</div>
          <div style="font-size:9.5px;color:#98989f;line-height:1.35">
            按住屏幕刹车<br/>双击释放氮气
          </div>
        </div>
        <div class="w-btn gold">开始发车</div>
      </div>
    </div>`

  window.SCREENS['watch-ready'] = () => `
    <div class="w">
      <div class="w-pad">
        ${watchNav(`<span class="lg-circle dark sm">${ICONS.back}</span>`)}
        <div style="flex:1;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:6px;text-align:center">
          <span class="w-pill cyan">同步中</span>
          <div class="w-mono" style="font-size:44px;font-weight:900;color:#fbbf24;line-height:1">2</div>
          <div style="font-size:9.5px;color:#a1a1aa">锁定 (0,0) 零点</div>
        </div>
        ${steerGauge(50, 32, 36)}
      </div>
    </div>`

  window.SCREENS['watch-run-drift'] = () => `
    <div class="w">
      <div class="w-pad">
        ${watchNav(`<span class="lg-circle dark sm">${ICONS.pause}</span><span class="w-dot"></span>`)}
        <div class="w-rc-pad">
          <span class="w-pill gold">SWEET · x3</span>
          <div class="w-mono" style="font-size:20px;font-weight:900;color:#ffffff">18.4s</div>
          <div style="font-size:9px;color:#98989f">按住刹车 · 双击氮气</div>
        </div>
        <div style="display:flex;flex-direction:column;gap:4px">
          <div style="display:flex;justify-content:space-between;font-size:8.5px;font-weight:700">
            <span style="color:#38bdf8">⚡ NITRO</span>
            <span class="w-mono" style="color:#fbbf24">78%</span>
          </div>
          ${nitroGauge(78, false)}
          ${steerGauge(72, 62, 22)}
        </div>
      </div>
    </div>`

  window.SCREENS['watch-run-brake'] = () => `
    <div class="w">
      <div class="w-pad">
        ${watchNav(`<span class="lg-circle dark sm">${ICONS.pause}</span><span class="w-dot"></span>`)}
        <div class="w-rc-pad brake">
          <span class="w-pill red">BRAKE</span>
          <div style="font-size:16px;font-weight:900;color:#ff6961">手刹起漂</div>
        </div>
        <div style="display:flex;flex-direction:column;gap:4px">
          ${nitroGauge(96, false)}
          ${steerGauge(82, 62, 22)}
        </div>
      </div>
    </div>`

  window.SCREENS['watch-run-nitro'] = () => `
    <div class="w">
      <div class="w-pad">
        ${watchNav(`<span class="lg-circle dark sm">${ICONS.pause}</span><span class="w-dot"></span>`)}
        <div class="w-rc-pad nitro">
          <span class="w-pill cyan">⚡ BOOST</span>
          <div style="font-size:17px;font-weight:900;color:#e0f2fe">氮气冲刺</div>
        </div>
        <div style="display:flex;flex-direction:column;gap:4px">
          ${nitroGauge(62, true)}
          ${steerGauge(52, 32, 36)}
        </div>
      </div>
    </div>`

  window.SCREENS['watch-paused'] = () => `
    <div class="w">
      <div class="w-pad">
        ${watchNav(`<span class="lg-circle dark sm">${ICONS.pause}</span>`)}
      </div>
      <div class="w-overlay">
        <div style="font-size:12px;font-weight:800">已暂停</div>
        <div style="position:relative;display:flex;flex-direction:column;align-items:center;gap:10px">
          <span class="lg-action-btn primary" aria-label="继续">${ICONS.play}</span>
          <div style="display:flex;gap:16px">
            <span class="lg-action-btn" aria-label="重开">${ICONS.restart}</span>
            <span class="lg-action-btn danger" aria-label="退出">${ICONS.close}</span>
          </div>
          ${pin(1, '纯透明液态玻璃 + 彩色 Outline 描边线框（金色 ▶ / 白色 ↻ / 红色 ✕），无实心填充底色', 'right:-18px;top:-6px', true)}
        </div>
      </div>
    </div>`

  window.SCREENS['watch-disconnected'] = () => `
    <div class="w">
      <div class="w-pad">
        ${watchNav(`<span class="lg-circle dark sm">${ICONS.back}</span>`)}
      </div>
      <div class="w-overlay">
        <div style="color:#ff6961;width:28px;height:28px">${ICONS.watchOff}</div>
        <div style="font-size:11px;font-weight:800;color:#ff6961">重连中…</div>
        <div style="position:relative;display:flex;gap:16px;margin-top:4px">
          <span class="lg-action-btn" aria-label="重试">${ICONS.restart}</span>
          <span class="lg-action-btn danger" aria-label="退出">${ICONS.close}</span>
          ${pin(1, '断连浮层精简至「断连图标 + 1 行状态」+ 液态玻璃纯图标按钮', 'right:-16px;top:-6px', true)}
        </div>
      </div>
    </div>`

  window.SCREENS['watch-result'] = () => `
    <div class="w">
      <div class="w-pad">
        ${watchNav(`<span class="lg-circle dark sm">${ICONS.back}</span>`)}
        <div class="w-card" style="flex:1;align-items:center;justify-content:center;text-align:center;gap:4px">
          <span class="w-pill gold">遥控新纪录</span>
          <div class="w-mono" style="font-size:22px;font-weight:900;color:#fbbf24">18,640</div>
          <div style="font-size:9.5px;color:#98989f">MAX x5 · ⚡ 2</div>
        </div>
        <div class="w-btn">再来一局</div>
      </div>
    </div>`
})()
