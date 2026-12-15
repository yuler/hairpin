<p align="center">
  <img src="assets/logo-rounded.png" alt="Hairpin logo" width="128" />
</p>

# Hairpin

[English](README.md) | [简体中文](README.zh.md)

**A minimalist OLED drift game built for Apple Watch: carve consecutive hairpins with the Digital Crown or one-handed wrist roll, feel tire grip through the Taptic Engine, and enjoy pure 30-second drift flow straight from your wrist.**

---

## Design Philosophy

Most watch games fail because they cram phone touch controls onto a 41/45mm screen or force players to hold their arm up and tilt forward/backward, causing wrist fatigue and accidental screen-off. **Hairpin** follows three watch-first rules:

1. **30-Second Bite-Sized Flow:** Built around a "Daily Touge" — a quick, rhythmic 30-second drift run you can launch on wrist raise with zero friction or abrupt game-overs.
2. **Native Hardware Feel:** Turns the Digital Crown into a self-centering damped steering wheel, keeps single-axis wrist roll inside a comfortable ±25° range, and tunes the Taptic Engine as a tire-grip sensor — completely eliminating awkward pitch controls.
3. **Watch-First:** The MVP focuses 100% on a rock-solid offline Apple Watch experience. Once physics feel, small-screen visibility, and control reliability are dialed in, iPhone replays and multiplayer follow in later phases.

---

## Core Gameplay: Daily Touge

Instead of crowded AI racing on a tiny screen, Hairpin distills drifting into a **30-second "clip the apex + slide + chain corners" combo flow**:

* **Global Auto-Throttle:** The car accelerates automatically so you can put 100% of your focus on initiating drifts, kissing apexes, counter-steering, and chaining corners. Speed modulates naturally through **drift drag** (deeper slip angles slow you down for tight hairpins; straightening out accelerates), plus an optional tap-to-handbrake in Crown mode.
* **Daily Seeded Track:** Generates a ~30-second continuous mountain pass (hairpins + S-curves) from a daily seed so everyone runs the same line each day.
* **Forgiving No-Interrupt Runs:** Hitting a wall or spinning out **never ends the run early**. Instead, it resets your current combo with a brief slowdown and heavy haptic thud, ensuring every run finishes the full 30 seconds with a complete score.
* **Risk-Reward Scoring:**
  * **Apex Kiss:** Clip the glowing dashed inner apex line for crisp haptic feedback, golden skid marks, and escalating multipliers (`x2 -> x3 -> x5`).
  * **Wall Tap:** Brush the outer guardrail with the rear bumper without crashing for spark particles and bonus points.
  * **Chained Drift:** Transition directly from a left drift into a right drift without straightening out to keep your combo multiplier alive.

---

## Two Core Control Modes (MVP)

Turning the Digital Crown with your right hand inevitably nudges the watch band on your left wrist; reading both the Crown and a sensitive gyroscope simultaneously contaminates both signals. MVP therefore decouples two zero-network solo modes:

| Mode | Primary Input | Steering & Return | Drift Initiation | Touch Assist | Best For |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Crown Precision** *(Primary)* | Digital Crown (gyroscope off) | **Rate / damped auto-centering**: turn the Crown to steer, release to smoothly re-center (paired with the bottom horizontal steering/sweet-spot bar) | Quick Crown flick initiates a pendulum slide | Tap screen for handbrake (advanced hairpin tool, optional) | Desk breaks, maximum precision & leaderboard chasing |
| **One-Handed Roll** *(Commute)* | Single-axis wrist roll only (`CMDeviceMotion` roll; pitch disabled) | **±25° full lock**: auto-calibrates `(0, 0)` neutral pose at launch to prevent fatigue and accidental sleep | Quick wrist flick past angular-velocity threshold | **Zero touch** (no second hand needed) | Holding a subway rail, one-handed quick sessions |

---

## Physics & Haptic Tuning

### 2D Slip-Angle Model with Sweet-Spot Assist
Runs at 60fps via SpriteKit (or SwiftUI `TimelineView` + `Canvas`) using just 4 deterministic core variables so small-screen handling feels crisp and future cross-device replays stay identical:
* `carHeading`
* `velocityAngle`
* `slipAngle` (delta between heading and velocity)
* `grip` (dynamic rear-tire grip coefficient)

**Sweet-Spot Assist:** When `slipAngle` stays between **20°–55°**, steering angular acceleration is softened with gentle counter-damping so the car locks smoothly along the curve. Only angles beyond **70°** trigger a spin-out.

### Layered Taptic Engine Feedback
* Explicitly disable default system Crown clicks via `.digitalCrownRotation(..., isHapticFeedbackEnabled: false)` so they never mask road feel.
* Throttle custom haptics to **80–120ms** intervals to avoid watchOS rate-limiting:
  * **Straight grip:** Silent, keeping the wrist relaxed.
  * **Drift initiation:** Crisp single `.start` pulse.
  * **Sustained drift:** Subtle gravel-like pulses modulated by `slipAngle`.
  * **Apex Kiss:** Sharp `.click` / `.success` tap + golden skid marks.
  * **Wall hit / spin-out:** Heavy `.failure` thud + combo reset.

