// Row 04 · Settings (iPhone & Apple Watch synced Live Mini Map toggle)
(function () {
  const { pin, ICONS, phoneFrame, watchFrame } = window.MM

  window.SCREENS['settings-iphone'] = (variantId) => {
    const isAfter = variantId === 'after'
    return phoneFrame(`
      <div class="p-navbar">
        <span class="lg-circle">${ICONS.back}</span>
        <div class="p-nav-center">设置</div>
        <span style="width:36px"></span>
      </div>
      <div class="p-body" style="gap:10px;padding:10px 14px">
        <div class="p-section-label">竞速与辅助</div>
        <div class="p-card" style="gap:0;padding:4px 12px">
          <div class="p-row" style="padding:10px 0">
            <div>
              <div style="font-size:13px;font-weight:700">画面视角</div>
              <div style="font-size:11px;color:var(--ph-dim)">近景（赛中可随时切换）</div>
            </div>
            <span class="p-mono" style="font-size:11px;color:var(--ph-gold);font-weight:700">近景</span>
          </div>
          <div style="height:1px;background:var(--ph-line)"></div>
          <div class="p-row" style="padding:10px 0">
            <div>
              <div style="font-size:13px;font-weight:700">氮气满能自动释放</div>
              <div style="font-size:11px;color:var(--ph-dim)">攒满 100% 自动喷射</div>
            </div>
            <span class="p-toggle off"></span>
          </div>
          ${isAfter ? `
          <div class="p-div"></div>
          <div class="p-row" style="padding:10px 0;position:relative">
            <div>
              <div style="font-size:13px;font-weight:800;color:var(--ph-gold)">实时小地图</div>
              <div style="font-size:11px;color:var(--ph-dim)">显示全程路线、急弯与对手位置（双端同步）</div>
            </div>
            <span class="p-toggle"></span>
            ${pin(1, '新增 HairpinPreferences.showMiniMap（默认 true），通过 WatchConnectivity 双向同步。', 'right:-4px;top:-4px', true)}
          </div>` : ''}
        </div>
        ${!isAfter ? pin(1, '现状：设置页无小地图开关。', 'right:18px;top:168px', true) : ''}
      </div>
    `)
  }

  window.SCREENS['settings-watch'] = (variantId) => {
    const isAfter = variantId === 'after'
    return watchFrame(`
      <div class="w-settings-title">设置</div>
      <div class="w-settings">
        <div class="w-set-row">
          <span>操控方式</span>
          <span style="color:#fbbf24">表冠</span>
        </div>
        <div class="w-set-row">
          <span>自动氮气</span>
          <span class="w-toggle off"></span>
        </div>
        ${isAfter ? `
        <div class="w-set-row highlight" style="position:relative">
          <span style="color:#fbbf24">实时小地图</span>
          <span class="w-toggle"></span>
          ${pin(1, 'Watch 端同步开关：关闭后跑图隐藏右侧小地图，顶部胶囊自动补回进度 %。', 'right:-2px;top:-8px', true)}
        </div>` : `
        <div class="w-set-row">
          <span>深色主题</span>
          <span class="w-toggle"></span>
        </div>`}
      </div>
    `, true)
  }
})()
