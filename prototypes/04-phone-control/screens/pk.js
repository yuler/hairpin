// 06–08 · 二期实时 PK：房间（创建 / 加入 / 就绪）· 横屏对战（并行 / 碰撞 / 网络抖动）· 结算
(function () {
  const { pin, ICONS, phoneFrame, landFrame, landTrackSvg, landHud } = window.PC

  const nav = (title) => `
    <div class="p-navbar">
      <span class="lg-circle" aria-label="返回">${ICONS.back}</span>
      <div class="p-nav-center">${title}</div>
      <span style="width:36px"></span>
    </div>`

  const code = (digits, cur) => `<div class="pk-code">${digits.map((d, i) => `<span class="p-mono ${d === '' ? 'empty' : ''} ${i === cur ? 'cur' : ''}">${d || '·'}</span>`).join('')}</div>`

  window.SCREENS['pk-create'] = () => phoneFrame(`
    ${nav('好友 PK')}
    <div class="p-body">
      <div class="p-card" style="align-items:center;gap:12px;padding:20px 14px;position:relative">
        <div style="font-size:12px;color:var(--ph-dim);font-weight:700">房间号</div>
        ${code(['4', '8', '2', '7'])}
        <div style="font-size:11px;color:var(--ph-dim)">每日山道 #1217 · 1v1 · 有碰撞</div>
        ${pin(1, '房间号 = 4 位数字，映射为 GKMatchRequest.playerGroup；双方用相同 playerGroup 发起匹配即进同一局，零自建服务端。', 'right:-4px;top:-8px', true)}
      </div>
      <div style="display:grid;grid-template-columns:1fr 1fr;gap:10px;position:relative">
        <div class="p-btn ghost">${ICONS.copy} 复制</div>
        <div class="p-btn">${ICONS.share} 分享链接</div>
        ${pin(2, '分享 = 系统分享面板发送 deep link（如 hairpin://pk/4827 或 Universal Link）；复制 = 复制「链接 + 房间号」文本。对方点链接直达加入页并自动填号。', 'right:-4px;top:-8px', true)}
      </div>
      <div class="pk-slot"><span class="pk-avatar" style="background:#fbbf24;color:#111">Y</span><div style="flex:1;font-size:13px;font-weight:800">你（房主）</div><span class="w-dot"></span></div>
      <div class="pk-slot" style="opacity:.6"><span class="pk-avatar" style="background:color-mix(in srgb,var(--ph-fg) 15%,transparent)">?</span><div style="flex:1;font-size:13px;font-weight:700;color:var(--ph-dim)">等待对手加入…</div></div>
      <div style="flex:1"></div>
      <div class="p-btn ghost">${ICONS.link} 输入房间号加入</div>
    </div>
  `, true)

  window.SCREENS['pk-join'] = () => phoneFrame(`
    ${nav('加入房间')}
    <div class="p-body">
      <div class="p-card" style="align-items:center;gap:12px;padding:18px 14px">
        <div style="font-size:12px;color:var(--ph-dim);font-weight:700">输入 4 位房间号</div>
        ${code(['4', '8', '', ''], 2)}
      </div>
      <div class="pk-keypad" style="position:relative">
        ${['1', '2', '3', '4', '5', '6', '7', '8', '9', '', '0', '⌫'].map((k) => `<span class="p-mono${k ? '' : ' blank'}">${k}</span>`).join('')}
        ${pin(1, '从 deep link 进入时自动填满并直接加入；手动输入满 4 位自动加入，无「确认」按钮。', 'right:-4px;top:-8px', true)}
      </div>
    </div>
  `, true)

  window.SCREENS['pk-ready'] = () => phoneFrame(`
    ${nav('房间 4827')}
    <div class="p-body">
      <div class="pk-slot"><span class="pk-avatar" style="background:#fbbf24;color:#111">Y</span><div style="flex:1"><div style="font-size:13px;font-weight:800">你</div><div style="font-size:11px;color:var(--ph-dim)">触屏</div></div><span class="lg-pill" style="height:28px;font-size:11px;color:var(--ph-green)"><span class="w-dot"></span>就绪</span></div>
      <div class="pk-slot"><span class="pk-avatar" style="background:#38bdf8">K</span><div style="flex:1"><div style="font-size:13px;font-weight:800">Kenji</div><div style="font-size:11px;color:var(--ph-dim)">重力 · 42ms</div></div><span class="lg-pill" style="height:28px;font-size:11px;color:var(--ph-green)"><span class="w-dot"></span>就绪</span></div>
      <div class="p-card" style="position:relative">
        <div class="p-row"><div style="font-size:13px;font-weight:700">赛道</div><div style="font-size:12px;color:var(--ph-dim)">每日山道 #1217（同种子）</div></div>
        ${pin(1, '双方必须同 App 版本（物理引擎版本号握手），不一致直接提示更新，防止确定性回滚不同步。', 'right:-4px;top:-8px', true)}
      </div>
      <div style="flex:1"></div>
      <div class="p-btn gold" style="position:relative">双方就绪 · 横屏发车
        ${pin(2, '仅本机操控（触屏/重力）；手表遥控接入放后续版本（多一跳 30–100ms 输入延迟）。', 'right:-4px;top:-8px', true)}
      </div>
    </div>
  `, true)

  const pkHud = (gap, ping, warn) => landHud(
    `<span class="lg-pill dark l-source" style="color:${warn ? '#fbbf24' : '#30d158'}">${ICONS.wifi}<span class="p-mono">${ping}ms</span></span>`,
    `<span class="lg-pill dark l-score"><span class="p-mono">0:16.2</span><i class="l-sep"></i><span class="p-mono">11,200</span><i class="l-sep"></i><span class="p-mono" style="color:#38bdf8">K ${gap}</span></span>`,
  )

  window.SCREENS['pk-race'] = () => landFrame(`
    ${landTrackSvg({ carAngle: 18, opponent: { x: 470, y: 214, angle: -34 } })}
    ${pkHud('10,640', 42)}
    ${pin(1, '对手车为青色实车（非半透明幽灵）：双方只互发输入帧，各自用同一确定性引擎模拟两辆车；对手输入未到时先按上一帧预测。', 'left:440px;top:150px')}
    ${pin(2, 'HUD 中间显示对手分数，右上为网络延迟胶囊。', 'right:30px;top:50px', true)}
  `)

  window.SCREENS['pk-bump'] = () => landFrame(`
    ${landTrackSvg({ carAngle: 30, opponent: { x: 392, y: 248, angle: -24 }, sparks: [[370, 256], [380, 244]] })}
    ${pkHud('10,980', 45)}
    <div class="l-tag gold" style="left:330px;top:150px">碰撞！</div>
    ${pin(1, '车车碰撞：两车 OBB 互推 + 重震动；与撞墙一致，不中断比赛，只打断当前 Combo（规则待定，见文档 Open Questions）。', 'left:300px;top:190px')}
  `)

  window.SCREENS['pk-lag'] = () => landFrame(`
    ${landTrackSvg({ carAngle: 18, opponent: { x: 500, y: 196, angle: -30 } })}
    ${pkHud('10,640', 186, true)}
    ${pin(1, '延迟升高时回滚帧数变多，对手车可能出现轻微「拉回」；延迟胶囊变黄提示。超过阈值（如 >300ms 持续 3s）弹断线保护。', 'right:30px;top:50px', true)}
  `)

  window.SCREENS['pk-result'] = () => landFrame(`
    ${landTrackSvg({ carAngle: 0, opponent: { x: 470, y: 214, angle: -34 } })}
    <div class="l-overlay" style="justify-content:space-between;padding:26px 48px">
      <div class="l-col" style="align-items:flex-start;gap:8px">
        <span class="l-chip" style="color:#fbbf24;border-color:rgba(251,191,36,.6)">${ICONS.trophy}胜利</span>
        <div style="display:flex;gap:18px;align-items:flex-end">
          <div><div class="l-dim">你</div><div class="p-mono" style="font-size:36px;font-weight:900">14,920</div></div>
          <div><div class="l-dim">Kenji</div><div class="p-mono" style="font-size:24px;font-weight:800;color:#38bdf8">13,105</div></div>
        </div>
        <div class="l-dim">碰撞 3 次 · 擦弯心 9 vs 7</div>
      </div>
      <div class="l-col" style="gap:10px">
        <span class="lg-action-btn phone-sz primary" aria-label="再来一局">${ICONS.restart}</span>
        <span class="lg-action-btn phone-sz" aria-label="退出房间">${ICONS.close}</span>
      </div>
    </div>
    ${pin(1, '「再来一局」双方都点后同房间直接重开（保留连接）；胜负判定口径（30s 漂移总分 vs 先到终点）待定。', 'left:300px;top:40px')}
  `)
})()
