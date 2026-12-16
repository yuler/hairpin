// Hairpin · Apple Watch + iPhone Companion Layout Board
(function () {
  window.ROWS = [
    {
      no: '01',
      title: '首页 · 每日山道 / 设置与精选赛道 / 伴侣面板',
      group: '启动与准备',
      notes: [
        'Watch（A01a–d）：全应用对齐 watchOS 26 顶栏规范——一级页（首页/设置）左上角原生标题与 9:41 同高，正文省出一行空间；二级页（精选赛道）左上角液态玻璃返回按钮；设置页「引导与校准」行右侧回显当前灵敏度。',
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
      title: '引导与校准（灵敏度调节）',
      notes: [
        '首次启动走「1/2 选模式 → 2/2 实操与灵敏度」；从设置页再次进入时直达 2/2 实操页（页内可随时切模式）。',
        '转向灵敏度（DPI）从起跑倒计时页迁入此处，直接放在实时转向刻度条下方，边调边试手感，值持久化并同步 iPhone。',
      ],
      states: [
        { id: 'onboarding-mode', label: '1/2 选模式（首次）' },
        { id: 'onboarding-crown', label: '2/2 表冠实操 + 灵敏度' },
        { id: 'onboarding-roll', label: '2/2 旋腕校准 + 灵敏度' },
      ],
    },
    {
      no: '03',
      title: '起跑发车',
      notes: [
        '移除灵敏度干扰项后，起跑页回归极简 3-2-1 倒计时与 (0,0) 零点锁定；左上角液态玻璃返回按钮支持随时取消发车。',
      ],
      states: [
        { id: 'ready-crown', label: '表冠精控发车' },
        { id: 'ready-roll', label: '纯单手 (0,0) 校准' },
      ],
    },
    {
      no: '04',
      title: '局内漂移（30s）',
      group: '核心漂移循环',
      notes: [
        '左上角 watchOS 液态玻璃「⏸」暂停按钮与 9:41 同高，屏幕主体完全留给驾驶操作（按住拉手刹 / 未来双击氮气），彻底避免误触暂停。',
        '暂停浮层提供「继续」主按钮 + 底部并排「重开 ↻」和「退出」；撞墙不中断对局，清零 Combo 并短瞬减速后继续跑完 30s。',
      ],
      states: [
        { id: 'run-apex', label: '甜点区贴弯心 (x3)' },
        { id: 'run-wall', label: '撞墙容错（不中断）' },
        { id: 'run-paused', label: '暂停浮层（继续/重开/退出）' },
      ],
    },
    {
      id: 'result',
      no: '05',
      title: '30 秒结算',
      group: '结算与重开',
      notes: [
        '左上角液态玻璃返回按钮回到来源页（每日山道 / 精选赛道）；底部留给宽敞「再来一局」+「↻」快速切模式。',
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
      concept: '纯黑 OLED 极简街机漂移：统一 watchOS 26 顶栏规范 + 引导校准内调 DPI + 液态玻璃暂停 + 30s 局内分栏 + 胎痕结算。',
      traits: [
        '顶栏统一：一级页左上角标题与 9:41 同高，二级/流程页液态玻璃返回，局内液态玻璃暂停',
        '灵敏度归位：从起跑倒计时迁入「引导与校准」实操页，边调边看实时刻度手感',
        '驾驶与暂停解耦：左上角 ⏸ 暂停，屏幕主体留给手刹与未来双击氮气',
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
