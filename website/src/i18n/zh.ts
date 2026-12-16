import type { Messages } from './types'

export const zh: Messages = {
  nav: {
    features: '特性',
    testimonials: '玩家评价',
    faq: '常见问题',
    menuOpen: '打开导航菜单',
    menuClose: '关闭导航菜单',
    languageLabel: '语言',
    themeLabel: '切换主题',
    dark: '深色',
    light: '浅色',
    backHome: '返回首页',
  },
  hero: {
    eyebrow: '01 // HAIRPIN · IOS & WATCHOS',
    titleLine1: '抬腕即漂，',
    titleLine2: '30 秒极简山道漂移',
    description:
      '专为 Apple Watch 打造的极简 OLED 漂移游戏。用数码表冠或 ±25° 纯单手旋腕切过连续发夹弯，透过 Taptic Engine 感受轮胎抓地力。',
    ctaTestFlight: 'TestFlight 下载 (iOS)',
    ctaWatchVideo: '查看演示视频',
    metaPlatform: 'iOS 17+ / watchOS 10+',
    metaChannel: 'TestFlight',
    testFlightDialogTitle: 'TestFlight 公测即将开放',
    testFlightDialogDesc:
      'iOS 与 Apple Watch 的公开 TestFlight 测试通道正在准备中。欢迎先收藏本页或关注 GitHub 仓库获取首波测试名额。',
    testFlightDialogBadge: '占位提示 · MVP 打磨中',
    testFlightDialogClose: '知道了',
    videoDialogTitle: 'Hairpin 实机演示占位',
    videoDialogDesc: '当前为 Remotion Player 动态占位画面，完整 MVP 实机录屏将随测试版一并上线。',
  },
  demo: {
    title: 'QUICK_REACTION_DEMO',
    badge: 'LIVE INTERACTIVE BLOCK',
    step1: '1. 准备',
    step2: '2. 出发!',
    step3: '3. 成绩',
    idlePrompt: '准备起跑',
    idleHint: '点击区域或按 Space 键开始测试',
    waitingPrompt: '等待绿灯...',
    waitingHint: '稳住别抢跑，变绿瞬间触发',
    goPrompt: '出发！立即点击',
    goHint: '立刻点击或按下 Space 键',
    earlyPrompt: '抢跑了',
    earlyHint: '触发过早 — 点击或按 Space 重试',
    resultLabel: '反应时间',
    resultHint: '点击区域或按 Space 键再来一局',
    bestLabel: '最佳',
    bestEmpty: '-- ms',
    retry: '↻ 重试',
    placeholderNote: '当前为可交互占位组件，后续将替换为游戏核心漂移试玩',
  },
  features: {
    eyebrow: '02 // FEATURES · TELEMETRY BENTO',
    title: '核心特性 · 无缝网格瓦块',
    items: {
      touge: {
        index: '01 · DAILY TOUGE',
        slotTitle: '30s Track Telemetry Slot',
        slotSub: '每日固定种子山道 · 弯心与连击遥测预览',
        name: '30s 每日山道',
        desc: '每天一条固定种子的连续山道。全局自动油门让你专注切弯心、反打与连漂，撞墙不中断，完整跑完 30 秒。',
      },
      controls: {
        index: '02 · INPUT CONTROLS',
        slotTitle: 'Digital Crown & ±25° Wrist Roll Slot',
        slotSub: '双操控解耦 · 零信号互扰',
        name: '表冠精控 & 纯单手旋腕',
        desc: '阻尼自动回正的数码表冠精控模式，以及自动校准零点的 ±25° 单手旋腕通勤模式，各司其职互不干扰。',
      },
      haptics: {
        index: '03 · HAPTICS',
        slotSub: 'Taptic Pulse Slot',
        name: 'Taptic 路感',
        desc: '80–120ms 分层震动节拍反馈胎滑、切弯心与轻蹭护栏，屏蔽系统表冠杂音。',
      },
      hud: {
        index: '04 · OLED HUD',
        slotSub: 'Look-Ahead Slot',
        name: 'OLED 前瞻视野',
        desc: '纯黑高对比赛道配合 25% 弯道前瞻镜头与提前 0.5 秒弯道提示，专为 41/45mm 小屏调校。',
      },
    },
  },
  testimonials: {
    eyebrow: '03 // TESTIMONIALS',
    title: '来自早期 TestFlight 玩家',
    prevAria: '上一条评价',
    nextAria: '下一条评价',
    dotAria: '切换到评价',
    reviews: [
      {
        id: 'driver-01',
        name: 'TestFlight 玩家 #01',
        role: 'Watch Ultra 2 · 表冠',
        initials: '01',
        quote:
          '把数码表冠做成带阻尼自动回正的方向盘手感意外顺滑，原本只想开会前玩 30 秒，结果连刷了五把。',
      },
      {
        id: 'driver-02',
        name: 'TestFlight 玩家 #02',
        role: 'Series 9 · 单手旋腕',
        initials: '02',
        quote:
          '地铁上单手抓扶手、轻转手腕就能甩尾进发夹弯，完全不会误触息屏，通勤摸鱼体验太爽了。',
      },
      {
        id: 'driver-03',
        name: 'TestFlight 玩家 #03',
        role: 'Series 8 · 每日山道',
        initials: '03',
        quote:
          '没有突兀的 Game Over，切中弯心时 Taptic 的清脆震动和极简 OLED 画面非常克制，这才是手表游戏该有的样子。',
      },
    ],
  },
  faq: {
    eyebrow: '04 // FAQ',
    title: '常见问题',
    items: [
      {
        id: 'install',
        question: '如何通过 TestFlight 安装 iOS / Apple Watch 版？',
        answer:
          '在 iPhone 上安装 Apple 官方 TestFlight 应用，待公测开放后点击邀请链接加入 Hairpin，配对的 Apple Watch 将自动同步安装手表端。',
      },
      {
        id: 'devices',
        question: '目前支持哪些 iPhone 与 Apple Watch 机型？',
        answer:
          '支持运行 watchOS 10.0+ 的 Apple Watch（Series 7 及以上、Ultra 系列）以及运行 iOS 17.0+ 的 iPhone，无需硬件双指互点功能。',
      },
      {
        id: 'no-watch',
        question: '没有 Apple Watch 可以在 iPhone 上玩吗？',
        answer:
          '第一阶段 MVP 专注打磨 Apple Watch 原生表冠与旋腕漂移体验；iPhone 伴侣端目前用于配置，后续将支持回放导出与幽灵车同步。',
      },
      {
        id: 'platforms',
        question: '后续会支持 Android 或桌面端吗？',
        answer:
          '现阶段优先把 Apple Watch 的物理手感与震动反馈做到极致，后续路线图已规划伴侣回放与浏览器大屏聚会投屏模式。',
      },
    ],
  },
  footer: {
    colProduct: '产品',
    colLegalSupport: '法律与支持',
    colLegal: '法律条款',
    colSupport: '支持',
    colOthers: '其他',
    linkFeatures: '核心特性',
    linkDemo: '快速反应 Demo',
    linkTestFlight: 'TestFlight (iOS / Watch)',
    linkPrivacy: '隐私政策',
    linkTerms: '服务条款',
    linkHelpFaq: '帮助与 FAQ',
    linkEmailSupport: '邮件支持',
    linkSupportPrefix: '支持',
    linkGithub: 'GitHub',
    linkX: 'X (Twitter)',
    linkPress: '媒体 / 联系',
  },
  legal: {
    updatedLabel: '最后更新：2026 · 占位文本',
    placeholderBanner:
      '本页面为 Hairpin 预发布网站的占位条款内容，将在公开 TestFlight / App Store 正式上线前完善。',
    privacyTitle: '隐私政策',
    privacyEyebrow: 'LEGAL // PRIVACY POLICY',
    privacySections: [
      {
        heading: '1. 数据收集',
        body: 'Hairpin 是一款离线优先的 Apple Watch 游戏。本网站仅在你的浏览器本地保存主题与语言偏好设置。',
      },
      {
        heading: '2. 统计与 Cookie',
        body: '本着陆页不加载第三方广告追踪 Cookie 或跨站追踪 SDK。',
      },
      {
        heading: '3. 联系方式',
        body: '如有任何隐私相关问题，请发邮件至 support@hairpin.app。',
      },
    ],
    termsTitle: '服务条款',
    termsEyebrow: 'LEGAL // TERMS OF SERVICE',
    termsSections: [
      {
        heading: '1. 测试版软件',
        body: 'Hairpin 的 TestFlight 构建版本属于预发布测试软件，按现状提供，仅用于体验与反馈收集。',
      },
      {
        heading: '2. 知识产权',
        body: 'Hairpin 的品牌标识、遥测界面设计与游戏代码均归其原作者所有。',
      },
      {
        heading: '3. 条款更新',
        body: '在正式上架 App Store 前，我们会更新并发布完整的服务条款。',
      },
    ],
  },
}
