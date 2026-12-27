// Rows 01–02 · iPhone Landscape Solo (Run + Countdown) & 1v1 PK (Before vs After)
(function () {
  const {
    pin, landFrame, landTrackSvg, landHudSolo, landHudPK,
    bottomTouchDock, touchZones, renderIphoneMiniMap,
  } = window.MM

  // Row 01a: iPhone Solo Running
  window.SCREENS['iphone-solo-run'] = (variantId) => {
    const isAfter = variantId === 'after'
    return landFrame(`
      ${landTrackSvg({ wet: true, ghost: true, carAngle: -26 })}
      ${touchZones()}
      ${landHudSolo({ wet: true })}
      ${bottomTouchDock()}
      ${isAfter ? renderIphoneMiniMap({ progressPct: 38, player: { x: 38, y: 84 }, ghost: { x: 24, y: 69 } }) : ''}
      ${isAfter
        ? pin(1, '竖向全程小地图（右侧中上部暗色玻璃卡片）：已跑路段压暗，未跑路段按路面着色（白=沥青/蓝=湿滑/冰蓝=冰雪），大曲率发夹弯橙红发光，青点=加速带，金点=玩家，半透明青点=幽灵车。', 'right:88px;top:76px', true)
          + pin(2, '完全位于右侧触屏热区上方且 allowsHitTesting(false)，拇指转向不遮挡、绝不误触。', 'right:88px;top:210px', true)
        : pin(1, '现状：仅靠主视野与 0.5s 蓝色弯道箭头 >> 预判，连续急发夹弯较难提前看清弯道分布和幽灵车差距。', 'right:32px;top:96px', true)
      }
    `)
  }

  // Row 01b: iPhone Solo Countdown
  window.SCREENS['iphone-solo-countdown'] = (variantId) => {
    const isAfter = variantId === 'after'
    return landFrame(`
      ${landTrackSvg({ wet: false, ghost: false, chevrons: false, carAngle: -10 })}
      ${landHudSolo({ countdown: true })}
      <div class="l-countdown">
        <div class="l-countdown-num">3</div>
        <div class="l-countdown-sub">GET READY · TOUCH TO STEER</div>
      </div>
      ${isAfter ? renderIphoneMiniMap({ countdown: true }) : ''}
      ${isAfter
        ? pin(1, '3-2-1 倒计时期间即显示全程小地图，发车前可先扫一眼全段发夹弯与湿滑/冰雪分布。', 'right:88px;top:86px', true)
        : pin(1, '现状：倒计时阶段只有数字遮罩，看不到整条赛道的急弯分布。', 'right:32px;top:96px', true)
      }
    `)
  }

  // Row 02: iPhone 1v1 PK Running
  window.SCREENS['iphone-pk-run'] = (variantId) => {
    const isAfter = variantId === 'after'
    return landFrame(`
      ${landTrackSvg({ wet: false, opponent: true, carAngle: -24 })}
      ${touchZones()}
      ${landHudPK()}
      ${bottomTouchDock()}
      ${isAfter ? renderIphoneMiniMap({ progressPct: 38, player: { x: 38, y: 84 }, opponent: { x: 16, y: 69 } }) : ''}
      ${isAfter
        ? pin(1, '1v1 PK 双车定位：金色光点=本机玩家，亮青色光点=对手。对手超出主视野时也能在小地图一眼看清差距和前方急弯。', 'right:88px;top:76px', true)
        : pin(1, '现状：PK 时仅靠顶部百分比（你 38% / K 46%）判断差距，对手拉远出画面后无法感知其在哪一个弯。', 'right:32px;top:96px', true)
      }
    `)
  }
})()
