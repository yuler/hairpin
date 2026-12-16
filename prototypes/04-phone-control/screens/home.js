// 01 · iPhone 首页（新增「手机开跑」）· 02 · 设置（手机操控分组）
(function () {
  const { pin, ICONS, phoneFrame } = window.PC

  const trackRow = (name, best, tag) => `
    <div class="p-row" style="padding:9px 0">
      <div style="display:flex;flex-direction:column;gap:3px">
        <div style="font-size:13px;font-weight:800">${name}</div>
        <div style="font-size:11px;color:var(--ph-dim)">${tag}</div>
      </div>
      <div class="p-mono" style="font-size:13px;font-weight:800;color:var(--ph-gold)">${best}</div>
    </div>`

  window.SCREENS['home'] = () => phoneFrame(`
    <div class="p-navbar">
      <div class="p-nav-title">Hairpin</div>
      <span class="lg-circle" aria-label="设置">${ICONS.gear}</span>
    </div>
    <div class="p-body">
      <div class="p-mode-card primary" style="flex-direction:row;align-items:center;gap:12px;padding:16px 14px">
        <span class="p-mode-icon">${ICONS.phone}</span>
        <div style="flex:1;display:flex;flex-direction:column;gap:3px">
          <div style="font-size:16px;font-weight:900">手机开跑</div>
          <div style="font-size:11px;color:var(--ph-dim)">横屏 · 触屏 / 重力 · 无需手表</div>
        </div>
        <span class="lg-pill" style="height:28px;padding:0 9px;font-size:11px;color:var(--ph-cyan)">${ICONS.touch}触屏</span>
        ${pin(1, '一期新增主入口：手机本机即可完整游玩；右侧胶囊显示当前操控方式（触屏/重力），点开直接跳设置。没有配对手表时它是唯一主入口。', 'right:-6px;top:-8px', true)}
      </div>
      <div class="p-mode-grid">
        <div class="p-mode-card">
          <span class="p-mode-icon">${ICONS.watch}</span>
          <div style="font-size:13px;font-weight:800">手表开跑</div>
          <div style="font-size:10px;color:var(--ph-dim)">表上独立玩</div>
        </div>
        <div class="p-mode-card">
          <span class="p-mode-icon">${ICONS.remote}</span>
          <div style="font-size:13px;font-weight:800">手表遥控</div>
          <div style="font-size:10px;color:var(--ph-dim)">手表当方向盘</div>
          ${pin(2, '手表遥控改为进入同一套横屏比赛页，只是输入源=手表包。未配对手表时两张卡片置灰并提示「配对 Apple Watch 解锁」。', 'right:-6px;top:-8px', true)}
        </div>
      </div>
      <div class="p-card" style="gap:0;padding:4px 14px">
        ${trackRow('每日山道 #1217', '14,920', '今日种子 · 30s')}
        <div class="p-div"></div>
        ${trackRow('Time Trial · 第 12 关', '27.84s', '战役 · 幽灵车')}
        <div class="p-div"></div>
        ${trackRow('碓冰峠 Usui', '11,305', '精选赛道')}
      </div>
      <div class="p-btn ghost" style="position:relative;opacity:.7">${ICONS.users} 好友 PK（二期）
        ${pin(3, '二期入口占位：实时 PK 只在 iPhone 上运行（GKMatch），一期不显示。', 'right:-6px;top:-8px', true)}
      </div>
    </div>
  `, true)

  window.SCREENS['home-nowatch'] = () => phoneFrame(`
    <div class="p-navbar">
      <div class="p-nav-title">Hairpin</div>
      <span class="lg-circle" aria-label="设置">${ICONS.gear}</span>
    </div>
    <div class="p-body">
      <div class="p-mode-card primary" style="flex-direction:row;align-items:center;gap:12px;padding:16px 14px">
        <span class="p-mode-icon">${ICONS.phone}</span>
        <div style="flex:1;display:flex;flex-direction:column;gap:3px">
          <div style="font-size:16px;font-weight:900">手机开跑</div>
          <div style="font-size:11px;color:var(--ph-dim)">横屏 · 触屏 / 重力</div>
        </div>
      </div>
      <div class="p-card" style="flex-direction:row;align-items:center;gap:10px;opacity:.7">
        <span class="p-ico" style="color:var(--ph-dim)">${ICONS.watch}</span>
        <div style="flex:1;font-size:12px;color:var(--ph-dim)">配对 Apple Watch 解锁表冠/旋腕与手表遥控</div>
        ${pin(1, '无手表用户：手表相关入口收成一行提示，不阻断游玩；这正是一期要观察的人群（TestFlight 统计无手表玩家留存）。', 'right:-6px;top:-8px', true)}
      </div>
      <div class="p-card" style="gap:0;padding:4px 14px">
        ${trackRow('每日山道 #1217', '—', '今日种子 · 30s')}
        <div class="p-div"></div>
        ${trackRow('Time Trial · 第 1 关', '—', '战役 · 幽灵车')}
      </div>
    </div>
  `, true)

  window.SCREENS['settings'] = () => phoneFrame(`
    <div class="p-navbar">
      <span class="lg-circle" aria-label="返回">${ICONS.back}</span>
      <div class="p-nav-center">设置</div>
      <span style="width:36px"></span>
    </div>
    <div class="p-body" style="gap:10px">
      <div class="p-card" style="gap:11px">
        <div style="font-size:13px;font-weight:800">手机操控</div>
        <div class="p-row" style="position:relative">
          <div style="font-size:13px;font-weight:700">操控方式</div>
          <div class="p-seg">
            <span class="p-seg-item active">${ICONS.touch}触屏</span>
            <span class="p-seg-item">${ICONS.tilt}重力</span>
          </div>
          ${pin(1, '一期两种都做，设置里切换；默认触屏（地铁/躺着都稳定）。暂停页也可快速切换。', 'right:-4px;top:-10px', true)}
        </div>
        <div class="p-div"></div>
        <div class="p-row">
          <div style="font-size:13px;font-weight:700">转向灵敏度</div>
          <div class="p-seg">
            <span class="p-seg-item">−</span>
            <span class="p-seg-item active p-mono">1.0x</span>
            <span class="p-seg-item">+</span>
          </div>
        </div>
        <div class="p-div"></div>
        <div class="p-row">
          <div style="font-size:13px;font-weight:700">触控区提示</div>
          <span class="p-toggle"></span>
        </div>
        <div class="p-div"></div>
        <div class="p-row" style="position:relative">
          <div style="font-size:13px;font-weight:700">震动反馈</div>
          <span class="p-toggle"></span>
          ${pin(2, 'iPhone 用 CoreHaptics 复刻手表 HapticPlanner 的分层路感（起漂/擦弯心/撞墙）。', 'right:-4px;top:-10px', true)}
        </div>
      </div>
      <div class="p-card" style="gap:11px">
        <div style="font-size:13px;font-weight:800">Apple Watch</div>
        <div class="p-row">
          <div style="font-size:13px;font-weight:700">表上操控</div>
          <div class="p-seg"><span class="p-seg-item active">表冠</span><span class="p-seg-item">旋腕</span></div>
        </div>
      </div>
      <div class="p-card" style="gap:11px">
        <div class="p-row">
          <div style="font-size:13px;font-weight:700">主题 / 语言</div>
          <div style="font-size:12px;color:var(--ph-dim)">沿用 03 设置页</div>
        </div>
      </div>
    </div>
  `)
})()
