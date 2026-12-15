// Hairpin · Apple Watch + iPhone Companion Layout Board
(function () {
  window.ROWS = [
    {
      no: '01',
      title: '首页 · 每日山道 / 设置与精选赛道 / 伴侣面板',
      group: '启动与准备',
      notes: [
        'Watch（A01a–d）：全手表壳层内置 watchOS 顶栏 `9:41` 安全区；首页仅留「每日山道」；第二页纯黑设置行统一深色样式（语言、操控、引导与校准、精选赛道）；精选赛道默认 2×2 缩略图 Grid 并支持切换 List。',
        'iPhone（B01a）：状态卡下方全宽智能「在手表上打开」按钮；主题开关仅作用于手机并附「?」提示；表冠/旋腕图标与手表端 1:1 统一。',
      ],
      states: [
        { id: 'home', label: '每日山道（首页）' },
        { id: 'watch-settings', label: '设置与入口（第二页）' },
        { id: 'watch-stages-grid', label: '精选赛道（网格）' },
        { id: 'watch-stages-list', label: '精选赛道（列表）' },
      ],
    },
    {
      no: '02',
      title: '起跑与校准',
      notes: [
        '两种操控模式彻底解耦，底部新增类似鼠标 DPI 的「转向灵敏度」进度条（表冠 0.6x–1.6x / 旋腕 ±35°–±18°）；点按 −/+ 调整时重置/延后倒计时，值持久化并同步 iPhone。',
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
        '极简街机分栏：顶部 20px 固定状态栏（时间 / 分数 / 倍率，位于 watchOS 9:41 时间安全区下方）+ 中央纯黑赛道视窗 + 底部 24px 水平转向/旋腕刻度条（金色段为 20°–55° 甜点区）。',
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
        'NEW BEST 徽章、总分、金色胎痕缩略图、3 格关键指标（最高连击 / 最大侧滑 / 贴弯心）与 1 秒重开 + 切模式按钮。',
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
      concept: '纯黑 OLED 极简街机漂移：每日山道首页 + 设置与精选赛道 + DPI 校准起跑 + 30s 局内分栏 + 胎痕数据结算。',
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
      concept: '极简伴侣面板：智能唤起/连接手表、双向同步语言与操控、仅手机端浅/深色切换，并展示手表回传成绩。',
      traits: [
        '状态卡下方新增全宽智能按钮（未安装跳 Watch App / 待机轻提示 / 前台 Ping）',
        '主题开关仅作用于 iPhone 并附「?」提示，Watch 遵循 watchOS 规范固定纯黑 OLED',
        '操控图标（表冠 / 旋腕）采用 iOS 原生 SF Symbol 风格，与手表设置页 1:1 统一',
      ],
      screens: {
        home: () => window.SCREENS['ios-companion'](),
      },
    },
  ]
})()
