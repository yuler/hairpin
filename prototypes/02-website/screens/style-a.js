// Column A — Editorial Bento (Full-page landing page across Desktop / Tablet / iPhone)
(function () {
  const { pin, bars, frame, header, hero, testimonials, faq, footer } = window.WEB_H

  function featuresA(device, pinNo) {
    const isPhone = device === 'phone'
    return `
      <section class="wp-sec">
        <div class="sec-head">
          <span class="sec-eyebrow">Features</span>
          <div class="sec-title">为什么是 Hairpin · 错落 Bento 瓦块</div>
        </div>
        <div class="bento-a">
          ${pin(pinNo, isPhone ? '移动端 Bento 瓦块：1 张大主卡 + 2 张半宽瓦块 + 1 张横幅卡，避免单调均分' : '12 栏错落 Bento 瓦块（上行 7+5、下行 5+7），Hover 轻抬高亮，媒体块可放动效占位', 'top:-8px;right:6px;', true)}

          <article class="b-tile b-span-7 b-m-full">
            <div class="ph-box ph-box-acc b-media b-media-tall">
              <span class="ph-label">Daily Touge Track Slot</span>
              <span class="ph-sub">大宽卡占位 · 30s 连续发卡弯轨迹</span>
            </div>
            <div class="b-name">30s 每日山道 (Daily Touge)</div>
            ${bars([92, 68])}
          </article>

          <article class="b-tile b-span-5 b-m-half">
            <div class="ph-box b-media">
              <span class="ph-sub">${isPhone ? 'Crown Slot' : 'Crown &amp; Roll Diagram'}</span>
            </div>
            <div class="b-name">表冠 &amp; 单手旋腕</div>
            ${bars([88, 62])}
          </article>

          <article class="b-tile b-span-5 b-m-half">
            <div class="ph-box b-media">
              <span class="ph-sub">${isPhone ? 'Taptic Slot' : 'Taptic Waveform Block'}</span>
            </div>
            <div class="b-name">Taptic Engine 路感</div>
            ${bars([86, 60])}
          </article>

          <article class="b-tile b-span-7 b-m-full">
            <div class="ph-box b-media">
              <span class="ph-label">OLED Look-Ahead HUD Slot</span>
              <span class="ph-sub">宽瓦块占位 · 纯黑省电 + 提前 0.5s 弯向预告</span>
            </div>
            <div class="b-name">极简 OLED 视野 + 前瞻镜头</div>
            ${bars([94, 70])}
          </article>
        </div>
      </section>`
  }

  function renderA(device) {
    const isPhone = device === 'phone'
    const base = isPhone ? 4 : 5
    const inner = [
      header(device),
      hero(device, false),
      featuresA(device, base + 1),
      testimonials(device, base + 2, false),
      faq(base + 3, false),
      footer(device, base + 4),
    ].join('')

    const notes = isPhone
      ? [
          '<strong>顶栏：</strong>仅保留 Logo + ☰ 菜单（语言/主题/锚点收入抽屉，不重复放下载按钮）。',
          '<strong>TestFlight 主 CTA：</strong>全宽主按钮直达 TestFlight。',
          '<strong>查看演示视频：</strong>次按钮触发 Video Lightbox 弹窗。',
          '<strong>内嵌 Reaction Demo：</strong>首屏直接可交互试玩（Ready → Go! → Result）。',
          '<strong>Bento 瓦块：</strong>1 大 + 2 半宽 + 1 横幅的错落拼贴。',
          '<strong>评价 / FAQ / Footer：</strong>评价横滑，FAQ 手风琴，Footer 严格一行两列。',
        ]
      : [
          '<strong>Sticky 顶栏：</strong>锚点平滑滚动；右上角仅留语言切换与 Light/Dark，去掉重复下载按钮。',
          '<strong>Hero 双 CTA：</strong>主按钮 TestFlight 下载 + 次按钮「查看演示视频」弹窗。',
          '<strong>内嵌 Reaction Demo：</strong>Hero 右侧默认即为可交互反应测试占位区。',
          '<strong>Editorial Bento：</strong>12 栏 7+5 / 5+7 错落圆角瓦块，留白充裕。',
          '<strong>Footer 一行三列：</strong>直接垂直展示 Product / Legal &amp; Support / Others，无独立侧栏页。',
        ]

    return frame(device, 'style-a', inner, notes)
  }

  window.SCREENS['style-a-desktop'] = () => renderA('desktop')
  window.SCREENS['style-a-tablet'] = () => renderA('tablet')
  window.SCREENS['style-a-phone'] = () => renderA('phone')
})()
