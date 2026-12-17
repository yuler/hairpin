// Row 03 (iPhone Touch Nitro), Row 04 (iPhone Tilt Nitro + Settings), Row 05 (Watch Standalone Nitro)
(function () {
  const {
    pin, ICONS, phoneFrame, landFrame, watchFrame,
    landTrackSvg, watchTrackSvg, landHud, bottomTouchDock, bottomTiltDock, touchZones,
  } = window.EN

  // --- Row 03: iPhone Touch Mode Nitro ---
  window.SCREENS['nitro-touch-charging'] = () => landFrame(`
    ${landTrackSvg({ carAngle: 22 })}
    ${landHud('touch', '', false)}
    ${touchZones('right')}
    ${bottomTouchDock(50, 'BRAKE', 'charging', 0.65, true)}
    ${pin(1, '充能中（65%）：底部中偏右 58×58pt 环形进度浮钮，金色弧线随漂移实时上涨，未满 100% 时暗态不可点。', 'left:572px;bottom:84px')}
    ${pin(2, '氮气左侧新增 50×50pt 刹车踏板钮：按住 = 刹车（红色发光 + 踏板下压 + 车尾刹车灯加亮 + 减速），松开即恢复；与氮气、转向热区互不冲突，可多指并发。', 'left:258px;bottom:84px')}
  `)

  window.SCREENS['nitro-touch-ready'] = () => landFrame(`
    ${landTrackSvg({ carAngle: 18 })}
    ${landHud('touch', '', false)}
    ${touchZones('left')}
    ${bottomTouchDock(28, 'SWEET 30°', 'ready', 1.0)}
    ${pin(1, '满能就绪（100%）：浮钮切换青色脉冲发光「⚡ NITRO」，支持多指并发——左手按住左转的同时，右手大拇指微往内伸即可直接点氮气！', 'left:572px;bottom:84px')}
    ${pin(2, '左右转向热区收窄为左下/右下紧凑拇指区（23% 宽 × 下半 50% 高，与虚线框 1:1 对齐），彻底避开底部 BRAKE / NITRO 浮钮并释放上方视野。', 'left:250px;bottom:78px')}
  `)

  window.SCREENS['nitro-touch-active'] = () => landFrame(`
    ${landTrackSvg({ carAngle: 8, boostActive: true, skid: '#38bdf8' })}
    ${landHud('touch', '', true)}
    ${touchZones('idle')}
    ${bottomTouchDock(52, '14°', 'active', 0.62)}
    ${pin(1, '喷射中（1.5s）：屏幕边缘青色速度线 + 尾焰 + 顶部 ⚡ BOOST 高亮，浮钮外环倒计时消耗。', 'left:572px;bottom:84px')}
  `)

  // --- Row 04: iPhone Tilt Mode Nitro & Settings ---
  window.SCREENS['nitro-tilt-ready'] = () => landFrame(`
    ${landTrackSvg({ carAngle: 20 })}
    ${landHud('tilt', '', false)}
    ${bottomTiltDock(14, 'SWEET 32°', 'ready', 1.0)}
    <div class="l-tag" style="right:24px;bottom:22px">点空白处 = 手刹</div>
    ${pin(1, '重力模式：58×58pt ⚡ NITRO 浮钮紧贴倾角表右侧，按钮热区从全屏手刹层抠出——点击氮气绝不再误触发手刹！', 'left:562px;bottom:84px')}
  `)

  window.SCREENS['nitro-tilt-active'] = () => landFrame(`
    ${landTrackSvg({ carAngle: 6, boostActive: true, skid: '#38bdf8' })}
    ${landHud('tilt', '', true)}
    ${bottomTiltDock(4, '10°', 'active', 0.58)}
    ${pin(1, '重力模式下同样触发速度线、CoreHaptics 强脉冲与顶部 ⚡ BOOST 状态。', 'left:562px;bottom:84px')}
  `)

  window.SCREENS['nitro-settings'] = () => phoneFrame(`
    <div class="p-navbar">
      <span class="lg-circle" aria-label="返回">${ICONS.back}</span>
      <div class="p-nav-center">设置</div>
      <span style="width:36px"></span>
    </div>
    <div class="p-body" style="gap:10px">
      <div class="p-card" style="gap:11px">
        <div style="font-size:13px;font-weight:800">手机操控</div>
        <div class="p-row">
          <div style="font-size:13px;font-weight:700">操控方式</div>
          <div class="p-seg">
            <span class="p-seg-item active">${ICONS.touch}触屏</span>
            <span class="p-seg-item">${ICONS.tilt}重力</span>
          </div>
        </div>
        <div class="p-div"></div>
        <div class="p-row" style="position:relative">
          <div style="display:flex;flex-direction:column;gap:2px">
            <div style="font-size:13px;font-weight:700">氮气满能自动释放</div>
            <div style="font-size:10.5px;color:var(--ph-dim)">攒满 100% 自动喷射，关闭则手动点 NITRO 钮</div>
          </div>
          <span class="p-toggle off"></span>
          ${pin(1, '新增偏好设置 autoTriggerNitro（默认关闭）：偏好纯手操直道喷射的老手可手动按浮钮；想省心的玩家一键开启满能自动释放，并同步至 Watch。', 'right:-4px;top:-10px', true)}
        </div>
        <div class="p-div"></div>
        <div class="p-row">
          <div style="font-size:13px;font-weight:700">触控区提示</div>
          <span class="p-toggle"></span>
        </div>
        <div class="p-div"></div>
        <div class="p-row">
          <div style="font-size:13px;font-weight:700">震动反馈</div>
          <span class="p-toggle"></span>
        </div>
      </div>
    </div>
  `)

  // --- Row 05: Apple Watch Standalone Nitro ---
  window.SCREENS['w-nitro-ready'] = () => watchFrame(`
    ${watchTrackSvg({})}
    <div class="w-top">
      <span style="color:#fff">16.2s</span>
      <span class="w-surf-tag boost">⚡ 100%</span>
    </div>
    <div class="w-bottom">
      <span class="w-nitro-pill">双击释放 ⚡ NITRO</span>
      <div class="w-steer-bar">
        <div class="w-sweet" style="left:14%;width:22%"></div>
        <div class="w-sweet" style="left:64%;width:22%"></div>
        <div class="w-thumb" style="left:68%"></div>
      </div>
    </div>
    ${pin(1, 'Watch 独立模式补齐氮气触发：满能时底部亮起「双击释放 ⚡ NITRO」，双击表盘即可喷射；若开启自动释放则满能自动喷射。', 'right:8px;bottom:40px', true)}
  `)

  window.SCREENS['w-nitro-active'] = () => watchFrame(`
    ${watchTrackSvg({ boostActive: true })}
    <div class="w-top">
      <span style="color:#38bdf8">17.1s</span>
      <span class="w-surf-tag boost">⚡ BOOST</span>
    </div>
    <div class="w-bottom">
      <div class="w-steer-bar" style="background:rgba(56,189,248,0.28)">
        <div class="w-thumb" style="left:52%;border-color:#38bdf8"></div>
      </div>
    </div>
  `)
})()
