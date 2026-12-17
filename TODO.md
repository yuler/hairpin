# Hairpin Roadmap & TODO

## Phase 1 — Watch Core MVP

- [x] **UI Layout Prototype Board:** Finalized single-variant layout ([`prototypes/01-mvp`](prototypes/01-mvp/index.html), preview via `mise run prototypes`)
- [x] **2D Slip-Angle Physics Engine:** 4-variable deterministic model + sweet-spot assist + 60Hz fixed timestep (`HairpinKit`: `DriftPhysics.swift`, `RunEngine.swift`, `FixedTimestep.swift`)
- [x] **Crown Precision Mode:** Damped auto-centering + disabled system clicks + layered Taptic Engine feedback + tap handbrake + sensitivity controls (`InputFilters.swift`, `HapticPlanner.swift`, `WatchSensitivityControlBar.swift`)
- [x] **One-Handed Roll Mode:** Launch `(0, 0)` calibration + ±25° full lock + flick-to-drift + screen wake policy (`MotionAndSession.swift`, `OnboardingPracticeState.swift`, `ScreenWakePolicy.swift`)
- [x] **Daily Touge:** Seeded 30s track generator + look-ahead camera + no-interrupt scoring loop + personal bests (`DailyTouge.swift`, `TougeStage.swift`, `RunStageRenderer.swift`, `PersonalBestStore.swift`)

## Phase 2 — iPhone Companion, Campaign & Retention

- [x] **50-Level Time Trial Campaign & Ghost Car:** Segment track engine, surface mechanics, chapter backdrops, cosmetics, and Ghost Car replays (`CampaignCatalog.swift`, `TrackBlueprintBuilder.swift`, `GhostReplay.swift`, `Cosmetics.swift`)
- [x] **Watch-to-iPhone Sync & Companion Settings:** Sync preferences, campaign progress, and per-source personal bests via `WatchConnectivity` (`WatchSyncManager.swift`, `PhoneSyncManager.swift`, `CompanionStore.swift`)
- [x] **Standalone iPhone Controls & CoreHaptics:** Unified landscape race view, touch/tilt input providers, phone input filters, and `CoreHaptics` feedback (`PhoneInputFilters.swift`, `RaceInputProviders.swift`, `PhoneHapticsEngine.swift`)
- [x] **Landing Website & GitHub Pages Deployment:** Responsive Telemetry Grid landing page deployed to [`hairpin.yuler.dev`](https://hairpin.yuler.dev) (`website/`, `.github/workflows/pages.yml`)
- [ ] **Drift Trace Poster & Video Export:** Replay deterministic input seeds on iPhone to export **Drift Trace Posters** and 60fps vertical highlight clips
- [ ] **WidgetKit Complication & Track Studio:** Launch directly from a Watch complication and draw custom tracks in Track Studio

## Phase 3 — Dual-Device & Local LAN Multiplayer

- [x] **Watch Remote Control Mode (V1):** Control the iPhone main race screen from Apple Watch via `WatchConnectivity` (`RemoteControlProtocol.swift`, `WatchRemoteStreamController.swift`, `RemoteRaceView.swift`)
- [ ] **Low-Latency LAN UDP:** Bonjour discovery (`_hairpin._udp`) + 16-byte 30–60Hz UDP input packets (5–15ms latency)
- [ ] **Tabletop Party Mode & Co-Op Two-Player Mode:** 1–4 watches controlling an iPhone/iPad screen, plus Watch steering + iPhone throttle/clutch/handbrake co-op

## Phase 4 — Online Multiplayer & Web Big Screen

- [x] **Game Center 1v1 Real-Time PK:** Compact binary wire protocol, 60Hz deterministic `MatchEngine` + `RollbackSession`, symmetric car collision, lobby, dual-car renderer, HUD, and rematch (`GameCenterMatchManager.swift`, `PKWireProtocol.swift`, `RollbackSession.swift`, `MatchEngine.swift`, `PKRaceView.swift`)
- [ ] **Cross-Network Tandem Relay:** Lightweight WebSocket/UDP relay with 20Hz state sync and client-side interpolation
- [ ] **2–4 Player Online Tandem & Web Big Screen:** Lead/Chase tandem rooms supporting mixed Watch + iPhone touch players and browser big-screen hosts
