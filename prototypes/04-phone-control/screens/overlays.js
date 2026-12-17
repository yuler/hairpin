// 04 · 横屏倒计时 / 重力校准 · 05 · 暂停 / 结算
(function () {
  const { pin, ICONS, landFrame, landTrackSvg, sourcePill } = window.PC

  const backBar = (right) => `
    <div class="l-hud">
      <span class="lg-circle dark" aria-label="返回">${ICONS.back}</span>
      <span></span>
      ${right}
    </div>`

  window.SCREENS['ready-touch'] = () => landFrame(`
    ${landTrackSvg({ noSkid: true, carAngle: 0 })}
    ${backBar(sourcePill('touch'))}
    <div class="l-overlay" style="background:rgba(0,0,0,0.35);backdrop-filter:none">
      <div class="l-col"><div class="l-big p-mono">2</div><div class="l-dim">准备发车</div></div>
    </div>
    ${pin(1, '点「手机开跑」后强制旋转为横屏（仅比赛页横屏，App 外壳页保持竖屏）；倒计时期间即可按热区预打方向。', 'left:52px;top:56px')}
  `)

  window.SCREENS['ready-tilt'] = () => landFrame(`
    ${landTrackSvg({ noSkid: true, carAngle: 0 })}
    ${backBar(sourcePill('tilt'))}
    <div class="l-overlay" style="background:rgba(0,0,0,0.5)">
      <div class="l-col">
        <span class="lg-circle dark" style="width:52px;height:52px;color:#30d158">${ICONS.tilt}</span>
        <div style="font-size:15px;font-weight:900">保持舒适握姿</div>
        <div class="l-dim">零点已锁定 · 3 秒后发车</div>
      </div>
      <div class="l-col"><div class="l-big p-mono">3</div></div>
    </div>
    ${pin(1, '重力模式：倒计时开始时采集当前姿态作为 (0,0) 零点（同旋腕），避免要求玩家「端平」。', 'right:30px;top:56px', true)}
  `)

  window.SCREENS['paused'] = () => landFrame(`
    ${landTrackSvg({ carAngle: 18 })}
    <div class="l-overlay">
      <span class="lg-action-btn phone-sz danger" aria-label="退出">${ICONS.close}</span>
      <span class="lg-action-btn phone-sz primary" aria-label="继续">${ICONS.play}</span>
      <span class="lg-action-btn phone-sz" aria-label="重开">${ICONS.restart}</span>
      <div class="l-col" style="position:absolute;bottom:22px;left:50%;transform:translateX(-50%);flex-direction:row;gap:6px">
        <span class="l-chip active">${ICONS.touch}触屏</span>
        <span class="l-chip">${ICONS.tilt}重力</span>
      </div>
    </div>
    ${pin(1, '暂停沿用 03 液态玻璃纯图标（✕ / ▶ / ↻）；底部新增操控方式快切，切到重力会在继续前重新校准零点。', 'left:50%;bottom:52px')}
  `)

  window.SCREENS['disconnected'] = () => landFrame(`
    ${landTrackSvg({ carAngle: 18 })}
    <div class="l-overlay">
      <div class="l-col">
        <span class="lg-circle dark" style="width:48px;height:48px;color:#ff6961">${ICONS.watch}</span>
        <div style="font-size:13px;font-weight:800">手表已断开</div>
      </div>
      <span class="lg-action-btn phone-sz" aria-label="改用触屏">${ICONS.touch}</span>
      <span class="lg-action-btn phone-sz danger" aria-label="退出">${ICONS.close}</span>
    </div>
    ${pin(1, '仅手表遥控时出现：断连后可一键「改用触屏」继续本局（输入源热切换），不用退出重来。', 'right:30px;top:40px', true)}
  `)

  window.SCREENS['result'] = () => landFrame(`
    ${landTrackSvg({ carAngle: 0 })}
    <div class="l-overlay" style="justify-content:space-between;padding:26px 48px">
      <div class="l-col" style="align-items:flex-start;gap:6px">
        <span class="l-chip" style="color:#fbbf24;border-color:rgba(251,191,36,.6)">${ICONS.trophy}新纪录</span>
        <div class="p-mono" style="font-size:44px;font-weight:900">14,920</div>
        <div class="l-dim">最高 ×5 · 擦弯心 9 · 连漂 4 · 撞墙 1</div>
        <div class="l-dim" style="display:flex;gap:6px;align-items:center">${sourcePill('touch')}<span>成绩标记操控方式</span></div>
      </div>
      <div class="l-col" style="gap:10px">
        <span class="lg-action-btn phone-sz primary" aria-label="再来一局">${ICONS.restart}</span>
        <span class="lg-action-btn phone-sz" aria-label="返回">${ICONS.back}</span>
      </div>
    </div>
    ${pin(1, '手机成绩独立落盘并标记输入源（touch / tilt / watch）。建议：PB 是否按操控方式分榜待定（见文档 Open Questions）。', 'left:300px;top:118px')}
  `)
})()
