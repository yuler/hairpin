// Row 03 · 局内漂移（采用方案 C · 极简街机分栏）
window.SCREENS = window.SCREENS || {}

function renderRun(state) {
  const { pin, runTrackSvg } = window.HP
  const isWall = state === 'wall'

  return `
    <div class="w">
      <div class="hud-bar-top w-mono">
        <span class="w-cyan">14.2s</span>
        <span>${isWall ? '6,420' : '8,940'}</span>
        <span class="${isWall ? 'w-red' : 'w-gold'}">${isWall ? 'x1' : 'x3'}</span>
      </div>
      <div class="w-stage">
        ${runTrackSvg(state, 'bar')}
        ${isWall
          ? pin(1, '撞墙不中断 30s 对局：倍率变红归零 + 短瞬减速 + 重震，继续跑完', 'top:10px; right:10px;', true)
          : `
            ${pin(1, '顶部固定 26px 状态栏（时间/分数/倍率），零遮挡赛道', 'top:8px; left:10px;')}
            ${pin(2, '镜头前瞻偏移 25% + 弯前 0.5s 蓝箭头预告 + 金色弯心虚线', 'top:54px; right:10px;', true)}
          `
        }
      </div>
      <div class="hud-bar-bottom w-mono">
        <span>L</span>
        <div class="steer-track">
          <div class="steer-sweet"></div>
          <div class="steer-thumb ${isWall ? 'red' : ''}" style="left:${isWall ? '84%' : '68%'};"></div>
        </div>
        <span>R</span>
        ${!isWall ? pin(3, '底部水平转向/旋腕刻度条（金色段为 20°–55° 甜点区）', 'bottom:22px; left:12px;') : ''}
      </div>
    </div>
  `
}

window.SCREENS['run-apex'] = function () { return renderRun('apex') }
window.SCREENS['run-wall'] = function () { return renderRun('wall') }
