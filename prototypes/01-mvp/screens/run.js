// Row 04 · 局内漂移（左上角液态玻璃暂停按钮 + 极简街机分栏 + 暂停浮层）
window.SCREENS = window.SCREENS || {}

function renderRun(state) {
  const { pin, runTrackSvg } = window.HP
  const isWall = state === 'wall'
  const isPaused = state === 'paused'

  const inner = `
    <div class="w" style="position:relative;">
      <div class="w-watch-nav" style="position:relative;">
        <span class="w-glass-back pause" aria-label="暂停">
          <svg viewBox="0 0 24 24"><rect x="6" y="4" width="4.5" height="16" rx="1.5"/><rect x="13.5" y="4" width="4.5" height="16" rx="1.5"/></svg>
        </span>
        <span class="w-nav-clock w-mono" aria-hidden="true">9:41</span>
        ${state === 'apex'
          ? pin(1, '左上角 watchOS 液态玻璃暂停按钮：独立于赛道交互，屏幕主体留给手刹 / 未来双击氮气，彻底避免误触暂停', 'top:2px; left:28px;')
          : ''}
      </div>
      <div class="hud-bar-top w-mono">
        <span class="w-cyan">14.2s</span>
        <span>${isWall ? '6,420' : '8,940'}</span>
        <span class="${isWall ? 'w-red' : 'w-gold'}">${isWall ? 'x1' : 'x3'}</span>
      </div>
      <div class="w-stage">
        ${runTrackSvg(isWall ? 'wall' : 'apex', 'bar')}
        ${isWall
          ? pin(1, '撞墙不中断 30s 对局：倍率变红归零 + 短瞬减速 + 重震，继续跑完', 'top:10px; right:10px;', true)
          : (state === 'apex'
              ? pin(2, '镜头前瞻偏移 25% + 弯前 0.5s 蓝箭头预告 + 金色弯心虚线；按住屏幕拉手刹，未来双击触发氮气', 'top:48px; right:10px;', true)
              : '')}
      </div>
      <div class="hud-bar-bottom w-mono">
        <span>L</span>
        <div class="steer-track">
          <div class="steer-sweet"></div>
          <div class="steer-thumb ${isWall ? 'red' : ''}" style="left:${isWall ? '84%' : '68%'};"></div>
        </div>
        <span>R</span>
        ${state === 'apex' ? pin(3, '底部水平转向/旋腕刻度条（金色段为 20°–55° 甜点区）', 'bottom:22px; left:12px;') : ''}
      </div>
      ${isPaused
        ? `
          <div class="w-pause-overlay">
            <div class="w-pause-title">已暂停</div>
            <div class="w-pause-actions" style="position:relative;">
              <span class="w-pause-glass-btn primary" aria-label="继续">
                <svg viewBox="0 0 24 24"><path d="M8 5.5v13l11-6.5-11-6.5z" fill="currentColor" stroke="none"/></svg>
              </span>
              <div class="w-pause-subrow">
                <span class="w-pause-glass-btn" aria-label="重开">
                  <svg viewBox="0 0 24 24"><path d="M3 12a9 9 0 1 0 3-6.7L3 8"/><path d="M3 3v5h5"/></svg>
                </span>
                <span class="w-pause-glass-btn danger" aria-label="退出">
                  <svg viewBox="0 0 24 24"><path d="M18 6 6 18M6 6l12 12"/></svg>
                </span>
              </div>
              ${pin(1, 'watchOS 26 标准液态玻璃纯 Icon 暂停浮层：1 大金色继续 (▶) + 2 小玻璃按钮（重开 ↻ / 红色退出 ✕）', 'top:-8px; right:4px;', true)}
            </div>
          </div>
        `
        : ''}
    </div>
  `

  return window.BOARD.frame('watch', inner, { chrome: false })
}

window.SCREENS['run-apex'] = function () { return renderRun('apex') }
window.SCREENS['run-wall'] = function () { return renderRun('wall') }
window.SCREENS['run-paused'] = function () { return renderRun('paused') }
