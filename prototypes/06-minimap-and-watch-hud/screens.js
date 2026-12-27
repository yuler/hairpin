// Hairpin · 06 Live Mini Map & Watch RunView HUD Before/After Layout Board
(function () {
  window.ROWS = [
    {
      no: '01',
      title: 'iPhone 横屏 · 单人闯关（跑图中 + 3-2-1 倒计时）',
      group: '一 · iPhone 横屏实时小地图（右侧中上部暗色玻璃小卡片）',
      notes: [
        '竖向从下往上（左弯朝左、右弯朝右，零脑内旋转），位于右侧中上部、触屏热区上方，allowsHitTesting(false) 不拦截转向。',
        '全量分层：已跑路段压暗、未跑路段按路面着色（沥青/湿滑/砂石/冰雪）、大曲率急弯橙红发光、加速带青点、玩家金点 + 幽灵车半透明青点。',
        '3-2-1 倒计时即显示，发车前即可预判整段急弯与路面分布；近景/全景视角下均保持显示。',
      ],
      states: [
        { id: 'iphone-solo-run', label: '跑图中（全量小地图）' },
        { id: 'iphone-solo-countdown', label: '3-2-1 倒计时预览' },
      ],
    },
    {
      no: '02',
      title: 'iPhone 横屏 · 1v1 实时 PK（双车定位）',
      notes: [
        '小地图同步显示本机玩家（金色光点）与对手（亮青光点），即使对手拉远出主视野，也能一眼看清领先/落后与前方急弯。',
      ],
      states: [
        { id: 'iphone-pk-run', label: '1v1 PK 对战中' },
      ],
    },
    {
      no: '03',
      title: 'Apple Watch · 跑图上下扩视野 + 右侧极窄弯道进度轨',
      group: '二 · Apple Watch 跑图 HUD 上下扩视野 + 贴边极窄弯道进度轨',
      notes: [
        '顶部：保留 watchOS 右上角系统时间 01:10，下方同一行左放时间/分数胶囊、右放 Boost/状态胶囊（不占第二行高度，消除 ~15pt 死区，去掉通栏黑条，与 >> 箭头彻底分离）。',
        '右侧：改为贴边极窄「弯道进度轨」（仅 2pt 细轨紧贴右表盘边缘，急弯用左/右 4pt 橙色微凸刻度标方向 + 玩家金点/幽灵青点），几乎零干扰主赛道视野；关闭开关时右上胶囊自动补回 %。',
        '底部：L–R 甜区条下沉至距底缘 6pt，改为紧凑悬浮胶囊（去掉通栏黑底与顶部分割线，释放 ~18pt）。',
      ],
      states: [
        { id: 'watch-timetrial', label: '计时赛（实机对比）' },
        { id: 'watch-score', label: '30s 得分 + 状态弹出' },
        { id: 'watch-no-minimap', label: '关闭小地图降级' },
      ],
    },
    {
      no: '04',
      title: '设置页 · 实时小地图双端同步开关',
      group: '三 · 偏好设置同步',
      notes: [
        'HairpinPreferences 新增 showMiniMap（默认开启），iPhone 与 Apple Watch 设置页均提供开关并通过 WatchConnectivity 同步。',
      ],
      states: [
        { id: 'settings-iphone', label: 'iPhone 设置' },
        { id: 'settings-watch', label: 'Watch 设置' },
      ],
    },
  ]

  function wireVariant(variantId) {
    const map = {}
    for (const row of window.ROWS) {
      for (const st of row.states) {
        map[st.id] = () => window.SCREENS[st.id](variantId)
      }
    }
    return map
  }

  window.VARIANTS = [
    {
      name: '现状（Before）',
      cls: 'col-flow col-before',
      meta: '当前线上版本',
      concept: '当前实机效果（含 Watch 实机截图）：无实时小地图；Watch 顶/底被安全区与通栏黑底夹扁，顶部数字与弯道箭头重叠。',
      traits: [
        'iPhone：仅靠主画面 + 0.5s 蓝色弯道箭头预判，连续发夹弯与 PK 远距离对手难以全局感知',
        'Watch 顶部：系统时间占顶，数据栏被压低 ~40pt，4.42s / 16% / x1 与 >> 箭头重叠',
        'Watch 底部：L–R 甜区条悬空 ~24pt 且带通栏黑底分割线，压缩中间赛道有效高度',
      ],
      screens: wireVariant('before'),
    },
    {
      name: '新方案（After）',
      cls: 'col-flow col-after',
      meta: '实时小地图 + Watch 扩视野 HUD',
      concept: 'iPhone 新增竖向全量小地图玻璃卡；Watch 改为右侧贴边极窄「弯道进度轨」+ 顶部同排左右胶囊 + 底部贴缘悬浮甜区条，零干扰且视野大幅扩大。',
      traits: [
        'iPhone 右侧中上部：暗色玻璃竖向小地图（路面色 + 急弯橙红 + 加速带 + 玩家/对手/幽灵点）',
        'Watch 顶部：保留右上角系统时间 01:10，下方同一行左放时间/分数、右放 Boost/状态（空闲隐藏 x1）',
        'Watch 右侧：贴边极窄 2pt 弯道进度轨 + 左/右 4pt 橙色急弯刻度 + 玩家/幽灵点，完全不挡赛道',
        'Watch 底部：甜区条下沉至底缘 6pt 改紧凑悬浮胶囊；设置页提供双端同步开关',
      ],
      screens: wireVariant('after'),
    },
  ]
})()
