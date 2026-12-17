// Row 01 (iPhone landscape) & Row 02 (Apple Watch): All 5 track elements with vivid figurative textures & full-word HUD badges
(function () {
  const { pin, ICONS, landFrame, watchFrame, landTrackSvg, watchTrackSvg, landHud, bottomTouchDock } = window.EN

  // --- Row 01: iPhone Landscape Track Elements ---
  window.SCREENS['el-boost'] = () => landFrame(`
    ${landTrackSvg({ boostPad: true, carAngle: 16 })}
    ${landHud('touch', '<span class="surf-pill wet" style="color:#38bdf8;border-color:rgba(56,189,248,0.8)">⚡ BOOST</span>', false)}
    ${bottomTouchDock(66, 'SWEET 31°', 'charging', 0.45)}
    ${pin(1, '加速带 (Boost Pad)：青色发光甲板 + 3 道向前脉冲箭头。计划提前到 Lv 5 首次体验。', 'left:348px;top:92px')}
  `)

  window.SCREENS['el-wet'] = () => landFrame(`
    ${landTrackSvg({ surface: 'wet', carAngle: 22 })}
    ${landHud('touch', `<span class="surf-pill wet">${ICONS.water}WATER</span>`, false)}
    ${bottomTouchDock(70, 'SWEET 36°', 'charging', 0.62)}
    ${pin(1, '水滑路面 (WATER)：全拼标签 + 水滴图标；路面铺满大中小 10 处不规则有机积水洼（带弯月高光与边缘水痕）+ 湿胎压痕 + 车尾水花。计划提前到 Lv 6 首次体验。', 'left:348px;top:92px')}
  `)

  window.SCREENS['el-gravel'] = () => landFrame(`
    ${landTrackSvg({ surface: 'gravel', carAngle: 24 })}
    ${landHud('touch', `<span class="surf-pill gravel">${ICONS.gravel}GRAVEL</span>`, false)}
    ${bottomTouchDock(72, 'SWEET 38°', 'charging', 0.54)}
    ${pin(1, '砂石路面 (GRAVEL)：全拼标签 + 不规则多边形碎石簇图标；路面改为暖灰褐土底 + 两侧浅色车辙印 + 大中小不规则多边形石块（带高光与阴影）。', 'left:348px;top:92px')}
  `)

  window.SCREENS['el-ice'] = () => landFrame(`
    ${landTrackSvg({ surface: 'ice', carAngle: 28 })}
    ${landHud('touch', `<span class="surf-pill ice">${ICONS.ice}ICE</span>`, false)}
    ${bottomTouchDock(74, 'SWEET 44°', 'charging', 0.78)}
    ${pin(1, '冰雪路面 (ICE)：全拼标签 + 雪花图标；去掉冰裂纹，改为冰晶蓝底 + 护栏波浪积雪边 + 大小不一的 12 枚六角雪花与细碎雪点。', 'left:348px;top:92px')}
  `)

  window.SCREENS['el-obstacle'] = () => landFrame(`
    ${landTrackSvg({ obstacle: true, carAngle: 18 })}
    ${landHud('touch', '<span class="surf-pill hazard">⚠ 路障</span>', false)}
    ${bottomTouchDock(62, '28°', 'charging', 0.40)}
    ${pin(1, '路障 (Obstacle)：外圈红晕 + 亮红圆体 + 金边 + 高对比白色 X。计划从 Lv 31 提前到 Lv 9 首次体验，Ch2 起常态化出现。', 'left:348px;top:118px')}
  `)

  // --- Row 02: Apple Watch Track Elements ---
  const watchHud = (tagHtml) => `
    <div class="w-top">
      <span style="color:#fff">14.8s</span>
      ${tagHtml}
    </div>
    <div class="w-bottom">
      <div class="w-steer-bar">
        <div class="w-sweet" style="left:14%;width:22%"></div>
        <div class="w-sweet" style="left:64%;width:22%"></div>
        <div class="w-thumb" style="left:72%"></div>
      </div>
    </div>`

  window.SCREENS['w-boost'] = () => watchFrame(`
    ${watchTrackSvg({ boostPad: true })}
    ${watchHud('<span class="w-surf-tag boost">⚡ BOOST</span>')}
  `)

  window.SCREENS['w-wet'] = () => watchFrame(`
    ${watchTrackSvg({ surface: 'wet' })}
    ${watchHud(`<span class="w-surf-tag wet">${ICONS.water}WATER</span>`)}
  `)

  window.SCREENS['w-gravel'] = () => watchFrame(`
    ${watchTrackSvg({ surface: 'gravel' })}
    ${watchHud(`<span class="w-surf-tag gravel">${ICONS.gravel}GRAVEL</span>`)}
  `)

  window.SCREENS['w-ice'] = () => watchFrame(`
    ${watchTrackSvg({ surface: 'ice' })}
    ${watchHud(`<span class="w-surf-tag ice">${ICONS.ice}ICE</span>`)}
  `)

  window.SCREENS['w-obstacle'] = () => watchFrame(`
    ${watchTrackSvg({ obstacle: true })}
    ${watchHud('<span class="w-surf-tag hazard">⚠ 路障</span>')}
  `)
})()
