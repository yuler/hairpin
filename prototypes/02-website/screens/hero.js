// Row 01 — Header + Hero (above the fold)
(function () {
  const { pin, bars, frame, header } = window.WEB_H

  window.SCREENS['hero'] = function (v) {
    const isPhone = v === 'phone'

    const hdr = header(v, {
      pinNav: !isPhone
        ? { no: 1, note: '点击锚点平滑滚动到对应区块（Sticky 顶栏常驻）', style: 'bottom:-14px;right:-16px;' }
        : null,
      pinCtrl: !isPhone
        ? { no: 2, note: '语言下拉（中/EN/JP）+ Light/Dark 切换 + TestFlight 外链', style: 'bottom:-14px;right:0;', rev: true }
        : null,
      pinMenu: isPhone
        ? { no: 1, note: '点击展开移动端全屏菜单抽屉（含锚点、语言、浅深色，见 04b）', style: 'bottom:-14px;right:0;', rev: true }
        : null,
    })

    const ctaPinNo = isPhone ? 2 : 3
    const demoPinNo = isPhone ? 3 : 4
    const videoPinNo = isPhone ? 4 : 5

    const inner = `
      ${hdr}
      <div class="wp-scroll">
        <div class="hero-grid">
          <div class="hero-copy">
            <span class="ph-tag">● iOS &amp; Apple Watch · TestFlight 开发中</span>
            <div class="hero-title">Hero Title Placeholder<br/>抬腕 30 秒极简漂移</div>
            ${bars(isPhone ? [96, 78] : [92, 84, 62])}
            <div class="hero-ctas">
              <span class="btn btn-pri ${isPhone ? 'btn-block' : ''}">
                ↓ TestFlight 下载 (iOS / Watch)
                ${pin(ctaPinNo, '点击跳转 Apple TestFlight 公开测试页（新标签打开，仅 iOS/watchOS）', 'top:-8px;right:-6px;', true)}
              </span>
              <span class="btn btn-ghost ${isPhone ? 'btn-block' : ''}">
                ⚡ Quick Reaction Demo
                ${pin(demoPinNo, '点击打开 Quick Reaction Demo 试玩弹窗（见 04a 交互流）', 'top:-8px;right:-6px;', true)}
              </span>
            </div>
            <div class="hero-meta">
              <span>仅支持 iOS 17+ / watchOS 10+</span>
              <span>·</span>
              <span>App Store 正式版筹备中</span>
            </div>
          </div>

          <div class="ph-box ph-box-accent video-slot">
            ${pin(videoPinNo, '视频占位区：点击播放/暂停循环演示，右下角静音切换；标注 iOS/Watch 开发中实机录屏', 'top:8px;right:8px;', true)}
            <div class="play-circle">▶</div>
            <div class="ph-label">Video Demo Placeholder (16:10)</div>
            <div class="ph-sub">iOS &amp; Apple Watch 实机录屏 · 开发中占位</div>
            <div class="video-bar">
              <span>0:12 / 0:30</span>
              <span class="video-progress"><i></i></span>
              <span>🔇</span>
            </div>
          </div>
        </div>
      </div>`

    const notes = isPhone
      ? [
          '<strong>顶栏折叠：</strong>保留品牌 + TestFlight 快捷按钮，锚点与语言/主题收入 ☰ 抽屉（04b）。',
          '<strong>主 CTA：</strong>全宽主按钮，点击跳转 TestFlight 下载页。',
          '<strong>次 CTA：</strong>全宽次按钮，点击呼出 Quick Reaction Demo 底部弹窗（04a）。',
          '<strong>Video Demo 占位：</strong>点击播放/静音切换，说明 iOS &amp; Watch 正在开发中。',
        ]
      : [
          '<strong>锚点导航：</strong>点击 Features / Testimonials / FAQ 平滑滚动，Sticky 顶栏常驻。',
          '<strong>全局控件：</strong>语言切换下拉（见 04b）、Light/Dark 即时切换、TestFlight 快捷入口。',
          '<strong>主 CTA：</strong>跳转 TestFlight 下载（明确标注目前仅支持 iOS / Apple Watch）。',
          '<strong>次 CTA：</strong>唤起 Quick Reaction Demo 轻量化试玩 Modal（见 04a）。',
          '<strong>Video Demo 占位：</strong>实机演示视频槽位，标注播放/静音交互与开发中状态。',
        ]

    return frame(v, inner, { notes })
  }
})()
