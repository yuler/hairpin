// Row 01 · 发车格（Daily Touge Home — 采用方案 B）
window.SCREENS = window.SCREENS || {}

window.SCREENS['home'] = function () {
  const { pin, miniTrackSvg } = window.HP

  return `
    <div class="w">
      <div class="w-pad" style="gap:5px;">
        <div class="w-top">
          <span class="w-dim">每日山道 #1215</span>
          <span class="w-mono w-gold">14,820</span>
        </div>
        <div class="w-track-box borderless">
          ${miniTrackSvg(true)}
          ${pin(1, '无边框纯黑赛道剪影，金色标出昨日最佳胎痕线', 'top:4px; left:4px;')}
        </div>
        <div class="w-btn cyan" style="padding:8px 10px;">
          拧表冠 / 点按发车
          ${pin(2, '主操作区前置，旋腕模式下抬腕点按即进 (0,0) 校准', 'top:5px; right:6px;', true)}
        </div>
        <div class="w-top" style="justify-content:center; gap:8px; padding-top:2px;">
          <span class="w-badge cyan">● 表冠精控</span>
          <span class="w-dim" style="font-size:9px;">切换旋腕 ↻</span>
        </div>
      </div>
    </div>
  `
}
