// Hairpin · Watch Remote Control + iPhone Main Screen Layout Board
(function () {
  window.ROWS = [
    {
      no: '01',
      title: '入口与发车等待（Lobby）',
      group: '连接与发车',
      notes: [
        '双向入口 + 自动握手：iPhone 首页与赛道列表均可发起「手表遥控」，手表首页同步提供「遥控 iPhone」入口；若手表 App 在前台，iPhone 进入发车页时自动唤起手表遥控界面。',
        '通信层基于 WatchConnectivity（20–30Hz 轻量二进制包）并抽象 RemoteControlTransport 协议，无需同一 Wi-Fi、零权限弹窗。',
      ],
      states: [
        { id: 'entry', label: '入口页' },
        { id: 'lobby', label: '发车等待页' },
      ],
    },
    {
      no: '02',
      id: 'ready',
      title: '3-2-1 同步倒计时',
      notes: [
        '两端同步 3-2-1 发车倒计时；旋腕模式在此自动锁定 (0,0) 零点，表冠模式校准增量归零。',
      ],
    },
    {
      no: '03',
      title: '局内实时遥控（30s）',
      group: '实时遥控与氮气循环',
      notes: [
        '复用 RunEngine 30s 每日山道/精选赛道：转向沿用表冠或旋腕，保留自动油门，手表全屏盲按「按住=刹车/手刹」「双击=氮气加速」。',
        '氮气通过漂移（尤其甜点区）充能，攒满后支持屏幕双击（全机型）+ 硬件双指互点（watchOS 11+）释放约 1.5s 爆发加速，同时 iPhone 反向回传 Taptic 震动。',
      ],
      states: [
        { id: 'run-drift', label: '甜点漂移 + 氮气充能' },
        { id: 'run-brake', label: '按住全屏刹车起漂' },
        { id: 'run-nitro', label: '双击氮气冲刺 (1.5s)' },
      ],
    },
    {
      no: '04',
      title: '暂停与断连保护',
      group: '异常与结算',
      notes: [
        '任一端点击 ⏸ 双向同步暂停；若超过 0.8s 未收到手表操控包，iPhone 自动暂停并等待手表重连。',
        '仅在 DEBUG / 无手表时于 iPhone 端提供虚拟按键兜底，方便模拟器开发测试。',
      ],
      states: [
        { id: 'paused', label: '双向暂停浮层' },
        { id: 'disconnected', label: '断连自动暂停 + DEBUG 兜底' },
      ],
    },
    {
      no: '05',
      id: 'result',
      title: '30 秒遥控结算（独立成绩）',
      notes: [
        '遥控模式成绩独立存储（remoteBestRecords），避免大屏视野与氮气加速覆盖手表单机最高分。',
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
      concept: '纯黑 OLED 极简力反馈遥控手柄：表冠/旋腕转向 + 全屏盲按刹车 + 双击/捏指氮气 + 反向 Taptic 路感。',
      traits: [
        '转向复用现有表冠/旋腕模式，保留自动油门降低疲劳',
        '全屏按住（>120ms）刹车起漂，屏幕双击 / watchOS 11 双指互点触发氮气',
        'iPhone 物理引擎实时回传 HapticCue，手表变身带路感反馈的 RC 手柄',
      ],
      screens: wireColumn('watch'),
    },
    {
      name: 'Hairpin · iPhone（主屏赛道）',
      cls: 'col-phone',
      frame: 'phone',
      meta: 'iPhone · 393×852 pt',
      concept: '竖屏大屏主赛道：复用 30s 每日山道引擎，最大化前瞻视野，展示氮气槽/尾焰与独立遥控成绩榜。',
      traits: [
        '竖屏优先：无缝衔接 Companion 首页，适配桌面 MagSafe 支架',
        '20–30Hz WatchConnectivity 接收操控包，超 0.8s 断连自动暂停保护',
        '独立记录 remoteBestRecords，与手表单机最高分彻底隔离',
      ],
      screens: wireColumn('phone'),
    },
  ]
})()
