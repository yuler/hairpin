// Apple Watch Remote Controller screens for 03-remote-control board
(function () {
  const { pin, watchNav, steerGauge, nitroGauge } = window.RC_HELPERS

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
            手表端单机赛道缩略
          </div>
        </div>
        <div class="w-btn">手表开跑</div>
        <div class="w-btn ghost" style="display:flex;align-items:center;justify-content:center;gap:5px">
          <span class="w-dot"></span>
          <span>遥控 iPhone</span>
          ${pin(1, '双向入口之一：手表首页新增「遥控 iPhone」入口；若 iPhone 已进入遥控发车页，手表前台自动弹出/切入遥控器', 'right:-4px;top:-6px', true)}
        </div>
      </div>
    </div>`

  window.SCREENS['watch-lobby'] = () => `
    <div class="w">
      <div class="w-pad">
        ${watchNav('<span class="w-glass-btn">‹</span>')}
        <div class="w-card" style="flex:1;align-items:center;justify-content:center;text-align:center;gap:6px">
          <span class="w-pill green"><span class="w-dot"></span>iPhone 已连接</span>
          <div style="font-size:12px;font-weight:800">每日山道 · 发车就绪</div>
          <div style="font-size:9.5px;color:#98989f;line-height:1.35">
            转向：表冠 / 旋腕<br/>按住屏幕：刹车起漂<br/>双击：氮气加速
          </div>
          ${pin(1, 'WatchConnectivity 双向握手完成后显示已连接，无需连同一 Wi-Fi，蓝牙直连即可', 'right:6px;top:6px', true)}
        </div>
        <div class="w-btn gold">开始发车</div>
      </div>
    </div>`

  window.SCREENS['watch-ready'] = () => `
    <div class="w">
      <div class="w-pad">
        ${watchNav('<span class="w-glass-btn">‹</span>')}
        <div style="flex:1;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:6px;text-align:center">
          <span class="w-pill cyan">遥控同步中</span>
          <div class="w-mono" style="font-size:44px;font-weight:900;color:#fbbf24;line-height:1">2</div>
          <div style="font-size:9.5px;color:#a1a1aa">保持手腕自然平放 · 锁定 (0,0)</div>
          ${pin(1, '3-2-1 倒计时与 iPhone 主屏同步，旋腕模式在此锁定当前姿态为零点', 'right:8px;top:38px', true)}
        </div>
        ${steerGauge(50, 32, 36)}
      </div>
    </div>`

  window.SCREENS['watch-run-drift'] = () => `
    <div class="w">
      <div class="w-pad">
        ${watchNav('<span class="w-glass-btn">⏸</span><span class="w-dot" style="margin-left:5px"></span>')}
        <div class="w-rc-pad">
          <span class="w-pill gold">甜点区 · x3</span>
          <div class="w-mono" style="font-size:20px;font-weight:900;color:#ffffff">18.4s</div>
          <div style="font-size:9px;color:#98989f">按住全屏刹车 · 双击氮气</div>
          ${pin(1, '极简 OLED 遥控仪表盘：保留自动油门，全屏均为盲按触控区，余光可辨状态', 'right:6px;top:6px', true)}
        </div>
        <div style="position:relative;display:flex;flex-direction:column;gap:4px">
          <div style="display:flex;justify-content:space-between;font-size:8.5px;font-weight:700">
            <span style="color:#38bdf8">NITRO 充能</span>
            <span class="w-mono" style="color:#fbbf24">78%</span>
          </div>
          ${nitroGauge(78, false)}
          ${steerGauge(72, 62, 22)}
          ${pin(2, '漂移（尤其甜点区）持续给氮气充能；底部刻度条实时回显转向角与 20°–55° 甜点区', 'left:4px;top:-8px', false)}
        </div>
      </div>
    </div>`

  window.SCREENS['watch-run-brake'] = () => `
    <div class="w">
      <div class="w-pad">
        ${watchNav('<span class="w-glass-btn">⏸</span><span class="w-dot" style="margin-left:5px"></span>')}
        <div class="w-rc-pad brake">
          <span class="w-pill red">BRAKE · 手刹起漂</span>
          <div style="font-size:16px;font-weight:900;color:#ff6961">按住中</div>
          <div style="font-size:9px;color:#fca5a5">松手立即回油抓地</div>
          ${pin(1, '按住超过 ~120ms 立即进入刹车/手刹状态，与连点两次触发氮气无手势冲突', 'right:6px;top:6px', true)}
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
        ${watchNav('<span class="w-glass-btn">⏸</span><span class="w-dot" style="margin-left:5px"></span>')}
        <div class="w-rc-pad nitro">
          <span class="w-pill cyan">NITRO BOOST · 1.5s</span>
          <div style="font-size:17px;font-weight:900;color:#e0f2fe">氮气冲刺!</div>
          <div style="font-size:9px;color:#7dd3fc">双击屏幕 / 捏指互点触发</div>
          ${pin(1, '满槽双击释放 1.5s 爆发加速，同步触发手表 Taptic Engine 重击反馈', 'right:6px;top:6px', true)}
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
        ${watchNav('<span class="w-nav-title">已暂停</span>')}
        <div style="flex:1"></div>
      </div>
      <div class="w-overlay">
        <div style="text-align:center;font-size:12px;font-weight:800">遥控已暂停</div>
        <div class="w-btn">继续</div>
        <div style="display:grid;grid-template-columns:1fr 1fr;gap:6px">
          <div class="w-btn ghost">重开 ↻</div>
          <div class="w-btn red">退出</div>
        </div>
      </div>
    </div>`

  window.SCREENS['watch-disconnected'] = () => `
    <div class="w">
      <div class="w-pad">
        ${watchNav('<span class="w-glass-btn">‹</span>')}
        <div class="w-card" style="flex:1;align-items:center;justify-content:center;text-align:center;gap:6px;border-color:rgba(255,69,58,0.45)">
          <span class="w-pill red"><span class="w-dot err"></span>连接中断</span>
          <div style="font-size:11px;font-weight:800">正在重连 iPhone…</div>
          <div style="font-size:9px;color:#98989f">iPhone 端已自动暂停保护</div>
        </div>
        <div class="w-btn ghost">退出遥控</div>
      </div>
    </div>`

  window.SCREENS['watch-result'] = () => `
    <div class="w">
      <div class="w-pad">
        ${watchNav('<span class="w-glass-btn">‹</span>')}
        <div class="w-card" style="flex:1;align-items:center;justify-content:center;text-align:center;gap:4px">
          <span class="w-pill gold">遥控新纪录!</span>
          <div class="w-mono" style="font-size:22px;font-weight:900;color:#fbbf24">18,640</div>
          <div style="font-size:9.5px;color:#98989f">MAX x5 · 氮气 2 次</div>
        </div>
        <div class="w-btn">再来一局</div>
        <div class="w-btn ghost">结束遥控</div>
      </div>
    </div>`
})()
