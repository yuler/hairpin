// iPhone Main Screen screens for 03-remote-control board
(function () {
  const { pin, steerGauge, nitroGauge, trackStageSvg, miniTrackSvg } = window.RC_HELPERS

  window.SCREENS['phone-entry'] = () => `
    <div class="p">
      <div class="p-scroll">
        <div class="p-h1">Hairpin</div>
        <div class="p-card">
          <div class="p-row">
            <div>
              <div style="font-size:15px;font-weight:800">Apple Watch 已连接</div>
              <div style="font-size:12px;color:var(--ph-dim)">前台直连就绪 · 可作遥控手柄</div>
            </div>
            <span class="p-pill green"><span class="w-dot"></span>在线</span>
          </div>
          <div class="p-btn">
            🎮 手表遥控开跑（iPhone 主屏）
            ${pin(1, 'iPhone 首页醒目主入口：点击直接进入今日山道的遥控发车等待页，同时通知手表切入遥控器', 'right:10px;top:-8px', true)}
          </div>
          <div class="p-btn subtle">在手表上单机打开</div>
        </div>

        <div style="font-size:14px;font-weight:800;margin-top:4px">赛道列表</div>
        <div class="p-card" style="padding:11px 12px">
          <div class="p-row">
            <div style="width:68px;height:46px;border-radius:10px;background:rgba(0,0,0,0.45);padding:4px">
              ${miniTrackSvg()}
            </div>
            <div style="flex:1">
              <div style="font-size:14px;font-weight:800">每日山道 #20261216</div>
              <div style="font-size:11px;color:var(--ph-dim)">手表最高 12,480 · 遥控最高 18,640</div>
            </div>
            <span class="p-pill cyan">遥控 ▸</span>
            ${pin(2, '任意精选赛道卡均支持一键「遥控 ▸」在大屏开跑，遥控成绩与手表单机最高分分开展示', 'right:8px;top:-6px', true)}
          </div>
        </div>
      </div>
    </div>`

  window.SCREENS['phone-lobby'] = () => `
    <div class="p">
      <div class="p-scroll">
        <div class="p-row">
          <span class="p-pill">‹ 返回</span>
          <span class="p-pill green"><span class="w-dot"></span>Watch 遥控已就绪</span>
        </div>
        <div style="text-align:center;margin-top:6px">
          <div style="font-size:20px;font-weight:900">每日山道 #20261216</div>
          <div style="font-size:12px;color:var(--ph-dim);margin-top:3px">竖屏大屏模式 · 30s 漂移竞速</div>
        </div>
        <div class="p-card" style="flex:1;align-items:center;justify-content:center;background:#09090d;color:#fff">
          <div style="width:220px;height:140px">${miniTrackSvg()}</div>
          <div style="font-size:12px;color:#98989f;margin-top:8px">手表转向（表冠/旋腕）· 按住刹车 · 双击氮气</div>
          ${pin(1, '发车等待页展示赛道预览、操控说明与实时握手状态；两端就绪后任意一端点击即可发车', 'right:10px;top:10px', true)}
        </div>
        <div class="p-btn gold">开始 3-2-1 发车</div>
        <div style="font-size:11px;color:var(--ph-dim);text-align:center">
          DEBUG 模式无手表时可点此启用屏幕虚拟按键测试
        </div>
      </div>
    </div>`

  window.SCREENS['phone-ready'] = () => `
    <div class="p">
      <div class="p-stage">
        ${trackStageSvg('ready')}
        <div class="p-hud-top">
          <span class="p-hud-chip">‹ 取消</span>
          <span class="p-hud-chip"><span class="w-dot"></span>Watch 同步</span>
        </div>
        <div style="position:relative;z-index:3;text-align:center;margin:auto 0">
          <div class="p-mono" style="font-size:88px;font-weight:900;color:#fbbf24;text-shadow:0 8px 30px rgba(251,191,36,0.4)">2</div>
          <div style="font-size:14px;font-weight:700;color:#e4e4e7">准备起跑 · 手表校准零点中</div>
        </div>
        <div class="p-hud-bottom">
          <div style="font-size:12px;text-align:center;color:#98989f">竖屏大屏前瞻视野最大化 · 适配桌面 MagSafe 支架</div>
        </div>
      </div>
    </div>`

  window.SCREENS['phone-run-drift'] = () => `
    <div class="p">
      <div class="p-stage">
        ${trackStageSvg('drift')}
        <div class="p-hud-top">
          <span class="p-hud-chip">⏸</span>
          <span class="p-hud-chip p-mono" style="font-size:16px">18.4s</span>
          <span class="p-hud-chip p-mono" style="color:#fbbf24">9,420 · x3</span>
          ${pin(1, '顶部街机分栏 HUD：暂停、30s 倒计时、分数与 Combo 倍率，不遮挡前方弯道视野', 'right:12px;top:38px', true)}
        </div>
        <div class="p-hud-bottom">
          <div class="p-row" style="font-size:11px;font-weight:800">
            <span style="color:#38bdf8">⚡ NITRO 78%</span>
            <span style="color:#fbbf24">SWEET SPOT · 38°</span>
          </div>
          ${nitroGauge(78, false)}
          ${steerGauge(72, 62, 22)}
          ${pin(2, '底部遥测条同步展示氮气充能槽与实时转向/甜点区；iPhone 跑物理并向手表回传震动事件', 'left:12px;top:-10px', false)}
        </div>
      </div>
    </div>`

  window.SCREENS['phone-run-brake'] = () => `
    <div class="p">
      <div class="p-stage">
        ${trackStageSvg('brake')}
        <div class="p-hud-top">
          <span class="p-hud-chip">⏸</span>
          <span class="p-hud-chip p-mono" style="font-size:16px">15.2s</span>
          <span class="p-hud-chip p-mono" style="color:#ff6961">BRAKE</span>
        </div>
        <div class="p-hud-bottom" style="border-color:rgba(255,69,58,0.55)">
          <div class="p-row" style="font-size:11px;font-weight:800">
            <span style="color:#ff6961">手刹甩尾减速中</span>
            <span style="color:#fbbf24">NITRO 96%</span>
          </div>
          ${nitroGauge(96, false)}
          ${steerGauge(82, 62, 22)}
        </div>
      </div>
    </div>`

  window.SCREENS['phone-run-nitro'] = () => `
    <div class="p">
      <div class="p-stage">
        ${trackStageSvg('nitro')}
        <div class="p-hud-top">
          <span class="p-hud-chip">⏸</span>
          <span class="p-hud-chip p-mono" style="font-size:16px;color:#38bdf8">13.8s</span>
          <span class="p-hud-chip p-mono" style="color:#38bdf8;border-color:#38bdf8">⚡ BOOST</span>
        </div>
        <div class="p-hud-bottom" style="border-color:rgba(56,189,248,0.75)">
          <div class="p-row" style="font-size:11px;font-weight:800">
            <span style="color:#7dd3fc">⚡ 氮气冲刺中 · 速度 +30%</span>
            <span class="p-mono" style="color:#ffffff">164 km/h</span>
          </div>
          ${nitroGauge(62, true)}
          ${steerGauge(52, 32, 36)}
          ${pin(1, '双击触发后约 1.5s 爆发加速，叠加蓝色尾焰、速度线与高潮震动', 'right:12px;top:-10px', true)}
        </div>
      </div>
    </div>`

  window.SCREENS['phone-paused'] = () => `
    <div class="p">
      <div class="p-stage">
        ${trackStageSvg('drift')}
        <div class="p-overlay">
          <div style="font-size:22px;font-weight:900">对局已暂停</div>
          <div style="font-size:12px;color:#a1a1aa">手表与 iPhone 双向同步暂停状态</div>
          <div class="p-btn" style="max-width:220px">继续竞速</div>
          <div class="p-btn ghost" style="max-width:220px;color:#fff">重新发车 ↻</div>
          <div class="p-btn ghost" style="max-width:220px;color:#ff6961;border-color:rgba(255,69,58,0.45)">退出遥控</div>
        </div>
      </div>
    </div>`

  window.SCREENS['phone-disconnected'] = () => `
    <div class="p">
      <div class="p-stage">
        ${trackStageSvg('drift')}
        <div class="p-overlay">
          <span class="p-pill red"><span class="w-dot err"></span>手表连接中断 (&gt;0.8s)</span>
          <div style="font-size:20px;font-weight:900">已自动暂停等待手表重连</div>
          <div style="font-size:12px;color:#a1a1aa">抬腕唤醒手表 App 即可自动恢复操控</div>
          <div class="p-debug-pad">
            <div style="font-size:11px;font-weight:800;color:#7dd3fc">DEBUG 虚拟手柄兜底（仅无手表/模拟器）</div>
            <div style="display:grid;grid-template-columns:1fr 1fr 1fr;gap:6px">
              <div class="p-btn ghost" style="padding:8px 0;color:#fff;font-size:12px">◀ 左转</div>
              <div class="p-btn ghost" style="padding:8px 0;color:#ff6961;font-size:12px">刹车</div>
              <div class="p-btn ghost" style="padding:8px 0;color:#fff;font-size:12px">右转 ▶</div>
            </div>
            ${pin(1, '超 0.8s 未收到操控包自动暂停；DEBUG 下提供轻量虚拟按键兜底，方便无真机手表时调试', 'right:8px;top:-8px', true)}
          </div>
          <div class="p-btn ghost" style="max-width:220px;color:#fff">退出本局</div>
        </div>
      </div>
    </div>`

  window.SCREENS['phone-result'] = () => `
    <div class="p">
      <div class="p-scroll">
        <div class="p-row">
          <span class="p-pill">‹ 返回首页</span>
          <span class="p-pill gold">🏆 遥控模式新纪录</span>
        </div>
        <div style="text-align:center;margin-top:4px">
          <div class="p-mono" style="font-size:44px;font-weight:900;color:var(--ph-gold)">18,640</div>
          <div style="font-size:12px;color:var(--ph-dim)">独立计入遥控成绩榜（不覆盖手表最高分）</div>
        </div>
        <div class="p-card" style="background:#09090d;color:#fff;align-items:center">
          <div style="width:220px;height:126px">${miniTrackSvg()}</div>
          <div style="display:grid;grid-template-columns:repeat(3,1fr);width:100%;text-align:center;gap:6px;padding-top:4px">
            <div><div class="p-mono" style="font-size:16px;font-weight:800;color:#fbbf24">x5</div><div style="font-size:10px;color:#98989f">最高连击</div></div>
            <div><div class="p-mono" style="font-size:16px;font-weight:800;color:#38bdf8">2 次</div><div style="font-size:10px;color:#98989f">氮气爆发</div></div>
            <div><div class="p-mono" style="font-size:16px;font-weight:800;color:#30d158">51°</div><div style="font-size:10px;color:#98989f">最大侧滑</div></div>
          </div>
          ${pin(1, '遥控模式独立落盘 remoteBestRecords，展示胎痕轨迹与氮气释放次数', 'right:10px;top:10px', true)}
        </div>
        <div class="p-btn">再来一局（手表同步发车）</div>
        <div class="p-btn ghost">切换赛道</div>
      </div>
    </div>`
})()
