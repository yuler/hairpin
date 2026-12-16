// Finalized Telemetry Grid manifest: 1 Row (Full-Page Landing) × 3 Columns (Desktop / Tablet / iPhone)
(function () {
  window.ROWS = [
    {
      id: 'landing',
      no: '01',
      title: 'Landing Page · 整页长卷',
      notes: [
        '定稿风格：Telemetry Grid（赛道仪表盘风 + 适度圆角），完整一拉到底。',
        'Header 去掉右上角下载按钮；Hero 去掉开发中徽章，左侧为 TestFlight + 查看视频双 CTA，右侧/下方直接内嵌 Quick Reaction Demo。',
        'Features 为 1px 细线无缝 Bento 网格（等宽序号 01–04）；Footer 为 PC/Tablet 一行三列、iPhone 一行两列。',
      ],
    },
  ]

  window.VARIANTS = [
    {
      name: 'A · Desktop',
      concept: '1280px+ 宽屏定稿：1px 细线区块与圆角无缝 Bento 网格，左侧跨两行主瓦块 + 右侧错落瓦块。',
      traits: [
        'Sticky 顶栏仅留锚点 + 语言下拉 + Light/Dark（无重复下载按钮）',
        'Hero 左文双 CTA + 右侧内嵌 Quick Reaction Demo 仪表块',
        'Footer 一行三列垂直平铺 Product / Legal & Support / Others',
      ],
      cls: 'col-desktop',
      meta: 'Desktop · 1280px+',
      screens: {
        landing: () => window.SCREENS['style-b-desktop'](),
      },
    },
    {
      name: 'B · Tablet',
      concept: 'iPad 竖屏（820px）：保留完整顶栏与三列 Footer，Hero 上下堆叠，Bento 与评价收束为 2 列。',
      traits: [
        '顶栏收紧间距，保留锚点与全局控件',
        'Hero 上方文案双 CTA + 下方全宽 Quick Reaction Demo',
        'Bento 瓦块采用 1 宽 + 2 小 + 1 宽结构，Footer 保持一行三列',
      ],
      cls: 'col-tablet',
      meta: 'iPad Portrait · 820px',
      screens: {
        landing: () => window.SCREENS['style-b-tablet'](),
      },
    },
    {
      name: 'C · iPhone',
      concept: '移动端（390px）：顶栏极简收纳，全宽双 CTA + 内嵌 Demo，Bento 错落排布，Footer 严格一行两列。',
      traits: [
        '顶栏仅留 Logo + ☰ 抽屉（锚点、语言、Light/Dark 收纳其中）',
        'Features 为 1 主块 + 2 并列小块 + 1 宽块，拒绝单调均分',
        'Footer 一行两列（Product / Legal / Support / Others）直接展示',
      ],
      cls: 'col-phone',
      meta: 'iPhone · 390px',
      screens: {
        landing: () => window.SCREENS['style-b-phone'](),
      },
    },
  ]
})()