### Minimalist OLED Visuals & Visibility
* **Pure OLED Black (`#000000`):** Blends seamlessly into the bezel while saving battery; high-contrast white track walls, neon tail lights, and fading black/gold skid marks.
* **Minimal Arcade Bar HUD (Finalized):** A slim fixed top bar for the 30s timer, score, and combo multiplier; an unobstructed central pure-black track viewport; and a slim bottom horizontal bar showing steering / ±25° roll angle with the **20°–55°** golden sweet spot highlighted.
* **Dynamic Camera Look-Ahead:** Shifts the camera ~**25%** ahead along the upcoming curve tangent, paired with blue corner chevrons 0.5s before sharp hairpins to solve small-screen visibility on 41/45mm displays.

---

## Technical Feasibility & Risk Analysis

Before writing watchOS code, six key hardware and OS risks were evaluated along with their engineering mitigations:

| Risk | Severity | Problem | Feasibility & Mitigation |
| :--- | :--- | :--- | :--- |
| **1. No physical Crown center** | High | The Digital Crown spins infinitely with no spring return, making it easy to lose track of wheel angle after two corners. | **Feasible:** Replace 1:1 absolute mapping with **rate/damped auto-centering** so releasing the Crown gently straightens the wheels, backed by the bottom horizontal steering/sweet-spot bar. |
| **2. Wrist roll triggering sleep** | High | watchOS dims or sleeps the display when it detects wrist-down or large rotations (>45°), interrupting a 30s run. | **Feasible (needs device tuning):** Cap full lock at **±25°**, auto-calibrate `(0, 0)` at run start, and keep the foreground session active for the 30s run (`isIdleTimerDisabled` / `WKExtendedRuntimeSession` evaluation). |
| **3. Narrow 41/45mm viewport** | High | High speed leaves too little reaction time for tight hairpins, causing frustrating wall crashes. | **Feasible:** Combine three mitigations — (1) 25% **look-ahead camera**, (2) 0.5s pre-corner blue chevrons, and (3) forgiving no-interrupt wall hits. |
| **4. Crown focus & scroll conflicts** | Medium | SwiftUI focus changes can drop Crown input, and default detent haptics override custom road feedback. | **Feasible:** Lock `.focusable(true)` on a single full-screen root view, set `isHapticFeedbackEnabled: false`, and smooth input with a per-frame delta accumulator. |
| **5. 60fps performance on older watches** | Medium | Devices like Series 7 can drop frames when rendering long skid marks and spark particles. | **Feasible:** Use **SpriteKit** (or pre-baked track paths + fixed-size ring buffers for skid-mark vertices) with strict particle caps and zero per-frame allocations. |
| **6. Taptic Engine throttling** | Low | watchOS only exposes discrete `WKHapticType` triggers (no custom `CoreHaptics` waveforms) and mutes rapid-fire calls. | **Feasible:** Enforce an **80–120ms** throttle with a priority queue (wall hit > apex kiss > drift start > slide texture) using pulse cadence to convey grip. |

---

## Roadmap

### Phase 1 — Watch Core MVP *(Current Focus)*
- [x] **UI Layout Prototype Board:** Finalized single-variant layout ([`prototypes/01-mvp`](prototypes/01-mvp/index.html), preview via `mise run prototypes`)
- [ ] **2D Slip-Angle Physics Engine:** 4-variable deterministic model + sweet-spot assist
- [ ] **Crown Precision Mode:** Damped auto-centering + disabled system clicks + layered Taptic Engine feedback + tap handbrake
- [ ] **One-Handed Roll Mode:** Launch `(0, 0)` calibration + ±25° full lock + flick-to-drift
- [ ] **Daily Touge:** Seeded 30s track generator + look-ahead camera + no-interrupt scoring loop

### Phase 2 — iPhone Companion & Retention *(Future)*
- [ ] **Lightweight Replay Sync:** Transfer only 2–5 KB of deterministic input seeds via `WatchConnectivity` so iPhone replays them locally to export **Drift Trace Posters** and 60fps vertical highlight clips
- [ ] **Garage, Tuning & Complications:** Sync tuning sliders to Watch, launch directly from a WidgetKit complication, race Daily Ghosts, and draw custom tracks in Track Studio

### Phase 3 — Local LAN Multiplayer & Co-Op *(Future)*
- [ ] **Low-Latency LAN UDP:** Bonjour discovery (`_hairpin._udp`) + 16-byte 30–60Hz UDP input packets (5–15ms latency)
- [ ] **Tabletop Party Mode** (1–4 watches controlling an iPhone/iPad screen) & **Co-Op Two-Player Mode** (Watch steers + iPhone controls throttle/clutch/handbrake)

### Phase 4 — Online Tandem & Web Big Screen *(Future)*
- [ ] Lightweight WebSocket/UDP relay with 20Hz state sync and client-side interpolation
- [ ] 2–4 player Lead/Chase tandem rooms supporting mixed Watch + iPhone touch players and browser big-screen hosts

---

## Requirements

* **Apple Watch:** watchOS 10.0+ (targeting and testing on Series 7 and newer; hardware Double Tap is not required)
* **iPhone (Phase 2+):** iOS 17.0+
* **Core Frameworks:** SwiftUI, SpriteKit, CoreMotion, WatchKit (Taptic Engine); later WatchConnectivity, WidgetKit, CoreHaptics, Network

## Author

Built by **yuler** (`github.com/yuler`).
