// Column B — Telemetry Grid (Full-page landing page across Desktop / Tablet / iPhone)
(function () {
  const { pin, bars, frame, header, hero, testimonials, faq, footer } = window.WEB_H

  function featuresB(device, pinNo) {
    const isPhone = device === 'phone'
    return `
      <section class="wp-sec">
        <div class="sec-head">
          <span class="sec-eyebrow">02 // FEATURES · TELEMETRY BENTO</span>
          <div class="sec-title">核心特性 · 无缝网格瓦块</div>
        </div>
        <div style="position:relative;">
          ${pin(pinNo, isPhone ? '移动端圆角无缝 1px 细线瓦块：1 主块 + 2 并列小块 + 1 宽块' : '1px 细线圆角无缝 Bento 网格：左跨两行主瓦块 + 右上宽瓦块 + 右下 2 小瓦块，带等宽序号 01–04', 'top:-8px;right:6px;', true)}
          <div class="bento-b">

          <article class="bt-cell bt-tall">
            <span class="bt-idx">01 · DAILY TOUGE</span>
            <div class="ph-box ph-box-acc bt-media">
              <span class="ph-label">30s Track Telemetry Slot</span>
              <span class="ph-sub">左侧纵向主瓦块 · 赛道与连击预览</span>
            </div>
            <div class="b-name">30s 每日山道</div>
            ${bars([94, 76])}
          </article>

          <article class="bt-cell bt-wide">
            <span class="bt-idx">02 · INPUT CONTROLS</span>
            <div class="ph-box bt-media">
              <span class="ph-label">Digital Crown &amp; ±25° Wrist Roll Slot</span>
              <span class="ph-sub">宽幅瓦块 · 双操控解耦示意</span>
            </div>
            <div class="b-name">表冠精控 &amp; 纯单手旋腕</div>
            ${bars([90, 64])}
          </article>

          <article class="bt-cell">
            <span class="bt-idx">03 · HAPTICS</span>
            <div class="ph-box bt-media">
              <span class="ph-sub">${isPhone ? 'Taptic' : 'Taptic Pulse Slot'}</span>
            </div>
            <div class="b-name">Taptic 路感</div>
            ${bars([86, 62])}
          </article>

          <article class="bt-cell">
            <span class="bt-idx">04 · OLED HUD</span>
            <div class="ph-box bt-media">
              <span class="ph-sub">${isPhone ? 'OLED' : 'Look-Ahead Slot'}</span>
            </div>
            <div class="b-name">OLED 前瞻视野</div>
            ${bars([84, 58])}
          </article>
          </div>
        </div>
      </section>`
  }

  function renderB(device) {
    const isPhone = device === 'phone'
    const base = isPhone ? 4 : 5
    const inner = [
      header(device),
      hero(device, true),
      featuresB(device, base + 1),
      testimonials(device, base + 2, true),
      faq(base + 3, true),
      footer(device, base + 4),
    ].join('')

    const notes = isPhone
      ? [
          '<strong>硬朗仪表盘风：</strong>1px 细线分割各区块，等宽序号 01–04 强化赛车/遥测气质。',
          '<strong>顶栏与 Hero：</strong>去掉顶栏下载与开发中徽章，首屏直接展示双 CTA + 内嵌 Reaction Demo。',
          '<strong>无缝网格 Bento：</strong>1 主块 + 2 并列小块 + 1 宽块，紧凑清晰。',
          '<strong>Footer 一行两列：</strong>直接平铺全部 Product / Legal / Support / Others 链接。',
        ]
      : [
          '<strong>赛道仪表盘网格风：</strong>小圆角、1px 细线区块分割、等宽编号 01–04，呼应 Hairpin 极简漂移气质。',
          '<strong>Hero 遥测区：</strong>左文双 CTA（TestFlight + 查看视频）+ 右侧内嵌 Quick Reaction Demo 仪表块。',
          '<strong>无缝拼接 Bento：</strong>左跨两行主瓦块 + 右上宽瓦块 + 右下两小块，层次分明。',
          '<strong>Footer 一行三列：</strong>垂直三列平铺全部法律、支持与外链，无需独立侧栏页。',
        ]

    return frame(device, 'style-b', inner, notes)
  }

  window.SCREENS['style-b-desktop'] = () => renderB('desktop')
  window.SCREENS['style-b-tablet'] = () => renderB('tablet')
  window.SCREENS['style-b-phone'] = () => renderB('phone')
})()
