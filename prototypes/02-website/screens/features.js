// Row 02 — Features (2x2 Bento / single-column stack on phone)
(function () {
  const { pin, bars, frame, header } = window.WEB_H

  const ITEMS = [
    {
      slot: 'Track Preview Block',
      title: '30s 每日山道 (Daily Touge)',
      widths: [95, 76],
      pin: { no: 1, note: '卡片 Hover 轻微抬起高亮边框；媒体块后续可放微动效/循环动图' },
    },
    {
      slot: 'Crown & Roll Diagram',
      title: '表冠精控 & 单手旋腕',
      widths: [90, 70],
      pin: null,
    },
    {
      slot: 'Taptic Waveform Block',
      title: 'Taptic Engine 抓地力路感',
      widths: [92, 68],
      pin: null,
    },
    {
      slot: 'OLED HUD Preview',
      title: '极简 OLED 视野 + 前瞻镜头',
      widths: [88, 74],
      pin: { no: 2, note: '响应式断点：Desktop/Tablet 2×2 网格，iPhone 折叠为单列左图右文卡片' },
    },
  ]

  window.SCREENS['features'] = function (v) {
    const isPhone = v === 'phone'

    const cards = ITEMS.map((it, idx) => {
      const p = it.pin
        ? pin(it.pin.no, it.pin.note, idx === 3 ? 'bottom:8px;right:8px;' : 'top:8px;right:8px;', true)
        : ''
      return `
        <article class="feat-card">
          ${p}
          <div class="ph-box feat-media">
            <span class="ph-sub">${isPhone ? 'Slot' : it.slot}</span>
          </div>
          <div class="feat-body">
            <div class="feat-name">${it.title}</div>
            ${bars(it.widths)}
          </div>
        </article>`
    }).join('')

    const inner = `
      ${header(v)}
      <div class="wp-scroll">
        <div class="sec-head">
          <span class="sec-eyebrow">Features</span>
          <div class="sec-title">为什么是 Hairpin · 核心特性占位</div>
          ${bars(isPhone ? [90] : [52])}
        </div>
        <div class="feat-grid">
          ${cards}
        </div>
      </div>`

    return frame(v, inner, {
      notes: [
        '<strong>卡片悬停交互：</strong>Desktop 端 Hover 轻微高亮边框并触发占位媒体块预览态；点击无跳转。',
        '<strong>响应式折叠：</strong>Desktop / Tablet 为 2×2 网格；iPhone 端切换为紧凑单列「左占位图 + 右文案」布局。',
      ],
    })
  }
})()
