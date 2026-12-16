// Thin manifest wiring window.ROWS and window.VARIANTS from window.SCREENS.
(function () {
  window.ROWS = [
    {
      id: 'hero',
      no: '01',
      group: 'Landing Page',
      title: 'Header + Hero',
      notes: [
        '首屏核心目标：说明目前仅支持 iOS / Apple Watch（TestFlight 开发中），提供下载主 CTA 与 Quick Reaction Demo 次 CTA。',
        '右侧/下方放置 Video Demo 占位区，待真机录屏就绪后直接替换。',
        '顶栏常驻 Sticky：Desktop/Tablet 显示锚点 + 语言 + Light/Dark + TestFlight；iPhone 端收纳进汉堡菜单。',
      ],
    },
    {
      id: 'features',
      no: '02',
      group: 'Landing Page',
      title: 'Features',
      notes: [
        '4 张核心特性占位卡（30s 每日山道 / 表冠 & 旋腕 / Taptic 路感 / OLED 极简视野）。',
        'Desktop & Tablet 2×2 网格；iPhone 自动折叠为单列左图右文卡片，降低滚动高度。',
      ],
    },
    {
      id: 'social-footer',
      no: '03',
      group: 'Landing Page',
      title: 'Testimonials + FAQ + Footer',
      notes: [
        '早期 TestFlight 玩家评价占位（Desktop 3 列 / Tablet 2 列 / iPhone 横滑卡片 + 圆点）。',
        'FAQ 手风琴列表，默认展开第一条 TestFlight 安装说明，其余点击展开/收起。',
        'Footer 包含 Product / Legal（Privacy, Terms, Support）/ Others（GitHub, X, Email）及版权栏。',
      ],
    },
    {
      id: 'interactions',
      no: '04',
      group: 'Overlays & Subpages',
      title: 'Key Interactions',
      states: [
        {
          id: 'interactions-demo',
          label: 'Quick Reaction Demo Modal',
          notes: ['由 Hero 次 CTA 触发的轻量化试玩弹窗，仅用占位块标出 Ready → Go! → Result + TestFlight 转化流。'],
        },
        {
          id: 'interactions-nav',
          label: 'Language / Mobile Menu',
          notes: ['Desktop/Tablet 为顶栏语言下拉 + 主题切换；iPhone 为全屏导航抽屉（含锚点、语言、主题、下载）。'],
        },
      ],
    },
    {
      id: 'subpages',
      no: '05',
      group: 'Overlays & Subpages',
      title: 'Legal & Support Subpage',
      notes: [
        'Privacy Policy / Terms of Service / Support 共用同一套文档阅读与联系占位模板。',
        'Desktop 左侧 Sticky TOC；Tablet / iPhone 折叠为顶部章节选择器。',
      ],
    },
  ]

  function wire(variantId) {
    const map = {}
    for (const row of window.ROWS) {
      if (row.states && row.states.length) {
        for (const st of row.states) {
          map[st.id] = () => window.SCREENS[st.id](variantId)
        }
      } else {
        map[row.id] = () => window.SCREENS[row.id](variantId)
      }
    }
    return map
  }

  window.VARIANTS = [
    {
      name: 'A · Desktop',
      concept: '常规宽屏 Landing Page（1280px+）：左右分栏 Hero、2×2 Bento Features、3 列评价与 4 列 Footer。',
      traits: [
        'Sticky 顶栏完整展开锚点、语言下拉、Light/Dark 与 TestFlight 按钮',
        'Hero 左文右视频 2 列结构，Quick Reaction Demo 以居中 Modal 弹出',
        'Legal/Support 子页带左侧 Sticky 目录',
      ],
      cls: 'col-desktop',
      meta: 'Desktop · 1280px+',
      screens: wire('desktop'),
    },
    {
      name: 'B · Tablet',
      concept: '平板竖屏适配（iPad 768–1024px）：保留完整顶栏，Hero 转为上下堆叠，网格收束为 2 列。',
      traits: [
        '顶栏收紧间距但保留锚点与全局控件',
        'Hero 上方文案 + 双 CTA，下方全宽 16:9 Video Demo 占位',
        'Features 与 Testimonials 采用 2 列网格，子页目录收起至顶部',
      ],
      cls: 'col-tablet',
      meta: 'iPad Portrait · 820px',
      screens: wire('tablet'),
    },
    {
      name: 'C · iPhone',
      concept: '移动端单列精简版（390px）：顶栏仅留下载 + 汉堡菜单，卡片紧凑堆叠，Demo 使用底部弹窗。',
      traits: [
        '顶栏锚点与语言/主题全部收入全屏导航抽屉（04b）',
        'Hero 双 CTA 变为全宽上下堆叠按钮，Features 转为左图右文单列',
        'Testimonials 支持单卡横滑 + 分页点，Quick Reaction Demo 采用底部 Sheet 形态',
      ],
      cls: 'col-phone',
      meta: 'iPhone · 390px',
      screens: wire('phone'),
    },
  ]
})()
