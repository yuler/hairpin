// Hairpin · 04 Phone Control (Phase 1) + Realtime PK (Phase 2) Layout Board
(function () {
  window.ROWS = [
    {
      no: '01',
      title: 'iPhone 首页（新增「手机开跑」）',
      group: '一期 · 手机本机操控（竖屏外壳）',
      notes: [
        '手机本机成为完整游玩入口，发 TestFlight 观察无 Apple Watch 玩家的留存，用数据决定手表是否为硬门槛。',
        '有表用户展示「手机开跑」主卡片 + 「手表开跑 / 手表遥控」双入口；无表用户将手表入口收敛为一行提示。',
      ],
      states: [
        { id: 'home', label: '已配对手表' },
        { id: 'home-nowatch', label: '无手表用户' },
      ],
    },
    {
      no: '02',
      id: 'settings',
      title: '设置（手机操控分组）',
      notes: [
        '新增「手机操控」分组：触屏 / 重力切换（默认触屏）、转向灵敏度、触控区提示开关、CoreHaptics 震动反馈。',
      ],
    },
    {
      no: '03',
      title: '统一横屏比赛页 · 触屏模式',
      group: '一期 · 统一横屏比赛页（触屏 / 重力 / 手表遥控）',
      notes: [
        '手机单玩、手表遥控与二期 PK 共用同一套横屏比赛页（替换 03 的竖屏主屏），仅切换输入源（SteeringFrame）。',
        '触屏映射：左右热区按住转向（按住越久打得越深，松手阻尼回正）、快速短按 = 甩尾起漂（flick）、双侧同时按 = 手刹。',
      ],
      states: [
        { id: 'race-hint', label: '首次热区引导' },
        { id: 'race-steer', label: '按住转向' },
        { id: 'race-flick', label: '短按甩尾起漂' },
        { id: 'race-brake', label: '双侧同时按=手刹' },
      ],
    },
    {
      no: '04',
      title: '统一横屏比赛页 · 重力 & 手表遥控',
      notes: [
        '重力模式沿用手表旋腕逻辑：发车前自动校准 (0,0) 零点、±25° 满舵、快速晃动起漂、点屏任意处手刹。',
        '手表遥控切入同一横屏页，关闭触屏热区，直接消费 16 字节 RemoteControlPacket。',
      ],
      states: [
        { id: 'race-tilt', label: '重力感应模式' },
        { id: 'race-watch', label: '手表遥控模式' },
      ],
    },
    {
      no: '05',
      title: '横屏倒计时、暂停、断连与结算',
      notes: [
        '仅比赛页强制横屏，App 外壳页保持竖屏；暂停页沿用液态玻璃纯图标并支持触屏/重力快切。',
        '手表遥控断连时可一键「改用触屏」热切换输入源继续本局。',
      ],
      states: [
        { id: 'ready-touch', label: '倒计时（触屏）' },
        { id: 'ready-tilt', label: '倒计时 + 零点校准（重力）' },
        { id: 'paused', label: '暂停 + 操控快切' },
        { id: 'disconnected', label: '手表断连热切触屏' },
        { id: 'result', label: '横屏结算' },
      ],
    },
    {
      no: '06',
      title: 'PK 房间：创建 · 加入 · 双方就绪',
      group: '二期 · 1v1 实时 PK（Game Center + 确定性回滚）',
      notes: [
        '基于 Game Center（GKMatch）零服务端实现；4 位房间号映射至 GKMatchRequest.playerGroup，支持复制房间号与 deep link 邀请。',
        '第一版仅支持 iPhone 本机操控（触屏/重力），避免手表→手机→对手多一跳 30–100ms 延迟放大回滚帧数。',
      ],
      states: [
        { id: 'pk-create', label: '创建房间 + 分享链接' },
        { id: 'pk-join', label: '输入房间号加入' },
        { id: 'pk-ready', label: '双方就绪 + 版本校验' },
      ],
    },
    {
      no: '07',
      title: '横屏 1v1 实时对战（有碰撞 + 回滚）',
      notes: [
        '固定步长确定性物理引擎 + 双方互发输入帧（Rollback Netcode），支持车车实体碰撞（OBB 互推 + 震动）。',
        'HUD 中间展示对手实时分数，右上展示 RTT 延迟胶囊（偏高变黄提示）。',
      ],
      states: [
        { id: 'pk-race', label: '并排行驶' },
        { id: 'pk-bump', label: '车车碰撞' },
        { id: 'pk-lag', label: '网络抖动提示' },
        { id: 'pk-result', label: '1v1 胜负结算' },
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
      name: 'Hairpin · iPhone（一期手机操控 + 二期实时 PK）',
      cls: 'col-flow',
      meta: 'iPhone · 393×852（竖屏外壳）/ 852×393（横屏比赛）',
      concept: '竖屏 App 外壳 + 统一横屏比赛页（触屏 / 重力 / 手表遥控共用），二期在此基础上接入 Game Center 1v1 实时碰撞 PK。',
      traits: [
        '一期：左右触屏热区（按压时长转向 + 阻尼回正 + 短按甩尾 + 双按手刹）与重力（±25° 零点校准 + 点屏手刹）设置内可切换',
        '统一横屏：手机单玩、手表遥控与后续 PK 共用同一套横屏 HUD 与渲染器，仅切换输入源',
        '二期：Game Center GKMatch + 4 位房间号/deep link 邀请 + 确定性回滚同步 + 车车碰撞',
      ],
      screens: wireAll(),
    },
  ]
})()
