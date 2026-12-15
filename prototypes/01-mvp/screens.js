// Hairpin · Apple Watch + iPhone Companion Layout Board
(function () {
  window.ROWS = [
    {
      id: 'home',
      no: '01',
      title: '首页 · 发车格 / 伴侣面板',
      group: '启动与准备',
      notes: [
        'Watch（A01）：无边框纯黑赛道剪影 + 金色昨日最佳胎痕线，主按钮前置，底部切换「表冠精控 / 纯单手旋腕」。',
        'iPhone（B01）：随画板浅色/深色模式（T 键）联动，单行「左 Label / 右紧凑图标」同步主题（🌙/☀️）、语言（🌐/🇨🇳/🇺🇸）、操控（表冠/旋腕）及手表成绩。',
      ],
    },
    {
      no: '02',
      title: '起跑与校准',
      notes: [
        '两种操控模式彻底解耦，沿用局内顶栏风格无缝过渡：表冠模式提示自动油门、阻尼回正与轻点手刹；旋腕模式自动采样 (0, 0) 零点并限制 ±25° 满舵防息屏。',
      ],
      states: [
        { id: 'ready-crown', label: '表冠精控发车' },
        { id: 'ready-roll', label: '纯单手 (0,0) 校准' },
      ],
    },
    {
      no: '03',
      title: '局内漂移（30s）',
      group: '核心漂移循环',
      notes: [
        '采用原方案 C：顶部 26px 固定状态栏（时间 / 分数 / 倍率）+ 中央纯黑赛道视窗 + 底部 24px 水平转向/旋腕刻度条（金色段为 20°–55° 甜点区）。',
        '全局自动油门（靠入弯漂移阻力或表冠模式轻点手刹自然控速）；撞墙不中断对局，清零 Combo 并短瞬减速后继续跑完 30s。',
      ],
      states: [
        { id: 'run-apex', label: '甜点区贴弯心 (x3)' },
        { id: 'run-wall', label: '撞墙容错（不中断）' },
      ],
    },
    {
      id: 'result',
      no: '04',
      title: '30 秒结算',
      group: '结算与重开',
      notes: [
        '采用原方案 A：NEW BEST 徽章、总分、金色胎痕缩略图、3 格关键指标（最高连击 / 最大侧滑 / 贴弯心）与 1 秒重开 + 切模式按钮。',
      ],
    },
  ]

  function wireWatchScreens() {
    const map = {}
    for (const row of window.ROWS) {
      if (row.states) {
        for (const st of row.states) {
          map[st.id] = () => window.SCREENS[st.id]()
        }
      } else {
        map[row.id] = () => window.SCREENS[row.id]()
      }
    }
    return map
  }

  window.VARIANTS = [
    {
      name: 'Hairpin · Apple Watch',
      cls: 'col-a',
      frame: 'watch',
      meta: 'Watch 41/45mm · 198×242 pt',
      concept: '融合 01(B) 无框胎痕首页 + 02 双模式校准 + 03(C) 极简街机分栏 + 04(A) 胎痕数据结算。',
      traits: [
        '全局自动油门：专注转向与起漂节拍，表冠模式可选轻点手刹控速',
        '信息层级直白：顶栏时间/分数/倍率 + 底栏水平甜点区刻度，开发最稳',
        '30s 每日山道 + 撞墙不中断，完整闭环抬腕即玩',
      ],
      screens: wireWatchScreens(),
    },
    {
      name: 'Hairpin · iPhone 伴侣',
      cls: 'col-b',
      frame: 'phone',
      meta: 'iPhone · 393×852 pt',
      concept: '极简伴侣设置面板：双向同步手表外观/语言/操控，并展示手表同步回传的赛道最佳成绩。',
      traits: [
        '随画板 T 键联动切换深色 OLED / 浅色高反差，单页直观验收双主题',
        '单行左键右值紧凑设置：主题纯图标、语言国旗、操控图标+短字',
        'Watch-First：仅作伴侣与同步，手表端 100% 离线独立可玩',
      ],
      screens: {
        home: () => window.SCREENS['ios-companion'](),
      },
    },
  ]
})()
