// Hairpin · 05 Track Elements Visual Audit & Nitro Boost UX Layout Board
(function () {
  window.ROWS = [
    {
      no: '01',
      title: '赛道元素升级对比 · iPhone 横屏（具象纹理 + 全拼标签）',
      group: '一 · 赛道元素视觉升级（WATER / GRAVEL / ICE 具象化 + 提前出场）',
      notes: [
        '统一全拼标签：WATER / GRAVEL / ICE（告别 GRVL 缩写），砂石换用不规则多边形碎石簇图标。',
        '3 种路面改为完整具象纹理：WATER（积水洼 + 同心水波涟漪 + 水花）、GRAVEL（土路 + 车辙 + 立体碎石块）、ICE（冰晶底 + 护栏积雪边 + 斜向反光带 + 分叉裂纹 + 冰芒）。',
        '闯关出场提前：Lv 5 加速带、Lv 6 水滑、Lv 9 路障，Ch2 起常态化；精选关 S2–S4 同步加入特色元素。',
      ],
      states: [
        { id: 'el-boost', label: '加速带 (Lv 5+)' },
        { id: 'el-wet', label: '水滑 WATER (Lv 6+)' },
        { id: 'el-gravel', label: '砂石 GRAVEL' },
        { id: 'el-ice', label: '冰雪 ICE' },
        { id: 'el-obstacle', label: '路障 Obstacle (Lv 9+)' },
      ],
    },
    {
      no: '02',
      title: '赛道元素升级对比 · Apple Watch 表盘',
      notes: [
        'Watch 右上角同步使用全拼 WATER / GRAVEL / ICE + 碎石块图标，路面同步绘制具象水洼、碎石块与冰裂纹/积雪边。',
      ],
      states: [
        { id: 'w-boost', label: 'Watch 加速带' },
        { id: 'w-wet', label: 'Watch WATER' },
        { id: 'w-gravel', label: 'Watch GRAVEL' },
        { id: 'w-ice', label: 'Watch ICE' },
        { id: 'w-obstacle', label: 'Watch 路障' },
      ],
    },
    {
      no: '03',
      title: 'iPhone 氮气加速 · 触屏模式（底部中偏右大号浮钮）',
      group: '二 · 氮气加速释放交互（iPhone 触屏 / 重力 + Watch 独立模式）',
      notes: [
        '废弃原遥测条里 20pt 高的隐藏小胶囊按钮，改为紧贴底部遥测条右侧的 58×58pt 独立大号 ⚡ NITRO 浮钮（位于中立区不挡赛道视野）。',
        '浮钮区域从 MultiTouchRacePadView 抠出，支持左手按转向的同时右手直接点击氮气，绝不误触。',
      ],
      states: [
        { id: 'nitro-touch-charging', label: '充能中 (65%)' },
        { id: 'nitro-touch-ready', label: '满能脉冲可点 (100%)' },
        { id: 'nitro-touch-active', label: '氮气喷射中' },
      ],
    },
    {
      no: '04',
      title: 'iPhone 氮气加速 · 重力感应模式 & 设置页开关',
      notes: [
        '重力模式中，大号 ⚡ NITRO 浮钮紧贴底部弧形倾角表右侧，并从全屏手刹层抠出热区，点击氮气不再误触发手刹。',
        '设置页新增「氮气满能自动释放」开关（默认关闭），开启后攒满 100% 自动喷射，并同步至 Watch。',
      ],
      states: [
        { id: 'nitro-tilt-ready', label: '重力 · 满能就绪' },
        { id: 'nitro-tilt-active', label: '重力 · 喷射中' },
        { id: 'nitro-settings', label: '设置 · 自动释放开关' },
      ],
    },
    {
      no: '05',
      title: 'Apple Watch 独立模式 · 补齐氮气释放',
      notes: [
        '补齐 Watch 独立游玩模式 (RunView) 的氮气释放：满能后双击表盘即可喷射，同时响应「满能自动释放」开关。',
      ],
      states: [
        { id: 'w-nitro-ready', label: 'Watch 满能双击提示' },
        { id: 'w-nitro-active', label: 'Watch 氮气喷射' },
      ],
    },
  ]

  function wireAll() {
    const map = {}
    for (const row of window.ROWS) {
      for (const st of row.states) {
        map[st.id] = () => window.SCREENS[st.id]()
      }
    }
    return map
  }

  window.VARIANTS = [
    {
      name: 'Hairpin · 赛道元素视觉 & 氮气加速交互',
      cls: 'col-flow',
      meta: 'iPhone 852×393 横屏 / 393×852 竖屏 · Apple Watch 198×242',
      concept: '集中预览 5 种赛道元素在 Dark 画布下的实际对比度，以及 iPhone 触屏/重力 + Watch 独立模式的新版氮气释放方案。',
      traits: [
        '赛道元素：加速带、水滑、砂石、冰雪、路障在 iPhone & Watch 深色路面下的完整对比',
        'iPhone 氮气：底部中偏右 58×58pt 大号浮钮（充能环 + 满能脉冲），从转向/手刹热区抠出防误触',
        'iPhone 刹车：遥测指示条左侧 58×58pt 刹车踏板钮，按住即刹车（红色发光 + 踏板下压），触屏/重力模式通用',
        '偏好开关：设置页新增「氮气满能自动释放」（默认关闭），Watch 独立模式补齐双击释放',
      ],
      screens: wireAll(),
    },
  ]
})()
