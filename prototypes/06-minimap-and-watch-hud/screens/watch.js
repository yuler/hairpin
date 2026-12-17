// Row 03 · Apple Watch RunView (Time Trial + Score Attack + Mini Map Off fallback)
(function () {
  const { pin, ICONS, watchFrame, watchTrackSvg, renderWatchMiniMap } = window.MM

  const watchSteerBarOld = (leftPct, thumbPct) => `
    <div class="w-bottom-old">
      <span>L</span>
      <div class="w-steer-bar">
        <div class="w-sweet" style="left:${leftPct}%;width:24%"></div>
        <div class="w-thumb" style="left:${thumbPct}%"></div>
      </div>
      <span>R</span>
    </div>`

  const watchSteerBarNew = (leftPct, thumbPct) => `
    <div class="w-bottom-new">
      <span>L</span>
      <div class="w-steer-bar">
        <div class="w-sweet" style="left:${leftPct}%;width:24%"></div>
        <div class="w-thumb" style="left:${thumbPct}%"></div>
      </div>
      <span>R</span>
    </div>`

  // Row 03a: Watch Time Trial (Before = real screenshot from user, After = expanded HUD + borderless minimap)
  window.SCREENS['watch-timetrial'] = (variantId) => {
    if (variantId === 'before') {
      return watchFrame(`
        <img class="w-real-shot" src="./assets/watch-run-before.jpg" alt="Watch RunView 实机现状截图" />
        <div class="w-gap-callout" style="top:34px;height:18px"><span class="w-gap-tag">浪费 ~18pt</span></div>
        <div class="w-gap-callout" style="bottom:4px;height:22px"><span class="w-gap-tag">悬空 ~24pt</span></div>
        ${pin(1, '实机现状截图：顶部被系统时间/安全区顶下 ~40pt，4.42s / 16% / x1 含义不直观且与蓝色弯道箭头 >> 重叠。', 'left:8px;top:52px')}
        ${pin(2, '底部 L-R 甜区条也被底部安全区顶高 ~24pt，加上通栏黑底分割线，把中间赛道视野夹扁。', 'left:8px;bottom:34px')}
      `, false)
    }

    return watchFrame(`
      ${watchTrackSvg({ chevronY: 64, carY: 132 })}
      <span class="w-pause-new">${ICONS.pause}</span>
      <div class="w-top-new">
        <span class="w-hud-pill"><span>4.42s</span></span>
      </div>
      ${renderWatchMiniMap({ progress: 0.24, ghostProgress: 0.36 })}
      ${watchSteerBarNew(14, 48)}
      ${pin(1, '保留右上角系统时间 01:10，下方单行左放时间 4.42s、右留给 Boost/状态胶囊（空闲时隐藏无意义 x1），与 >> 箭头彻底分离。', 'left:8px;top:52px')}
      ${pin(2, '右侧极窄「弯道进度轨」（仅 2pt 细轨紧贴右表盘边缘）：急弯用左/右 4pt 橙色微凸刻度标方向（跑过变暗）+ 玩家金点/幽灵青点，零侵占主赛道视野。', 'right:22px;top:96px', true)}
      ${pin(3, '底部甜区条下沉至距底缘 6pt，改为紧凑悬浮胶囊（去通栏黑底与分割线），视野再增 ~18pt。', 'left:8px;bottom:30px')}
    `, true)
  }

  // Row 03b: Watch 30s Score Attack + Active Status Pill (Same Row: Left Time/Score, Right Boost)
  window.SCREENS['watch-score'] = (variantId) => {
    if (variantId === 'before') {
      return watchFrame(`
        ${watchTrackSvg({ chevronY: 56, carY: 132 })}
        <div class="w-pause-old">${ICONS.pause}</div>
        <div class="w-top-old">
          <span style="color:#38bdf8">24.8s</span>
          <span style="color:#fff">1,280</span>
          <span style="color:#38bdf8">⚡ BOOST</span>
        </div>
        ${watchSteerBarOld(62, 72)}
        ${pin(1, '现状：30s 得分模式同样受顶部安全区与底部通栏夹扁，无弯道进度轨。', 'left:8px;top:64px')}
      `, true)
    }

    return watchFrame(`
      ${watchTrackSvg({ chevronY: 64, carY: 132 })}
      <span class="w-pause-new">${ICONS.pause}</span>
      <div class="w-top-new">
        <span class="w-hud-pill">
          <span style="color:#38bdf8">24.8s</span>
          <i class="w-hud-sep"></i>
          <span>1,280</span>
        </span>
        <span class="w-hud-pill boost">⚡ BOOST</span>
      </div>
      ${renderWatchMiniMap({ progress: 0.42 })}
      ${watchSteerBarNew(62, 72)}
      ${pin(1, '时间/分数在左、Boost/状态在右，严守同一行不占第二行高度；右侧紧贴边缘的极窄弯道进度轨完全不挡路。', 'left:8px;top:52px')}
    `, true)
  }

  // Row 03c: Watch Time Trial with Mini Map Disabled (auto-fallback % on right of same row)
  window.SCREENS['watch-no-minimap'] = (variantId) => {
    if (variantId === 'before') {
      return watchFrame(`
        ${watchTrackSvg({ chevronY: 56, carY: 132 })}
        <div class="w-pause-old">${ICONS.pause}</div>
        <div class="w-top-old">
          <span style="color:#fff">4.42s</span>
          <span style="color:#fbbf24">16%</span>
          <span style="color:#fbbf24">x1</span>
        </div>
        ${watchSteerBarOld(14, 48)}
        ${pin(1, '现状无小地图开关，始终为旧版三列顶栏。', 'left:8px;top:64px')}
      `, true)
    }

    return watchFrame(`
      ${watchTrackSvg({ chevronY: 64, carY: 132 })}
      <span class="w-pause-new">${ICONS.pause}</span>
      <div class="w-top-new">
        <span class="w-hud-pill"><span>4.42s</span></span>
        <span class="w-hud-pill"><span style="color:#fbbf24">16%</span></span>
      </div>
      ${watchSteerBarNew(14, 48)}
      ${pin(1, '关闭「实时小地图」后，右侧弯道进度轨隐藏，顶部同一行右侧自动补回 16% 进度胶囊（触发 Boost 时临时替换为 Boost）。', 'left:8px;top:52px')}
    `, true)
  }
})()
