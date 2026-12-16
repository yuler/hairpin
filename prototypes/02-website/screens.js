// Thin manifest: 3 Rows (Desktop / Tablet / iPhone) × 2 Columns (Style A vs Style B)
(function () {
  window.ROWS = [
    {
      id: 'desktop',
      no: '01',
      title: 'Desktop · 整页长卷',
      notes: [
        '1280px+ 完整一拉到底：Header（无下载按钮）→ Hero（左双 CTA + 右内嵌 Reaction Demo）→ Bento Features → Testimonials → FAQ → 3 列 Footer。',
        '左右并排对比 Style A（极简画廊 Bento）与 Style B（赛道仪表盘网格）。',
      ],
    },
    {
      id: 'tablet',
      no: '02',
      title: 'Tablet · 整页长卷',
      notes: [
        'iPad 竖屏（820px）：保留顶栏锚点与语言/主题，Hero 上下堆叠，Bento 瓦块与评价收束为 2 列，Footer 保持 3 列。',
      ],
    },
    {
      id: 'phone',
      no: '03',
      title: 'iPhone · 整页长卷',
      notes: [
        '移动端（390px）：顶栏仅留 Logo + ☰ 抽屉，Hero 双 CTA 全宽堆叠 + 下方内嵌 Reaction Demo。',
        'Features 采用「1 大 + 2 半宽 + 1 宽」错落 Bento 瓦块，Footer 严格一行两列。',
      ],
    },
  ]

  window.VARIANTS = [
    {
      name: 'A · Editorial Bento（极简画廊风）',
      concept: '留白充裕、柔和圆角卡片与 12 栏错落 Bento 瓦块（7+5 / 5+7），偏 Apple 产品页的轻盈质感。',
      traits: [
        '大圆角卡片 + 宽裕呼吸感留白，视觉重心柔和',
        'Features 采用 7+5 / 5+7 交错 Bento 瓦块（移动端 1 大 + 2 小 + 1 宽）',
        'FAQ 居中收窄阅读宽度，Footer 浅底分区清晰',
      ],
      cls: 'col-style-a',
      meta: 'Style A · Editorial Bento',
      screens: {
        desktop: () => window.SCREENS['style-a-desktop'](),
        tablet: () => window.SCREENS['style-a-tablet'](),
        phone: () => window.SCREENS['style-a-phone'](),
      },
    },
    {
      name: 'B · Telemetry Grid（赛道仪表盘风）',
      concept: '1px 细线硬朗分割、等宽编号 01–04 与无缝拼接 Bento 网格，呼应 Hairpin 漂移遥测与极简街机气质。',
      traits: [
        '1px 细线硬朗区块边界 + 等宽序号（01–04），秩序感极强',
        'Features 采用左跨两行主瓦块 + 右上宽瓦块 + 右下两小块无缝拼接',
        'Hero 右侧 Reaction Demo 呈现硬朗仪表盘质感，Footer 紧凑三列/两列',
      ],
      cls: 'col-style-b',
      meta: 'Style B · Telemetry Grid',
      screens: {
        desktop: () => window.SCREENS['style-b-desktop'](),
        tablet: () => window.SCREENS['style-b-tablet'](),
        phone: () => window.SCREENS['style-b-phone'](),
      },
    },
  ]
})()
