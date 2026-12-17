// Friend PK Lobby Redesign screens:
// Row 01: Create Room (Daily 30s default / Time Trial switched / Room code refreshed)
// Row 02: Enlarged Track & Mode Picker Sheet (~88% height, 30s Drift Score vs Time Trial)
// Row 03: Ready Room (Host & Guest views) + Join Room
(function () {
  const { pin, ICONS, phoneFrame, nav } = window.PKH

  const codeDigits = (digits, opts = {}) => `
    <div class="pk-code-lg">
      ${digits.map((d, i) => {
        const cls = [
          'p-mono',
          d === '' ? 'empty' : '',
          opts.fresh ? 'fresh' : '',
          opts.cur === i ? 'cur' : '',
        ].filter(Boolean).join(' ')
        return `<span class="${cls}">${d || '·'}</span>`
      }).join('')}
    </div>`

  const MINI_PATHS = {
    daily: {
      d: 'M 26 56 C 58 56, 70 20, 108 22 C 142 24, 134 60, 174 58 C 210 56, 206 18, 248 22 C 276 25, 294 46, 306 42',
      start: [26, 56],
      end: [306, 42],
      tag: '16 弯',
    },
    timetrial: {
      d: 'M 24 60 L 76 58 C 108 56, 114 16, 86 18 C 60 20, 134 46, 170 46 C 212 46, 204 16, 246 18 C 280 20, 276 56, 308 54',
      start: [24, 60],
      end: [308, 54],
      tag: '1.1km',
    },
    hairpin: {
      d: 'M 24 58 C 62 58, 66 16, 92 18 C 118 20, 112 60, 146 58 C 178 56, 172 16, 204 18 C 234 20, 228 60, 262 56 C 284 54, 292 28, 308 24',
      start: [24, 58],
      end: [308, 24],
      tag: '18 弯 · 发卡',
    },
  }

  function miniMapSvg(variant, isGold) {
    const spec = MINI_PATHS[variant] || MINI_PATHS.daily
    const stroke = isGold ? 'var(--ph-gold)' : 'var(--ph-cyan)'
    return `
      <div class="pk-minimap-box">
        <svg viewBox="0 0 332 78" preserveAspectRatio="xMidYMid meet" aria-hidden="true">
          <path d="${spec.d}" fill="none" stroke="color-mix(in srgb, var(--ph-fg) 22%, transparent)" stroke-width="11" stroke-linecap="round" stroke-linejoin="round" />
          <path d="${spec.d}" fill="none" stroke="${stroke}" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round" />
          <circle cx="${spec.start[0]}" cy="${spec.start[1]}" r="4.5" fill="#30d158" />
          <circle cx="${spec.end[0]}" cy="${spec.end[1]}" r="4.5" fill="#ff453a" />
        </svg>
        <div class="pk-minimap-legend">
          <span><i style="background:#30d158"></i>起</span>
          <span><i style="background:#ff453a"></i>终</span>
          <span class="p-mono">${spec.tag}</span>
        </div>
      </div>`
  }

  function createRoomBase({
    digits,
    freshCode = false,
    mode = 'score', // 'score' | 'timetrial'
    mapVariant = 'daily',
    trackTitle,
    trackMeta,
    showPins = false,
  }) {
    const isGold = mode === 'timetrial'
    const modeLabel = isGold ? '竞速完赛' : '30s 漂移分'
    const modeIcon = isGold ? ICONS.flag : ICONS.flame
    return `
      ${nav('好友 PK')}
      <div class="p-body" style="gap:13px">
        <div class="pk-card">
          <div class="pk-room-head">
            <span class="pk-room-label">房间号</span>
            <div class="pk-room-actions">
              <span class="pk-icon-btn" title="换一个房间号" aria-label="换一个房间号">${ICONS.refresh}</span>
              <span class="pk-icon-btn" title="复制邀请" aria-label="复制邀请">${ICONS.copy}</span>
              <span class="pk-icon-btn cyan" title="分享链接" aria-label="分享链接">${ICONS.share}</span>
            </div>
          </div>
          ${codeDigits(digits, { fresh: freshCode })}
          ${showPins ? pin(1, '「换号 / 复制 / 分享」统一收成 3 个图标按钮放在房间号卡片右上角，不额外占一行，给下方赛道卡片与 Mini Map 留出充足空间。', 'right:-4px;top:-8px', true) : ''}
        </div>

        <div class="pk-stage-entry${isGold ? ' gold' : ''}">
          <div class="pk-stage-top">
            <span class="pk-mode-badge${isGold ? ' gold' : ''}">${modeIcon}${modeLabel}</span>
            <span class="pk-rule-tag">1v1 · 有碰撞</span>
          </div>
          ${miniMapSvg(mapVariant, isGold)}
          <div class="pk-stage-main">
            <div>
              <div class="pk-stage-title">${trackTitle}</div>
              <div class="pk-stage-sub">${trackMeta}</div>
            </div>
            <span class="pk-change-cta${isGold ? ' gold' : ''}">更换${ICONS.chevronRight}</span>
          </div>
          ${showPins ? pin(2, '大号赛道入口卡片内置赛道 Mini Map（绿起点 + 红终点），清晰展示模式标签、19pt 赛道标题与「更换 ›」按钮，点整张卡均可打开大弹窗。', 'right:-4px;top:-8px', true) : ''}
        </div>

        <div class="pk-player-row">
          <span class="pk-av gold">Y</span>
          <div style="flex:1;min-width:0">
            <div style="font-size:15px;font-weight:800">你<span class="pk-host-tag">房主</span></div>
            <div style="font-size:12px;color:var(--ph-dim)">赛道与模式由房主决定</div>
          </div>
          <span class="pk-dot-live"></span>
        </div>

        <div class="pk-player-row dim">
          <span class="pk-av muted">?</span>
          <div style="flex:1;min-width:0">
            <div style="font-size:14.5px;font-weight:700;color:var(--ph-dim)">等待对手加入…</div>
          </div>
          <span style="font-size:12px;color:var(--ph-dim);font-weight:700">匹配中</span>
        </div>
      </div>`
  }

  // ===== Row 01: Create Room states =====

  window.SCREENS['pk-create-daily'] = () => phoneFrame(
    createRoomBase({
      digits: ['4', '8', '2', '7'],
      mode: 'score',
      mapVariant: 'daily',
      trackTitle: '每日山道 #1217',
      trackMeta: '4→3→2 车道 · 今日同种子',
      showPins: true,
    }),
    true,
  )

  window.SCREENS['pk-create-timetrial'] = () => phoneFrame(
    createRoomBase({
      digits: ['4', '8', '2', '7'],
      mode: 'timetrial',
      mapVariant: 'timetrial',
      trackTitle: 'L3 · 发卡入门',
      trackMeta: '关卡赛道 · 先冲线获胜',
    }) + pin(1, '切换为「竞速完赛 · L3 发卡入门」后，模式徽章、Mini Map 轮廓与赛道标题直接同步刷新，房间号卡片保持清爽无多余提示条。', 'right:12px;top:248px', true),
    true,
  )

  window.SCREENS['pk-create-refreshed'] = () => phoneFrame(
    createRoomBase({
      digits: ['9', '1', '5', '3'],
      freshCode: true,
      mode: 'score',
      mapVariant: 'hairpin',
      trackTitle: 'S3 · 发卡连击',
      trackMeta: '4→3→2 车道 · 连续发卡弯',
    }) + pin(1, '点击右上角刷新图标仅更新 4 位房间号并重启匹配，保留当前已选的模式、赛道与 Mini Map。', 'right:12px;top:128px', true),
    true,
  )

  // ===== Row 02: Enlarged Track & Mode Picker Sheet (~88% height) =====

  function pickerSheet({ mode }) {
    const isScore = mode === 'score'
    const scoreTracks = [
      { badge: '今日', daily: true, name: '每日山道 #1217', meta: '4→3→2 车道 · 每日固定同种子', selected: true },
      { badge: 'S1', name: '宽道热身', meta: '5→4 车道 · 流畅高速 S 弯' },
      { badge: 'S2', name: '经典山道', meta: '4→3 车道 · 均衡节奏基准' },
      { badge: 'S3', name: '发卡连击', meta: '4→3→2 车道 · 高密连续发卡弯' },
      { badge: 'S4', name: '极限窄道', meta: '3→2 车道 · 高风险贴墙火花' },
    ]
    const levels = [
      { tag: 'L1', name: '初入山道', meta: '850m · 缓弯' },
      { tag: 'L2', name: '缓弯节奏', meta: '980m · S 弯' },
      { tag: 'L3', name: '发卡入门', meta: '1.1km · 发卡弯', selected: true },
      { tag: 'L4', name: '窄道试炼', meta: '1.2km · 缩道' },
      { tag: 'L5', name: '连续钟摆', meta: '1.3km · 连漂' },
      { tag: 'L6', name: '氮气直道', meta: '1.4km · 加速带' },
      { tag: 'L7', name: '加速弯心', meta: '1.5km · 贴弯' },
      { tag: 'L8', name: '峡谷急弯', meta: '1.6km · 窄道' },
    ]

    return `
      ${createRoomBase({
        digits: ['4', '8', '2', '7'],
        mode: isScore ? 'score' : 'timetrial',
        trackTitle: isScore ? '每日山道 #1217' : 'L3 · 发卡入门',
        trackMeta: isScore ? '4→3→2 车道 · 今日同种子' : '关卡赛道 · 先冲线获胜',
      })}
      <div class="pk-sheet-backdrop">
        <div class="pk-sheet">
          <div class="pk-sheet-grabber"></div>
          <div class="pk-sheet-header">
            <div class="pk-sheet-title">选择模式与赛道</div>
            <span class="lg-circle sm" aria-label="关闭">${ICONS.close}</span>
          </div>

          <div class="pk-sheet-body">
            <div style="position:relative">
              <div class="pk-sec-head">
                <span class="pk-sec-label">1. 对战模式</span>
                <span class="pk-sec-meta">决定胜负规则</span>
              </div>
              <div class="pk-mode-pair">
                <div class="pk-mode-opt${isScore ? ' active-cyan' : ''}">
                  <div class="pk-mode-opt-top">
                    <span class="pk-mode-ico">${ICONS.flame}</span>
                    <span class="pk-check-ring${isScore ? ' on-cyan' : ''}">${isScore ? ICONS.check : ''}</span>
                  </div>
                  <div class="pk-mode-name">30s 漂移分</div>
                  <div class="pk-mode-desc">限时 30 秒比拼漂移总分</div>
                </div>
                <div class="pk-mode-opt${!isScore ? ' active-gold' : ''}">
                  <div class="pk-mode-opt-top">
                    <span class="pk-mode-ico">${ICONS.flag}</span>
                    <span class="pk-check-ring${!isScore ? ' on-gold' : ''}">${!isScore ? ICONS.check : ''}</span>
                  </div>
                  <div class="pk-mode-name">竞速完赛</div>
                  <div class="pk-mode-desc">先冲过终点线用时短胜</div>
                </div>
              </div>
              ${isScore ? pin(1, '弹窗放大至近全屏（.large ~88%），用两张大号模式卡片替代原小号 Segmented Picker，一眼区分「30s 漂移分」与「竞速完赛」。', 'right:-4px;top:-8px', true) : ''}
            </div>

            <div style="position:relative;flex:1;min-height:0">
              <div class="pk-sec-head">
                <span class="pk-sec-label">${isScore ? '2. 选择赛道（每日 + 精选）' : '2. 选择关卡（L1 – L10）'}</span>
                <span class="pk-sec-meta">${isScore ? '5 条可选' : '已选 L3'}</span>
              </div>
              ${isScore
                ? `<div class="pk-track-list">
                    ${scoreTracks.map((t) => `
                      <div class="pk-track-row${t.selected ? ' selected' : ''}">
                        <span class="pk-track-badge${t.daily ? ' daily' : ''}">${t.badge}</span>
                        <div class="pk-track-info">
                          <div class="pk-track-name">${t.name}</div>
                          <div class="pk-track-meta">${t.meta}</div>
                        </div>
                        <span class="pk-check-ring${t.selected ? ' on-cyan' : ''}">${t.selected ? ICONS.check : ''}</span>
                      </div>`).join('')}
                  </div>`
                : `<div class="pk-level-grid">
                    ${levels.map((lv) => `
                      <div class="pk-level-card${lv.selected ? ' selected' : ''}">
                        <div class="pk-level-top">
                          <span class="pk-level-tag p-mono">${lv.tag}</span>
                          <span class="pk-check-ring${lv.selected ? ' on-gold' : ''}">${lv.selected ? ICONS.check : ''}</span>
                        </div>
                        <div class="pk-level-name">${lv.name}</div>
                        <div class="pk-level-meta">${lv.meta}</div>
                      </div>`).join('')}
                  </div>`}
              ${!isScore ? pin(1, '「竞速完赛」模式下展示 L1–L10 两列大卡片（可滚动），放大字号并显示关卡名与长度特征，告别原横向细长小胶囊。', 'right:-4px;top:-8px', true) : ''}
            </div>
          </div>

          <div class="pk-sheet-footer" style="position:relative">
            <div class="pk-confirm-btn${!isScore ? ' gold' : ''}">
              ${ICONS.check}
              <span>${isScore ? '确认应用 · 每日山道 #1217' : '确认应用 · 竞速完赛 L3'}</span>
            </div>
            ${isScore ? pin(2, '底部固定大号「确认应用」按钮，显示当前已选项；原「换一个房间号」已彻底移出弹窗。', 'right:6px;top:-10px', true) : ''}
          </div>
        </div>
      </div>`
  }

  window.SCREENS['sheet-score'] = () => phoneFrame(pickerSheet({ mode: 'score' }), true)
  window.SCREENS['sheet-timetrial'] = () => phoneFrame(pickerSheet({ mode: 'timetrial' }), true)

  // ===== Row 03: Ready Room (Host & Guest) + Join Room =====

  function readyRoom({ isHost }) {
    return `
      ${nav('房间 4827')}
      <div class="p-body" style="gap:13px">
        <div class="pk-player-row">
          <span class="pk-av gold">Y</span>
          <div style="flex:1;min-width:0">
            <div style="font-size:15px;font-weight:800">你${isHost ? '<span class="pk-host-tag">房主</span>' : ''}</div>
            <div style="font-size:12px;color:var(--ph-dim)">触屏</div>
          </div>
          <span class="pk-ready-pill"><span class="pk-dot-live" style="width:6px;height:6px;box-shadow:none"></span>就绪</span>
        </div>

        <div class="pk-player-row">
          <span class="pk-av cyan">K</span>
          <div style="flex:1;min-width:0">
            <div style="font-size:15px;font-weight:800">Kenji${!isHost ? '<span class="pk-host-tag">房主</span>' : ''}</div>
            <div style="font-size:12px;color:var(--ph-dim)">重力 · 42ms</div>
          </div>
          <span class="pk-ready-pill"><span class="pk-dot-live" style="width:6px;height:6px;box-shadow:none"></span>就绪</span>
        </div>

        <div class="pk-stage-entry gold locked" style="position:relative">
          <div class="pk-stage-top">
            <span class="pk-mode-badge gold">${ICONS.flag}竞速完赛</span>
            <span class="pk-lock-pill">${ICONS.lock}房主已锁定</span>
          </div>
          ${miniMapSvg('timetrial', true)}
          <div class="pk-stage-main">
            <div>
              <div class="pk-stage-title">L3 · 发卡入门</div>
              <div class="pk-stage-sub">同种子 · 1v1 有碰撞 · 先冲线获胜</div>
            </div>
          </div>
          ${isHost
            ? pin(1, '对手加入后展示同款大号「模式 + 赛道」摘要卡片，清楚确认选中的模式和赛道已生效并锁定。', 'right:-4px;top:-8px', true)
            : pin(1, '同步修复握手 Bug：以建房意图（isHostIntent）确立房主权威，加入方始终采用房主所选模式与赛道，不再被 gamePlayerID 字典序覆盖。', 'right:-4px;top:-8px', true)}
        </div>

        <div style="flex:1"></div>

        ${isHost
          ? '<div class="pk-pill-btn gold-solid">双方就绪 · 横屏发车</div>'
          : '<div class="pk-pill-btn disabled">等待房主发车…</div>'}
      </div>`
  }

  window.SCREENS['pk-ready-host'] = () => phoneFrame(readyRoom({ isHost: true }), true)
  window.SCREENS['pk-ready-guest'] = () => phoneFrame(readyRoom({ isHost: false }), true)

  window.SCREENS['pk-join'] = () => phoneFrame(`
    ${nav('加入房间')}
    <div class="p-body" style="gap:16px">
      <div class="pk-card" style="align-items:center;padding:20px 16px">
        <div class="pk-room-label">输入 4 位房间号</div>
        ${codeDigits(['4', '8', '', ''], { cur: 2 })}
        <div style="font-size:12px;color:var(--ph-dim);font-weight:600">输满 4 位自动加入 · 赛道由房主决定</div>
      </div>
      <div style="flex:1"></div>
      <div class="pk-keypad">
        ${['1', '2', '3', '4', '5', '6', '7', '8', '9', '', '0', '⌫'].map((k) => {
          const cls = ['p-mono', k === '' ? 'blank' : '', k === '⌫' ? 'del' : ''].filter(Boolean).join(' ')
          return `<span class="${cls}">${k}</span>`
        }).join('')}
      </div>
    </div>
  `, true)
})()
