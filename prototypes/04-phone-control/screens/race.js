// 03 · 横屏比赛页：触屏（引导 / 转向 / 甩尾 / 手刹）· 重力 · 手表遥控 —— 同一页面，仅输入源不同
(function () {
  const { pin, ICONS, landFrame, landTrackSvg, landHud, sourcePill, steerGauge, touchZones } = window.PC

  window.SCREENS['race-hint'] = () => landFrame(`
    ${landTrackSvg({ noSkid: true, carAngle: 0 })}
    ${landHud(sourcePill('touch'))}
    ${touchZones('hint')}
    <div class="l-tag cyan" style="left:110px;top:200px">按住 = 左转</div>
    <div class="l-tag cyan" style="right:96px;top:200px">按住 = 右转</div>
    <div class="l-tag" style="left:50%;transform:translateX(-50%);top:62px">双侧同时按 = 手刹 · 快速点一下 = 甩尾</div>
    ${pin(1, '首次进入（或开启「触控区提示」）时高亮两侧热区并标注手势，发车后 2 秒淡出；之后热区仅保留极淡虚线。', 'left:52px;top:64px')}
    ${pin(2, '左右热区各约 36% 宽，中间留空给视野；上方 HUD 区、底部 Home Indicator 区不响应，避免误触。', 'right:30px;top:64px', true)}
    ${steerGauge(50)}
  `)

  window.SCREENS['race-steer'] = () => landFrame(`
    ${landTrackSvg({ carAngle: 22 })}
    ${landHud(sourcePill('touch'))}
    ${touchZones('right')}
    ${steerGauge(74)}
    ${pin(1, '按住右侧 = 右转：按住越久转向越深（斜率 ≈ 表冠速率模式），松手后按阻尼自动回正——与表冠 Rate/阻尼回正同一套滤波，只是输入换成按压时长。', 'right:30px;top:64px', true)}
    ${pin(2, '底部转向条与手表一致：白点=当前转向，金色=20°–55° 侧滑甜点区。', 'left:50%;bottom:30px')}
  `)

  window.SCREENS['race-flick'] = () => landFrame(`
    ${landTrackSvg({ carAngle: 34 })}
    ${landHud(sourcePill('touch'))}
    ${touchZones('flick')}
    <div class="l-tag gold" style="right:150px;top:110px">甩尾起漂</div>
    ${steerGauge(80)}
    ${pin(1, '快速短按（< ~150ms）= flickImpulse 甩尾起漂；短按方向决定甩尾方向。阈值需真机调。', 'right:30px;top:64px', true)}
  `)

  window.SCREENS['race-brake'] = () => landFrame(`
    ${landTrackSvg({ carAngle: 42, skid: '#ff453a' })}
    ${landHud(sourcePill('touch'))}
    ${touchZones('both')}
    <div class="l-tag red" style="left:50%;transform:translateX(-50%);top:130px">手刹</div>
    ${steerGauge(60)}
    ${pin(1, '两侧同时按住 = 手刹（发卡弯工具），胎痕变红；松开一侧即恢复该侧转向。', 'left:50%;top:160px')}
  `)

  const tiltGauge = (deg) => {
    const a = (deg / 25) * 70
    return `
      <svg class="l-tilt" viewBox="0 0 170 64">
        <path d="M 15 60 A 70 70 0 0 1 155 60" fill="none" stroke="rgba(255,255,255,0.16)" stroke-width="6" stroke-linecap="round" />
        <path d="M 108 12 A 70 70 0 0 1 145 38" fill="none" stroke="rgba(251,191,36,0.5)" stroke-width="6" stroke-linecap="round" />
        <path d="M 62 12 A 70 70 0 0 0 25 38" fill="none" stroke="rgba(251,191,36,0.5)" stroke-width="6" stroke-linecap="round" />
        <g transform="translate(85,62) rotate(${a})">
          <line x1="0" y1="0" x2="0" y2="-58" stroke="#fff" stroke-width="2.5" stroke-linecap="round" />
          <circle cx="0" cy="-58" r="5" fill="#fff" stroke="#fbbf24" stroke-width="2" />
        </g>
        <text x="85" y="58" text-anchor="middle" fill="#fff" font-size="12" font-weight="800" font-family="ui-monospace">${deg > 0 ? '+' : ''}${deg}°</text>
      </svg>`
  }

  window.SCREENS['race-tilt'] = () => landFrame(`
    ${landTrackSvg({ carAngle: 20 })}
    ${landHud(sourcePill('tilt'))}
    ${tiltGauge(14)}
    <div class="l-tag" style="right:30px;bottom:30px">点屏任意处 = 手刹</div>
    ${pin(1, '重力模式沿用旋腕逻辑：开跑前自动校准 (0,0) 零点；±25° 满舵；快速晃动超过角速度阈值 = 甩尾起漂。横屏下取设备 pitch/roll 中「方向盘轴」那一个，其余轴禁用。', 'left:50%;bottom:96px')}
    ${pin(2, '无热区：整屏任意点按 = 手刹，不需要第二只手精确找位置。', 'right:30px;bottom:56px', true)}
  `)

  window.SCREENS['race-watch'] = () => landFrame(`
    ${landTrackSvg({ carAngle: 24 })}
    ${landHud(`<span class="lg-pill dark l-source">${ICONS.watch}Watch <span class="w-dot"></span></span>`)}
    ${steerGauge(70)}
    ${pin(1, '手表遥控也进这一页（替换 03 的竖屏主屏）：输入源=16 字节 RemoteControlPacket，触屏热区关闭，手机屏幕不响应转向。', 'right:30px;top:64px', true)}
    ${pin(2, '右上胶囊显示连接状态；断连走 04 断连保护浮层。', 'right:30px;top:50px', true)}
  `)
})()
