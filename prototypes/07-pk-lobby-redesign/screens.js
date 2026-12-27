// Hairpin · 07 Friend PK Lobby Redesign Layout Board
(function () {
  window.ROWS = [
    {
      no: '01',
      title: '创建房间页（房间号图标操作 + Mini Map 赛道入口）',
      group: '好友 PK 房间页重设计',
      notes: [
        '「换号 / 复制 / 分享」统一收为 3 个图标按钮放进房间号卡片右上角，去掉独立按钮行与多余提示条。',
        '第二张「模式 + 赛道」大卡片内置赛道 Mini Map（绿起点 + 红终点 + 弯道轮廓），清晰展示当前模式、19pt 赛道标题与「更换 ›」入口。',
      ],
      states: [
        { id: 'pk-create-daily', label: '默认：30s 漂移分 · 每日山道' },
        { id: 'pk-create-timetrial', label: '已切换：竞速完赛 · L3' },
        { id: 'pk-create-refreshed', label: '刷新房号：30s · S3 发卡连击' },
      ],
    },
    {
      no: '02',
      title: '放大版「选择模式与赛道」弹窗（~88% 近全屏）',
      group: '大号赛道与模式选择器',
      notes: [
        '弹窗从半屏（.medium）放大到近全屏（.large ~88%），字号全面放大，底部固定「确认应用 · 当前选项」主按钮。',
        '顶部采用两张大号模式卡片（「30s 漂移分」vs「竞速完赛」+ 规则说明），下方按模式分别呈现 每日+S1–S4 大列表 或 L1–L10 两列大卡片。',
      ],
      states: [
        { id: 'sheet-score', label: '30s 漂移分（每日 + S1–S4）' },
        { id: 'sheet-timetrial', label: '竞速完赛（关卡 L1–L10）' },
      ],
    },
    {
      no: '03',
      title: '双方就绪页 & 加入房间页（确认所选生效）',
      group: '联机就绪与加入流程',
      notes: [
        '双方就绪页同步升级为同款大号「模式 + 赛道」摘要卡片，对手加入后锁定配置以保证握手稳定。',
        '实现阶段将同步修复 GameCenterMatchManager 握手房主判定 Bug：以建房者意图为准，确保房主选定的模式与赛道不会在握手时被加入方默认配置覆盖。',
      ],
      states: [
        { id: 'pk-ready-host', label: '双方就绪（房主视角）' },
        { id: 'pk-ready-guest', label: '双方就绪（加入方视角）' },
        { id: 'pk-join', label: '输入房间号加入' },
      ],
    },
  ]

  function wireAll() {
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
      name: 'Hairpin · 好友 PK 大厅重设计（Liquid Glass）',
      cls: 'col-flow',
      meta: 'iPhone · 393×852 · 支持右上角切换深/浅色模式',
      concept: '放大「赛道与模式」入口及近全屏选择弹窗，外置「换一个房间号」，并明确展示 30s 漂移分与竞速完赛状态，解决“看不清”与“选完不生效”问题。',
      traits: [
        '创建房间页：房间号右上角一键「换一个」，下方独立大号「模式 + 赛道」卡片直达选择器',
        '大号选择弹窗：近全屏 .large 高度，两张大号模式卡 + 大字赛道列表/两列关卡网格 + 底部「确认应用」',
        '双方就绪页：同款大号摘要卡确认房主配置已锁定，落地代码时同步修复房主握手权威 Bug',
      ],
      screens: wireAll(),
    },
  ]
})()
