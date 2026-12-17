// Vivid SVG track surface & element renderers (iPhone landscape + Apple Watch)
(function () {
  function carSvg(x, y, angle, isBoost) {
    const flame = isBoost
      ? `<polygon points="-24,-7 -46,0 -24,7" fill="#38bdf8" opacity="0.88" />
         <polygon points="-24,-4 -38,0 -24,4" fill="#e0f2fe" />`
      : ''
    return `
      <g transform="translate(${x}, ${y}) rotate(${angle})">
        ${flame}
        <rect x="-22" y="-13" width="44" height="26" rx="7" fill="#ffffff" />
        <rect x="-2" y="-8" width="12" height="16" rx="3" fill="#18181b" />
        <rect x="-21" y="-11" width="4" height="7" rx="1.5" fill="#ff453a" />
        <rect x="-21" y="4" width="4" height="7" rx="1.5" fill="#ff453a" />
      </g>`
  }

  function landTrackSvg(opts = {}) {
    const road = 'M -60 300 C 120 300, 200 330, 330 280 C 470 225, 520 110, 660 100 C 760 92, 820 150, 920 170'
    const zonePath = 'M 330 280 C 470 225, 520 110, 660 100'
    const angle = opts.carAngle == null ? 18 : opts.carAngle
    const skid = opts.skid || '#fbbf24'
    const bg = opts.bg || '#050507'
    const asphalt = opts.asphalt || '#07070a'

    let surfaceLayer = ''
    if (opts.surface === 'wet') {
      // Rich WATER: wet-asphalt sheen + abundant irregular organic puddles (large/medium/small) + glossy meniscus highlights + spray
      const puddles = [
        [366, 256, 1.05, -24], [412, 276, 0.72, 18], [434, 218, 0.92, -36],
        [488, 198, 1.18, -42], [472, 232, 0.62, 12], [534, 152, 0.95, -28],
        [568, 174, 0.66, 22], [596, 108, 1.08, -14], [636, 126, 0.74, 15],
        [648, 86, 0.58, -10],
      ].map(([x, y, s, rot]) => `
        <g transform="translate(${x},${y}) rotate(${rot}) scale(${s})">
          <path d="M -28 -4 C -24 -17, -4 -21, 14 -14 C 28 -8, 32 7, 18 15 C 4 22, -20 19, -28 8 C -32 2, -30 -1, -28 -4 Z"
            fill="url(#puddle-fill)" stroke="rgba(186,230,253,0.52)" stroke-width="1.2" />
          <path d="M -18 -6 C -6 -13, 8 -13, 18 -7" fill="none" stroke="rgba(240,249,255,0.76)" stroke-width="2" stroke-linecap="round" />
          <path d="M -12 8 C 0 12, 12 10, 20 5" fill="none" stroke="rgba(125,211,252,0.45)" stroke-width="1.2" stroke-linecap="round" />
        </g>`).join('')
      surfaceLayer = `
        <defs>
          <linearGradient id="wet-glaze" x1="0%" y1="0%" x2="100%" y2="100%">
            <stop offset="0%" stop-color="#0b3b6e" stop-opacity="0.58" />
            <stop offset="50%" stop-color="#1366a8" stop-opacity="0.46" />
            <stop offset="100%" stop-color="#0a2f58" stop-opacity="0.56" />
          </linearGradient>
          <linearGradient id="puddle-fill" x1="0%" y1="0%" x2="100%" y2="100%">
            <stop offset="0%" stop-color="#38bdf8" stop-opacity="0.58" />
            <stop offset="55%" stop-color="#0284c7" stop-opacity="0.44" />
            <stop offset="100%" stop-color="#0c4a6e" stop-opacity="0.58" />
          </linearGradient>
        </defs>
        <path d="${zonePath}" fill="none" stroke="url(#wet-glaze)" stroke-width="114" stroke-linecap="round" />
        <path d="M 322 260 C 458 206, 508 94, 656 82" fill="none" stroke="rgba(186, 230, 253, 0.20)" stroke-width="9" stroke-linecap="round" />
        <path d="M 340 298 C 482 244, 534 128, 664 118" fill="none" stroke="rgba(186, 230, 253, 0.20)" stroke-width="9" stroke-linecap="round" />
        ${puddles}
        <g fill="rgba(224,242,254,0.74)">
          <circle cx="318" cy="292" r="2.6" /><circle cx="305" cy="300" r="2.1" /><circle cx="292" cy="306" r="1.5" />
          <circle cx="312" cy="308" r="1.9" /><circle cx="316" cy="276" r="2.2" /><circle cx="302" cy="282" r="1.8" />
        </g>
        <path d="M 310 228 Q 326 260 330 280 Q 334 304 352 332" fill="none" stroke="rgba(125, 211, 252, 0.85)" stroke-width="2.8" stroke-linecap="round" stroke-dasharray="9 6" />`
    } else if (opts.surface === 'gravel') {
      const stones = [
        [374, 250, 7, 15], [396, 286, 5.5, 40], [418, 224, 6.5, -20], [442, 256, 8, 25],
        [462, 190, 6, 55], [488, 222, 7.5, -35], [508, 156, 6.5, 10], [536, 188, 7.5, 45],
        [558, 126, 6, -15], [586, 152, 8, 30], [614, 100, 6.5, 60], [642, 128, 7, -25],
        [434, 280, 5, 12], [520, 124, 5.5, 70], [592, 92, 5.5, -40], [472, 246, 5.5, 22],
        [360, 276, 5, -18], [552, 162, 5, 35], [630, 88, 5, 15],
      ].map(([x, y, s, rot], i) => {
        const fill = i % 3 === 0 ? '#e7c894' : (i % 3 === 1 ? '#b88952' : '#78522b')
        const hi = i % 3 === 2 ? '#a97a46' : '#f7e4be'
        return `<g transform="translate(${x},${y}) rotate(${rot})">
          <polygon points="${-s},${s*0.4} ${-s*0.4},${-s*0.75} ${s*0.6},${-s*0.6} ${s},${s*0.2} ${s*0.2},${s*0.8}" fill="${fill}" stroke="rgba(42,26,10,0.65)" stroke-width="1.2" />
          <polygon points="${-s*0.35},${-s*0.65} ${s*0.45},${-s*0.52} ${s*0.15},${-s*0.05} ${-s*0.55},${0}" fill="${hi}" opacity="0.55" />
        </g>`
      }).join('')
      surfaceLayer = `
        <path d="${zonePath}" fill="none" stroke="rgba(166, 118, 62, 0.56)" stroke-width="114" stroke-linecap="round" />
        <path d="M 322 260 C 458 206, 508 94, 656 82" fill="none" stroke="rgba(235, 198, 140, 0.24)" stroke-width="18" stroke-linecap="round" />
        <path d="M 340 298 C 482 244, 534 128, 664 118" fill="none" stroke="rgba(235, 198, 140, 0.24)" stroke-width="18" stroke-linecap="round" />
        ${stones}
        <path d="M 310 228 Q 326 260 330 280 Q 334 304 352 332" fill="none" stroke="rgba(245, 199, 117, 0.85)" stroke-width="3.2" stroke-linecap="round" stroke-dasharray="7 5" />`
    } else if (opts.surface === 'ice') {
      // Rich ICE: frosted cyan-white sheet + scalloped snow banks + abundant varied 6-point snowflakes & snow specks (NO cracks)
      const flakes = [
        [368, 256, 1.0, 10], [408, 234, 0.72, 28], [428, 274, 0.85, 5],
        [458, 206, 1.15, 20], [492, 224, 0.68, 42], [504, 166, 0.95, 14],
        [538, 190, 0.78, 35], [552, 126, 1.12, 8], [588, 146, 0.75, 24],
        [606, 98, 0.92, 48], [642, 122, 0.88, 18], [634, 82, 0.65, 32],
      ].map(([x, y, s, rot]) => `
        <g transform="translate(${x},${y}) rotate(${rot}) scale(${s})" stroke="#ffffff" stroke-linecap="round" fill="none" opacity="0.90">
          <path d="M0,-10 V10 M-8.7,-5 L8.7,5 M8.7,-5 L-8.7,5" stroke-width="1.5" />
          <path d="M-2.8,-7.2 L0,-4.8 L2.8,-7.2 M-2.8,7.2 L0,4.8 L2.8,7.2" stroke-width="1.1" />
          <path d="M-7.5,-1.2 L-4.2,-2.4 L-4.8,-6 M7.5,1.2 L4.2,2.4 L4.8,6" stroke-width="1.1" />
          <path d="M7.5,-1.2 L4.2,-2.4 L4.8,-6 M-7.5,1.2 L-4.2,2.4 L-4.8,6" stroke-width="1.1" />
        </g>`).join('')
      const specks = [
        [350, 272], [386, 286], [392, 246], [442, 244], [476, 186], [468, 238],
        [520, 198], [526, 144], [566, 162], [576, 108], [618, 134], [652, 102],
        [416, 214], [546, 104], [600, 122],
      ].map(([x, y], i) => `<circle cx="${x}" cy="${y}" r="${i % 2 === 0 ? 2.1 : 1.4}" fill="#ffffff" opacity="${i % 2 === 0 ? 0.78 : 0.55}" />`).join('')
      surfaceLayer = `
        <defs>
          <linearGradient id="ice-sheet" x1="0%" y1="0%" x2="100%" y2="100%">
            <stop offset="0%" stop-color="#bae6fd" stop-opacity="0.52" />
            <stop offset="50%" stop-color="#7dd3fc" stop-opacity="0.44" />
            <stop offset="100%" stop-color="#e0f2fe" stop-opacity="0.54" />
          </linearGradient>
        </defs>
        <path d="${zonePath}" fill="none" stroke="url(#ice-sheet)" stroke-width="114" stroke-linecap="round" />
        <path d="M 308 228 Q 340 226 364 206 Q 396 202 420 180 Q 454 166 476 142 Q 512 118 542 94 Q 584 72 652 48"
          fill="none" stroke="rgba(240, 249, 255, 0.85)" stroke-width="12" stroke-linecap="round" />
        <path d="M 352 332 Q 388 310 416 296 Q 452 274 482 248 Q 518 214 554 184 Q 596 164 664 152"
          fill="none" stroke="rgba(240, 249, 255, 0.85)" stroke-width="12" stroke-linecap="round" />
        ${specks}
        ${flakes}
        <path d="M 310 228 Q 326 260 330 280 Q 334 304 352 332" fill="none" stroke="rgba(255, 255, 255, 0.92)" stroke-width="2.8" stroke-linecap="round" stroke-dasharray="9 6" />`
    }

    const boostPad = opts.boostPad ? `
      <g transform="translate(505, 178) rotate(-38)">
        <rect x="-42" y="-26" width="84" height="52" rx="6" fill="rgba(56,189,248,0.24)" stroke="rgba(56,189,248,0.82)" stroke-width="2.4" />
        <path d="M -24 -16 L -10 0 L -24 16" fill="none" stroke="rgba(56,189,248,0.65)" stroke-width="5" stroke-linecap="round" stroke-linejoin="round" />
        <path d="M -2 -16 L 12 0 L -2 16" fill="none" stroke="rgba(56,189,248,0.90)" stroke-width="5" stroke-linecap="round" stroke-linejoin="round" />
        <path d="M 20 -16 L 34 0 L 20 16" fill="none" stroke="#e0f2fe" stroke-width="5" stroke-linecap="round" stroke-linejoin="round" />
      </g>` : ''

    const obstacle = opts.obstacle ? `
      <g transform="translate(506, 198)">
        <circle cx="0" cy="0" r="24" fill="rgba(255, 69, 58, 0.24)" />
        <circle cx="0" cy="0" r="16" fill="#ff453a" stroke="#fbbf24" stroke-width="3.5" />
        <path d="M -7 -7 L 7 7 M 7 -7 L -7 7" stroke="rgba(255,255,255,0.95)" stroke-width="3.2" stroke-linecap="round" />
      </g>
      <g transform="translate(612, 86)">
        <circle cx="0" cy="0" r="22" fill="rgba(255, 69, 58, 0.24)" />
        <circle cx="0" cy="0" r="15" fill="#ff453a" stroke="#fbbf24" stroke-width="3.2" />
        <path d="M -6.5 -6.5 L 6.5 6.5 M 6.5 -6.5 L -6.5 6.5" stroke="rgba(255,255,255,0.95)" stroke-width="3" stroke-linecap="round" />
      </g>` : ''

    const speedLines = opts.boostActive ? `
      <g stroke="rgba(56, 189, 248, 0.65)" stroke-width="2.5" stroke-linecap="round">
        <line x1="20" y1="60" x2="110" y2="60" /><line x1="40" y1="120" x2="140" y2="120" />
        <line x1="18" y1="285" x2="120" y2="285" /><line x1="720" y1="70" x2="835" y2="70" />
        <line x1="740" y1="265" x2="840" y2="265" /><line x1="705" y1="325" x2="825" y2="325" />
      </g>` : ''

    return `
      <svg viewBox="0 0 852 393" preserveAspectRatio="xMidYMid slice" style="position:absolute;inset:0;width:100%;height:100%;pointer-events:none;background:${bg}">
        ${speedLines}
        <path d="${road}" fill="none" stroke="rgba(255,255,255,0.84)" stroke-width="128" stroke-linecap="round" />
        <path d="${road}" fill="none" stroke="${asphalt}" stroke-width="116" stroke-linecap="round" />
        <path d="${road}" fill="none" stroke="rgba(255,255,255,0.14)" stroke-width="2.4" stroke-dasharray="14 18" />
        ${surfaceLayer}
        ${boostPad}
        ${obstacle}
        <path d="M 170 312 C 230 318, 280 306, 330 288" fill="none" stroke="${skid}" stroke-width="4.5" stroke-opacity="0.76" stroke-linecap="round" />
        <path d="M 170 296 C 230 302, 280 290, 326 272" fill="none" stroke="${skid}" stroke-width="4.5" stroke-opacity="0.76" stroke-linecap="round" />
        ${carSvg(348, 276, -angle, opts.boostActive)}
      </svg>`
  }

  function watchTrackSvg(opts = {}) {
    const road = 'M 100 260 C 100 205, 62 175, 72 128 C 82 82, 138 74, 128 -10'
    const zonePath = 'M 72 128 C 82 82, 138 74, 128 24'

    let surf = ''
    if (opts.surface === 'wet') {
      const wp = [
        [72, 118, 0.72, -18], [94, 110, 0.56, 16], [82, 92, 0.68, -28],
        [108, 86, 0.60, 12], [96, 66, 0.75, -14], [126, 68, 0.62, 22], [116, 46, 0.58, -8],
      ].map(([x, y, s, rot]) => `
        <g transform="translate(${x},${y}) rotate(${rot}) scale(${s})">
          <path d="M -18 -3 C -15 -11, -2 -14, 10 -9 C 19 -5, 21 5, 12 10 C 2 14, -13 12, -18 5 Z"
            fill="rgba(56,189,248,0.48)" stroke="rgba(186,230,253,0.58)" stroke-width="1.1" />
          <path d="M -11 -4 C -3 -9, 6 -9, 12 -4" fill="none" stroke="rgba(240,249,255,0.82)" stroke-width="1.5" stroke-linecap="round" />
        </g>`).join('')
      surf = `
        <path d="${zonePath}" fill="none" stroke="rgba(11,59,110,0.56)" stroke-width="64" stroke-linecap="round" />
        ${wp}
        <line x1="40" y1="128" x2="104" y2="134" stroke="rgba(125,211,252,0.85)" stroke-width="1.8" stroke-dasharray="5 3" />`
    } else if (opts.surface === 'gravel') {
      const stones = [
        [72, 118, 4.2, 20], [92, 112, 3.6, -25], [82, 92, 4.5, 35], [108, 96, 3.8, 12],
        [98, 74, 4.2, -30], [122, 76, 4.4, 45], [114, 52, 3.8, 10], [134, 56, 3.4, -18],
        [70, 102, 3.2, 50], [116, 84, 3.3, -10],
      ].map(([x, y, s, rot], i) => {
        const fill = i % 2 === 0 ? '#e7c894' : '#9c6d3b'
        return `<polygon transform="translate(${x},${y}) rotate(${rot})" points="${-s},${s*0.4} ${-s*0.3},${-s*0.7} ${s*0.6},${-s*0.5} ${s},${s*0.3} ${0},${s*0.8}" fill="${fill}" stroke="rgba(42,26,10,0.65)" stroke-width="0.9" />`
      }).join('')
      surf = `
        <path d="${zonePath}" fill="none" stroke="rgba(166,118,62,0.56)" stroke-width="64" stroke-linecap="round" />
        <path d="M 64 126 C 74 86, 124 78, 118 24" fill="none" stroke="rgba(235,198,140,0.24)" stroke-width="10" stroke-linecap="round" />
        <path d="M 84 130 C 94 90, 146 82, 138 24" fill="none" stroke="rgba(235,198,140,0.24)" stroke-width="10" stroke-linecap="round" />
        ${stones}
        <line x1="40" y1="128" x2="104" y2="134" stroke="rgba(245,199,117,0.85)" stroke-width="2" stroke-dasharray="4 3" />`
    } else if (opts.surface === 'ice') {
      const wflakes = [
        [70, 114, 0.9, 12], [92, 104, 0.65, 30], [78, 86, 1.0, 4],
        [106, 88, 0.72, 22], [98, 66, 0.95, 16], [126, 68, 0.85, 38], [116, 46, 0.78, 8],
      ].map(([x, y, s, rot]) => `
        <g transform="translate(${x},${y}) rotate(${rot}) scale(${s})" stroke="#ffffff" stroke-linecap="round" fill="none" opacity="0.92">
          <path d="M0,-6 V6 M-5.2,-3 L5.2,3 M5.2,-3 L-5.2,3" stroke-width="1.2" />
          <path d="M-1.8,-4.5 L0,-3 L1.8,-4.5 M-1.8,4.5 L0,3 L1.8,4.5" stroke-width="0.9" />
        </g>`).join('')
      surf = `
        <path d="${zonePath}" fill="none" stroke="rgba(147,224,255,0.48)" stroke-width="64" stroke-linecap="round" />
        <path d="M 43 124 Q 50 98 66 78 Q 88 58 100 22" fill="none" stroke="rgba(240,249,255,0.85)" stroke-width="6.5" stroke-linecap="round" />
        <path d="M 101 132 Q 112 106 134 90 Q 152 72 156 26" fill="none" stroke="rgba(240,249,255,0.85)" stroke-width="6.5" stroke-linecap="round" />
        ${wflakes}
        <circle cx="88" cy="118" r="1.3" fill="#fff" opacity="0.7" /><circle cx="114" cy="76" r="1.4" fill="#fff" opacity="0.7" />
        <circle cx="88" cy="72" r="1.2" fill="#fff" opacity="0.65" /><circle cx="132" cy="54" r="1.3" fill="#fff" opacity="0.7" />
        <line x1="40" y1="128" x2="104" y2="134" stroke="rgba(255,255,255,0.92)" stroke-width="1.8" stroke-dasharray="5 3" />`
    }

    const boostPad = opts.boostPad ? `
      <g transform="translate(98, 92) rotate(-72)">
        <rect x="-22" y="-14" width="44" height="28" rx="4" fill="rgba(56,189,248,0.24)" stroke="rgba(56,189,248,0.8)" stroke-width="1.5" />
        <path d="M -11 -8 L -3 0 L -11 8 M 1 -8 L 9 0 L 1 8 M 12 -8 L 20 0 L 12 8" fill="none" stroke="#38bdf8" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round" />
      </g>` : ''

    const obstacle = opts.obstacle ? `
      <g transform="translate(86, 102)">
        <circle cx="0" cy="0" r="14" fill="rgba(255,69,58,0.24)" />
        <circle cx="0" cy="0" r="9.5" fill="#ff453a" stroke="#fbbf24" stroke-width="2" />
        <path d="M -4 -4 L 4 4 M 4 -4 L -4 4" stroke="#fff" stroke-width="1.8" stroke-linecap="round" />
      </g>` : ''

    const speedLines = opts.boostActive ? `
      <g stroke="rgba(56,189,248,0.72)" stroke-width="1.8" stroke-linecap="round">
        <line x1="12" y1="44" x2="12" y2="96" /><line x1="186" y1="54" x2="186" y2="112" />
        <line x1="16" y1="140" x2="16" y2="188" /><line x1="182" y1="138" x2="182" y2="192" />
      </g>` : ''

    return `
      <svg viewBox="0 0 198 242" style="position:absolute;inset:0;width:100%;height:100%;pointer-events:none;background:#050507">
        ${speedLines}
        <path d="${road}" fill="none" stroke="rgba(255,255,255,0.84)" stroke-width="72" stroke-linecap="round" />
        <path d="${road}" fill="none" stroke="#07070a" stroke-width="64" stroke-linecap="round" />
        <path d="${road}" fill="none" stroke="rgba(255,255,255,0.14)" stroke-width="1.4" stroke-dasharray="6 8" />
        ${surf}
        ${boostPad}
        ${obstacle}
        <g transform="translate(84, 174) rotate(-108)">
          ${opts.boostActive ? '<polygon points="-14,-5 -30,0 -14,5" fill="#38bdf8" />' : ''}
          <rect x="-13" y="-7.5" width="26" height="15" rx="4" fill="#ffffff" />
          <rect x="-1" y="-5" width="7" height="10" rx="2" fill="#18181b" />
          <rect x="-12" y="-6.5" width="2.5" height="4" rx="1" fill="#ff453a" />
          <rect x="-12" y="2.5" width="2.5" height="4" rx="1" fill="#ff453a" />
        </g>
      </svg>`
  }

  window.EN_TRACKS = { carSvg, landTrackSvg, watchTrackSvg }
})()
