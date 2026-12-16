// iPhone Main Screen screens for 03-remote-control v2 (Liquid Glass Nav Bar + Full-Bleed Track)
(function () {
  const {
    pin, ICONS, phoneChromeFrame, phoneFullStageFrame,
    steerGauge, nitroGauge, trackStageSvg, miniTrackSvg,
  } = window.RC_HELPERS

  // 01a · iPhone 首页：纯文字标题左 + 居中液态玻璃状态胶囊（连上绿色）+ 右液态玻璃设置按钮
  window.SCREENS['phone-entry'] = () => phoneChromeFrame(`
    <div class="p-navbar" style="position:relative">
      <div class="p-nav-title">Hairpin</div>
      <span class="lg-pill" style="height:32px;padding:0 12px;font-size:11px;border-color:rgba(48,209,88,0.45)">
        <span class="w-dot"></span>Watch
      </span>
      <span class="lg-circle" aria-label="设置">${ICONS.gear}</span>
      ${pin(1, '顶栏左为纯文字 Hairpin（去掉玻璃泡防止裁切）；中间居中液态玻璃状态胶囊（已连前台绿色 / 待机灰色）；右侧液态玻璃 ⚙', 'right:44px;top:-4px', true)}
    </div>

    <div class="p-body">
      <!-- 两种核心模式：透明液态玻璃 Outline 线框图标 + 标题 -->
      <div class="p-mode-grid">
        <div class="p-mode-card">
          <span class="p-mode-icon">${ICONS.watch}</span>
          <div>
            <div style="font-size:15px;font-weight:800">手表开跑</div>
            <div style="font-size:11px;color:var(--ph-dim);margin-top:2px">手表前台时直达发车</div>
          </div>
          ${pin(2, '透明玻璃线框图标；Watch 在前台时直接触发手表发车倒计时，未打开时轻提示抬腕打开（受 watchOS 限制不可强行冷启动）', 'left:6px;top:-8px', false)}
        </div>

        <div class="p-mode-card primary">
          <span class="p-mode-icon">${ICONS.remote}</span>
          <div>
            <div style="font-size:15px;font-weight:800">手表遥控</div>
            <div style="font-size:11px;color:var(--ph-dim);margin-top:2px">Watch 控 · iPhone 全屏主赛道</div>
          </div>
          ${pin(3, '透明液态玻璃 + 青色 Outline 描边线框图标，无实心蓝色底块', 'right:6px;top:-8px', true)}
        </div>
      </div>

      <div style="font-size:14px;font-weight:800;margin-top:4px">赛道列表</div>

      <div class="p-card" style="padding:11px 12px">
        <div class="p-row">
          <div style="width:72px;height:48px;border-radius:10px;background:#09090d;padding:4px">${miniTrackSvg()}</div>
          <div style="flex:1">
            <div style="font-size:14px;font-weight:800">每日山道 #20261216</div>
            <div style="font-size:11px;color:var(--ph-dim)">⌚ 36,671 · 🎮 18,640</div>
          </div>
          <span class="lg-circle" style="width:34px;height:34px;color:var(--ph-cyan);border-color:var(--ph-cyan)">${ICONS.play}</span>
        </div>
      </div>

      <div class="p-card" style="padding:11px 12px">
        <div class="p-row">
          <div style="width:72px;height:48px;border-radius:10px;background:#09090d;padding:4px">${miniTrackSvg()}</div>
          <div style="flex:1">
            <div style="font-size:14px;font-weight:800">S1 宽道热身</div>
            <div style="font-size:11px;color:var(--ph-dim)">⌚ 11,450 · 🎮 --</div>
          </div>
          <span class="lg-circle" style="width:34px;height:34px;color:var(--ph-cyan);border-color:var(--ph-cyan)">${ICONS.play}</span>
        </div>
      </div>
    </div>
  `, false)

  // 01b · 独立设置页（复制 01-mvp 设置卡 + 灵敏度步进，统一管理 Watch & iPhone）
  window.SCREENS['phone-settings'] = () => phoneChromeFrame(`
    <div class="p-navbar">
      <span class="lg-circle" aria-label="返回">${ICONS.back}</span>
      <div class="p-nav-center">设置</div>
      <span style="width:36px"></span>
      ${pin(1, '从首页右上角 ⚙ 进入的独立设置页，顶部沿用 iOS 26 液态玻璃返回按钮', 'left:46px;top:6px', false)}
    </div>

    <div class="p-body">
      <!-- Watch Connection Card -->
      <div class="p-card">
        <div class="p-row">
          <div style="display:flex;align-items:center;gap:10px">
            <span class="p-mode-icon" style="width:38px;height:38px;color:var(--ph-green)">${ICONS.watch}</span>
            <div>
              <div style="font-size:14px;font-weight:800">Apple Watch 已连接</div>
              <div style="font-size:11px;color:var(--ph-dim)">设置与赛道成绩双向同步中</div>
            </div>
          </div>
          <span class="lg-circle" style="width:32px;height:32px;color:var(--ph-cyan)">${ICONS.sync}</span>
        </div>
      </div>

      <!-- 1:1 from 01-mvp + Sensitivity -->
      <div class="p-card" style="gap:11px">
        <div style="font-size:13px;font-weight:800">iPhone &amp; Watch 通用设置</div>

        <div class="p-row">
          <div style="font-size:13px;font-weight:700;display:flex;align-items:center">
            主题<span class="p-tip-q">?</span>
          </div>
          <div class="p-seg">
            <span class="p-seg-item active">${ICONS.moon}</span>
            <span class="p-seg-item">${ICONS.sun}</span>
          </div>
        </div>
        <div class="p-div"></div>

        <div class="p-row">
          <div style="font-size:13px;font-weight:700">语言</div>
          <div class="p-seg">
            <span class="p-seg-item">${ICONS.globe}</span>
            <span class="p-seg-item active">🇨🇳</span>
            <span class="p-seg-item">🇺🇸</span>
          </div>
        </div>
        <div class="p-div"></div>

        <div class="p-row">
          <div style="font-size:13px;font-weight:700">操控模式</div>
          <div class="p-seg">
            <span class="p-seg-item active">${ICONS.crown}表冠</span>
            <span class="p-seg-item">${ICONS.wrist}旋腕</span>
          </div>
        </div>
        <div class="p-div"></div>

        <div class="p-row" style="position:relative">
          <div style="font-size:13px;font-weight:700">转向灵敏度</div>
          <div class="p-seg">
            <span class="p-seg-item">−</span>
            <span class="p-seg-item active p-mono">1.0x</span>
            <span class="p-seg-item">+</span>
          </div>
          ${pin(2, '完整搬移 01-mvp 的主题(?)/语言/表冠旋腕，并补上双向同步的灵敏度步进', 'right:-4px;top:-8px', true)}
        </div>
      </div>
    </div>
  `, false)

  // 01c · 遥控发车等待页
  window.SCREENS['phone-lobby'] = () => phoneChromeFrame(`
    <div class="p-navbar">
      <span class="lg-circle" aria-label="返回">${ICONS.back}</span>
      <div class="p-nav-center">每日山道 #1216</div>
      <span class="lg-pill" style="height:34px;padding:0 10px;font-size:11px;color:var(--ph-green)">
        <span class="w-dot"></span>就绪
      </span>
    </div>

    <div class="p-body">
      <div class="p-card" style="flex:1;align-items:center;justify-content:center;background:#08080c;color:#fff">
        <div style="width:230px;height:148px">${miniTrackSvg()}</div>
        <div style="font-size:12px;color:#98989f;margin-top:8px">表冠/旋腕转向 · 按住刹车 · 双击氮气</div>
      </div>
      <div class="p-btn gold">开始 3-2-1 发车</div>
    </div>
  `, false)

  // Full-bleed edge-to-edge stage helper (ZERO white borders!)
  function fullStageTopBar(centerHtml, rightHtml, pinHtml) {
    return `
      <div style="position:relative;z-index:5">
        <div class="p-statusbar over-dark">
          <span class="p-mono">9:41</span>
          <div class="p-island"></div>
          <span class="p-mono" style="font-size:10px">5G · 100%</span>
        </div>
        <div class="p-navbar">
          <div style="display:flex;align-items:center;gap:6px">
            <span class="lg-circle dark" aria-label="暂停">${ICONS.pause}</span>
            <span class="lg-circle dark" aria-label="切换近距/鸟瞰镜头">${ICONS.camera}</span>
          </div>
          ${centerHtml}
          ${rightHtml}
          ${pinHtml || ''}
        </div>
      </div>`
  }

  // 02 · 全屏 3-2-1 同步倒计时
  window.SCREENS['phone-ready'] = () => phoneFullStageFrame(`
    ${trackStageSvg('ready')}
    <div style="position:relative;z-index:5">
      <div class="p-statusbar over-dark">
        <span class="p-mono">9:41</span>
        <div class="p-island"></div>
        <span class="p-mono" style="font-size:10px">5G · 100%</span>
      </div>
      <div class="p-navbar">
        <span class="lg-circle dark">${ICONS.back}</span>
        <span class="lg-pill dark"><span class="w-dot"></span>Watch 同步</span>
        <span style="width:36px"></span>
      </div>
    </div>
    <div style="position:relative;z-index:4;text-align:center;margin:auto 0">
      <div class="p-mono" style="font-size:96px;font-weight:900;color:#fbbf24;text-shadow:0 8px 34px rgba(251,191,36,0.45)">2</div>
      <div style="font-size:13px;font-weight:700;color:rgba(255,255,255,0.8)">准备发车</div>
    </div>
    <div style="height:36px"></div>
    ${pin(1, '赛道画面 100% 全屏铺满至灵动岛与底部 Home Indicator，彻底消除上下白边', 'right:16px;top:110px', true)}
  `)

  // 03a · 全屏甜点漂移 + 氮气充能
  window.SCREENS['phone-run-drift'] = () => phoneFullStageFrame(`
    ${trackStageSvg('drift')}
    ${fullStageTopBar(
      '<span class="lg-pill dark p-mono" style="font-size:15px">18.4s</span>',
      '<span class="lg-pill dark p-mono" style="color:#fbbf24">9,420 · x3</span>',
      pin(1, '全屏赛道上方浮层采用 iOS 26 液态玻璃 Navigation Bar（暂停 / 倒计时 / 分数倍率）', 'right:14px;top:88px', true)
    )}
    <div class="p-hud-bottom">
      <div class="p-row" style="font-size:11px;font-weight:800">
        <span style="color:#38bdf8">⚡ 78%</span>
        <span style="color:#fbbf24">SWEET · 38°</span>
      </div>
      ${nitroGauge(78, false)}
      ${steerGauge(72, 62, 22)}
    </div>
  `)

  // 03b · 全屏按住刹车起漂
  window.SCREENS['phone-run-brake'] = () => phoneFullStageFrame(`
    ${trackStageSvg('brake')}
    ${fullStageTopBar(
      '<span class="lg-pill dark p-mono" style="font-size:15px">15.2s</span>',
      '<span class="lg-pill dark p-mono" style="color:#ff6961">BRAKE</span>'
    )}
    <div class="p-hud-bottom" style="border-color:rgba(255,69,58,0.58)">
      <div class="p-row" style="font-size:11px;font-weight:800">
        <span style="color:#ff6961">BRAKE</span>
        <span style="color:#fbbf24">⚡ 96%</span>
      </div>
      ${nitroGauge(96, false)}
      ${steerGauge(82, 62, 22)}
    </div>
  `)

  // 03c · 全屏双击氮气冲刺
  window.SCREENS['phone-run-nitro'] = () => phoneFullStageFrame(`
    ${trackStageSvg('nitro')}
    ${fullStageTopBar(
      '<span class="lg-pill dark p-mono" style="font-size:15px;color:#38bdf8">13.8s</span>',
      '<span class="lg-pill dark p-mono" style="color:#38bdf8;border-color:rgba(56,189,248,0.65)">⚡ BOOST</span>'
    )}
    <div class="p-hud-bottom" style="border-color:rgba(56,189,248,0.75)">
      <div class="p-row" style="font-size:11px;font-weight:800">
        <span style="color:#7dd3fc">⚡ NITRO · 1.5s</span>
        <span class="p-mono" style="color:#ffffff">164 km/h</span>
      </div>
      ${nitroGauge(62, true)}
      ${steerGauge(52, 32, 36)}
    </div>
  `)

  // 04a · 全屏暂停浮层（对齐 01-mvp 液态玻璃纯图标，少文字）
  window.SCREENS['phone-paused'] = () => phoneFullStageFrame(`
    ${trackStageSvg('drift')}
    <div class="p-overlay">
      <div style="font-size:20px;font-weight:800;letter-spacing:0.02em">已暂停</div>
      <div style="position:relative;display:flex;flex-direction:column;align-items:center;gap:18px;margin-top:4px">
        <span class="lg-action-btn phone-sz primary" aria-label="继续">${ICONS.play}</span>
        <div style="display:flex;gap:28px">
          <span class="lg-action-btn phone-sz" aria-label="重开">${ICONS.restart}</span>
          <span class="lg-action-btn phone-sz danger" aria-label="退出">${ICONS.close}</span>
        </div>
        ${pin(1, '纯透明液态玻璃 + 彩色 Outline 描边线框（金色 ▶ / 白色 ↻ / 红色 ✕），无实心填充底色', 'right:-26px;top:-6px', true)}
      </div>
    </div>
  `)

  // 04b · 全屏断连保护（精简图标 + 1 行短状态 + 液态玻璃纯图标）
  window.SCREENS['phone-disconnected'] = () => phoneFullStageFrame(`
    ${trackStageSvg('drift')}
    <div class="p-overlay">
      <div style="width:46px;height:46px;color:#ff6961">${ICONS.watchOff}</div>
      <div style="font-size:18px;font-weight:800;color:#ff6961">手表已断开</div>
      <div style="position:relative;display:flex;gap:28px;margin-top:8px">
        <span class="lg-action-btn phone-sz" aria-label="重开">${ICONS.restart}</span>
        <span class="lg-action-btn phone-sz danger" aria-label="退出">${ICONS.close}</span>
        ${pin(1, '断连仅保留断连图标 + 1 行短标题 + 液态玻璃 ↻ / ✕；手表重连自动恢复', 'right:-26px;top:-6px', true)}
      </div>
      <div style="position:absolute;right:18px;bottom:34px;display:flex;align-items:center;gap:6px">
        <span class="lg-circle dark" style="color:#38bdf8">${ICONS.remote}</span>
        ${pin(2, '仅 DEBUG 模式在右下角提供一个小液态玻璃 🎮 图标切换虚拟手柄', 'right:0px;top:-14px', true)}
      </div>
    </div>
  `)

  // 05 · 遥控独立结算页
  window.SCREENS['phone-result'] = () => phoneChromeFrame(`
    <div class="p-navbar">
      <span class="lg-circle" aria-label="返回">${ICONS.back}</span>
      <div class="p-nav-center">遥控结算</div>
      <span class="lg-pill" style="height:32px;padding:0 10px;font-size:11px;color:var(--ph-gold)">🏆 新纪录</span>
    </div>

    <div class="p-body">
      <div style="text-align:center;margin-top:4px">
        <div class="p-mono" style="font-size:46px;font-weight:900;color:var(--ph-gold)">18,640</div>
        <div style="font-size:11px;color:var(--ph-dim)">独立遥控成绩榜</div>
      </div>

      <div class="p-card" style="background:#08080c;color:#fff;align-items:center">
        <div style="width:230px;height:130px">${miniTrackSvg()}</div>
        <div style="display:grid;grid-template-columns:repeat(3,1fr);width:100%;text-align:center;gap:6px;padding-top:4px">
          <div><div class="p-mono" style="font-size:17px;font-weight:800;color:#fbbf24">x5</div><div style="font-size:10px;color:#98989f">连击</div></div>
          <div><div class="p-mono" style="font-size:17px;font-weight:800;color:#38bdf8">2</div><div style="font-size:10px;color:#98989f">氮气</div></div>
          <div><div class="p-mono" style="font-size:17px;font-weight:800;color:#30d158">51°</div><div style="font-size:10px;color:#98989f">侧滑</div></div>
        </div>
      </div>

      <div style="flex:1"></div>
      <div class="p-btn">再来一局</div>
    </div>
  `, false)
})()
