// Hairpin · Watch Remote Control + iPhone Main Screen Layout Board (v2 Liquid Glass)
(function () {
  window.ROWS = [
    {
      no: '01',
      title: '首页 · 独立设置 · 发车等待',
      group: '入口、设置与连接',
      notes: [
        'iPhone 全站顶栏统一采用 iOS 26 液态玻璃 Navigation Bar（返回 ‹、设置 ⚙、在线状态胶囊）。',
        'iPhone 首页精简为并排两大「Button + Icon」模式入口（手表开跑 / 手表遥控 iPhone 主屏）+ 赛道列表；原 01-mvp 设置卡片整体迁入独立「设置」页，统一管理 Watch 与 iPhone（主题? / 语言 / 表冠旋腕 / 灵敏度）。',
      ],
      states: [
        { id: 'entry', label: '首页（双模式）' },
        { id: 'settings', label: '独立设置（双端）' },
        { id: 'lobby', label: '遥控发车等待' },
      ],
    },
    {
      no: '02',
      id: 'ready',
      title: '全屏 3-2-1 同步倒计时',
      notes: [
        'iPhone 赛道全屏铺满（零上下白边），浮层液态玻璃顶栏直接悬浮于赛道上方；旋腕模式在此自动锁定 (0,0) 零点。',
      ],
    },
    {
      no: '03',
      title: '全屏局内遥控（30s）',
      group: '实时遥控与氮气循环',
      notes: [
        '复用 RunEngine 30s 山道：表冠/旋腕转向 + 自动油门；手表全屏按住=刹车/手刹，屏幕双击/watchOS 11 捏指=1.5s 氮气爆发。',
        'iPhone 全屏无白边渲染，顶部悬浮液态玻璃 ⏸ / 倒计时 / 分数胶囊，底部极简液态玻璃遥测条。',
      ],
      states: [
        { id: 'run-drift', label: '甜点漂移 + 氮气充能' },
        { id: 'run-brake', label: '按住刹车起漂' },
        { id: 'run-nitro', label: '双击氮气冲刺' },
      ],
    },
    {
      no: '04',
      title: '暂停与断连保护（液态玻璃纯图标）',
      group: '异常与结算',
      notes: [
        '双端统一对齐 01-mvp 液态玻璃纯 Icon 语言，大幅精简文字：暂停为「1 大金色 ▶ + 2 小 ↻ / 红色 ✕」，断连仅保留「断连图标 + 1 行短状态 + ↻ / ✕」。',
        'iPhone DEBUG 模式下仅在右下角保留一个小液态玻璃 🎮 图标切换虚拟手柄。',
      ],
      states: [
        { id: 'paused', label: '液态玻璃暂停' },
        { id: 'disconnected', label: '断连保护' },
      ],
    },
    {
      no: '05',
      id: 'result',
      title: '30 秒遥控结算（独立成绩）',
      notes: [
        '顶部液态玻璃 Navigation Bar（返回 ‹ + 新纪录徽章），遥控成绩独立落盘 remoteBestRecords。',
      ],
    },
  ]

  function wireColumn(prefix) {
    const map = {}
    for (const row of window.ROWS) {
      if (row.states) {
        for (const st of row.states) {
          map[st.id] = () => window.SCREENS[`${prefix}-${st.id}`]()
        }
      } else {
        map[row.id] = () => window.SCREENS[`${prefix}-${row.id}`]()
      }
    }
    return map
  }

  window.VARIANTS = [
    {
      name: 'Hairpin · Apple Watch（遥控器）',
      cls: 'col-watch',
      frame: 'watch',
      meta: 'Watch 41/45mm · 198×242 pt',
      concept: '纯黑 OLED 极简力反馈遥控手柄：液态玻璃顶栏与暂停图标对齐 01-mvp，全屏盲按刹车 + 双击/捏指氮气。',
      traits: [
        '首页保留手表开跑 + 右下角液态玻璃遥控图标一键切入',
        '全屏按住刹车、双击/watchOS 11 双指互点触发 1.5s 氮气',
        '暂停与断连浮层严格对齐 01-mvp 液态玻璃纯图标（▶ / ↻ / ✕）',
      ],
      screens: wireColumn('watch'),
    },
    {
      name: 'Hairpin · iPhone（主屏赛道）',
      cls: 'col-phone',
      frame: 'phone',
      meta: 'iPhone · 393×852 pt',
      concept: 'iOS 26 液态玻璃 Navigation Bar + 双模式首页 + 独立设置页 + 100% 全屏无白边赛道。',
      traits: [
        '全站顶部按钮统一收口至液态玻璃 Navigation Bar',
        '首页并排「手表开跑 / 手表遥控」双模式 Button+Icon，设置抽离为独立页',
        '赛道全屏铺满至灵动岛与 Home Indicator，暂停/断连同步液态玻璃纯图标',
      ],
      screens: wireColumn('phone'),
    },
  ]
})()
