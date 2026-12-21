# Monolith — Architecture

Status: Phase 6 implemented locally. The Flutter application shell, Rust core foundation, FRB gameplay boundary, Android build, CI, the playable intro chamber, sword pickup, three-hit combo, Mumford AI, beam telegraphs, vertical spears, fall damage/awaken, cleansing shrines, coins, health/damage, the health/dash/currency HUD, the six-section chain, wave spawners, shops, four upgrades, next-level gates, seven-stem music, four original SFX, lighting, section particles, slash light, section fade, immersive fullscreen, keep-awake, native audio focus, back-gesture pause and haptics exist. CI verification and Android runtime acceptance remain. This document is both a decision record and a description of the current implementation.

Source of truth for original behaviour: [`docs/ORIGINAL_GAME_AUDIT.md`](docs/ORIGINAL_GAME_AUDIT.md).

## 1. Goals and constraints

Monolith is a preservation port of a Godot 3.5 isometric action game to Android.

Goals:
- Preserve the original gameplay, feel, art direction, audio identity and section flow.
- Ship a maintainable Android application built with Flutter (Dart) and Rust.
- Put gameplay simulation and rules in Rust; keep Flutter for application shell, UI, input, presentation and platform integration.
- Make the simulation deterministic, testable and independent of Flutter.
- Make CI the authoritative build and test system.
- Avoid unnecessary dependencies and avoid porting Godot architecture one-to-one.

Hard constraints:
- Android is the target platform.
- Flutter/Dart is the application and presentation layer.
- Rust owns gameplay simulation, combat rules, enemy logic and performance-critical systems.
- The original Godot project is read-only reference material. It is not shipped and is not embedded.
- No placeholders, mock implementations or fake buttons.
- No feature removal and no invented content.
- No signing keys, passwords or credentials in the repository.

## 2. Original architecture in one paragraph

Godot 3.5, 640 × 360 base resolution, isometric diamond tiles, one main scene, two autoloads (`GlobalStats`, `PlayerHud`), hand-authored level sections loaded additively, `YSort` actor rendering, `CanvasModulate` + `Light2D` lighting, seven synchronized MP3 music stems, one enemy type (Mumford), a sword with a three-hit combo, a cleanse interaction, shops with four upgrades, and a looping section chain. The original has no save system, no boss, no ending, no title screen and no mobile input. Details and exact tuning are in the audit.

## 3. Target architecture

```
┌────────────────────────────────────────────────────────────────────┐
│ Flutter application (Dart)                                         │
│                                                                    │
│  App shell          Menus, settings, pause, game over, shop UI      │
│  Input layer        Touch, keyboard/mouse, gamepad -> InputFrame    │
│  Presentation       Custom Canvas renderer, camera, HUD, VFX        │
│  Audio service      SoLoud stems + SFX, volume/mute, lifecycle      │
│  Platform           Android lifecycle, haptics, safe areas, keep-awake│
│  Persistence        Settings only (no run save)                     │
│                                                                    │
│                  flutter_rust_bridge v2 (generated)                 │
│                  InputFrame  ───────────────►  GameCore           │
│                  GameSnapshot ◄─────────────  tick()               │
└────────────────────────────────────────────────────────────────────┘
                              │
┌─────────────────────────────▼──────────────────────────────────────┐
│ Rust core (`rust/monolith_core`)                                    │
│                                                                    │
│  Fixed-step simulation (60 Hz)                                     │
│  Player movement, dash, fall/respawn                               │
│  Sword combo, slashes, cleansing, damage                           │
│  Mumford state machine, telegraphs, spears                         │
│  Waves, sections, shops, currency, upgrades                        │
│  Collision (Rapier2D), deterministic RNG, events, snapshots        │
│  No Flutter, no Android, no asset paths, no UI                     │
└────────────────────────────────────────────────────────────────────┘
                              │
┌─────────────────────────────▼──────────────────────────────────────┐
│ Assets                                                             │
│  Original PNG frames -> generated atlases + animation manifest     │
│  Original MP3 stems/SFX                                            │
│  Bebas Neue (OFL)                                                  │
│  Section data generated from the original Godot scenes             │
└────────────────────────────────────────────────────────────────────┘
```

### 3.1 Repository layout (target)

```
app/                              Flutter application
  lib/
    main.dart
    src/
      app/                        app shell, routing, theme
      menus/                      title, settings, pause, game over
      game/
        game_page.dart            hosts the game surface
        input/                    touch, keyboard/mouse, gamepad mapping
        render/                   custom Canvas renderer, camera, sprites
        hud/                      health, dash, currency, prompts
        audio/                    SoLoud service, stem mixer, SFX map
        platform/                 lifecycle, haptics, orientation
      rust/                       FRB-generated bindings (do not edit)
    assets/
      sprites/                    generated atlases + manifest
      audio/                      copied stems and SFX
      fonts/                      Bebas Neue + OFL license
      sections/                   generated section JSON
  android/                        Flutter Android host, signing config
  test/                           Dart unit and widget tests
  integration_test/               Android integration tests
rust/
  Cargo.toml                      workspace
  monolith_core/
    src/
      lib.rs
      api.rs                      FRB-exposed surface
      input.rs
      snapshot.rs
      events.rs
      sim/
        mod.rs
        player.rs
        sword.rs
        enemy.rs
        projectile.rs
        shrine.rs
        shop.rs
        section.rs
        wave.rs
        camera.rs
        collision.rs
      data/
        tuning.rs                 constants from the audit
        sections.rs               generated section definitions
    tests/                        Rust integration and regression tests
tool/
  godot_asset_manifest.py         extract SpriteFrames -> JSON
  godot_section_convert.py        extract tile/section layout -> JSON
  pack_atlases.dart               pack frames into atlases
  test_integration.sh             host Rust lib + Dart boundary test
  build_android.sh                local helper (CI is authoritative)
docs/                             audit, testing, CI/CD
original-godot/                   read-only recovered original
recovered-project.zip             canonical original archive
```

The exact layout may evolve in Phase 1B, but the boundary must not: gameplay rules live in Rust, presentation lives in Dart.

### 3.2 Current implementation layout

The following exists and is verified:

```
app/                                  Flutter application shell
  lib/main.dart                       startup gate and global error handling
  lib/src/app/                        theme, routes, MaterialApp, bootstrap
  lib/src/core/settings/              settings model, persistence, controller
  lib/src/features/home/              real core status and navigation
  lib/src/features/diagnostics/       self-test, echo, fixed-step probe
  lib/src/features/settings/          theme, text scale, reduce motion
  lib/src/features/game/              game page, HUD, pause overlay, load failure
  lib/src/game/                       boundary, assets, input, renderer, controls
  assets/game/                        original player/tile/background assets + manifests
  lib/src/rust/                       FRB-generated bindings (do not edit)
  test/                               Dart unit, widget, asset and real boundary tests
  integration_test/                   Android native-core and game integration test
rust/
  Cargo.toml                          workspace
  monolith_core/src/api/core.rs       public API, snapshots and gameplay tests
  monolith_core/src/error.rs          stable CoreError codes
  monolith_core/src/sim/clock.rs      fixed-step clock and per-step callback
  monolith_core/src/sim/player.rs     player movement, dash, pickups, fall, health
  monolith_core/src/sim/room.rs       analytic diamond floor test
  monolith_core/src/sim/camera.rs     follow, zoom and lean
  monolith_core/src/sim/sword.rs      sword pickup, combo, slash, cleanse
  monolith_core/src/sim/shrine.rs     shrine interaction, progress, reward
  monolith_core/src/sim/enemy.rs      stationary Mumford hurtbox and death
  monolith_core/src/sim/coin.rs       coin attraction, pickup and fade
  monolith_core/src/sim/collision.rs  slash polygon/circle overlap
  monolith_core/src/sim/math.rs       Vec2 math
  monolith_core/src/frb_generated.rs  generated bridge (do not edit)
tools/
  extract_game_assets.py              reproducible original-asset extraction
  validate_original_project.py        original ZIP/reference validation
tool/
  test_integration.sh                 host Rust library + Dart boundary tests
  verify_apk.sh                       APK ABI, package, label and version checks
```

### 3.3 Phase 2 to Phase 6 implementation status

Phase 2 extends the slice with the first complete combat loop. Phase 3 adds the original enemy and hazard loop. Phase 4 adds the section chain, waves, shops, upgrades and gates:

```
rust/monolith_core/src/sim/sword.rs     pickup, idle follow, combo, slash, cleanse
rust/monolith_core/src/sim/shrine.rs    interaction, flight/plunge, progress, reward
rust/monolith_core/src/sim/enemy.rs     Mumford spawn/idle/walk/attack/death AI
rust/monolith_core/src/sim/hazard.rs    beam telegraph, vertical spear, landing and fade
rust/monolith_core/src/sim/rng.rs       deterministic seeded RNG
rust/monolith_core/src/sim/wave.rs      original wave spawner and deterministic shuffling
rust/monolith_core/src/sim/coin.rs      attraction, pickup, currency, fade
rust/monolith_core/src/sim/collision.rs real slash polygons and circle overlap
rust/monolith_core/src/sim/math.rs      Vec2 math shared by simulation systems
app/lib/src/game/game_assets.dart       combat manifest, sections, gate/shop and player/enemy/hazard/shrine/HUD assets
app/lib/src/game/game_view.dart         section tiles, background, lights, particles, gate, shop, player, sword, slash, Mumford, spear, telegraph, shrine, coin rendering
app/lib/src/features/game/game_page.dart HUD, gate/wave status, shop overlay, hazard warning, attack/cleanse/return controls, game-over overlay, audio lifecycle
app/lib/src/audio/game_audio.dart       SoLoud stem mixer and SFX player behind GameAudio
app/lib/src/game/audio_assets.dart      audio stem/SFX manifest model
app/lib/src/game/presentation_assets.dart lighting, particle and background manifest
app/lib/src/platform/game_platform.dart Android audio-focus/keep-awake channel and silent test double
app/lib/src/platform/game_haptics.dart haptic cue mapping and silent test double
app/android/app/src/main/kotlin/.../MainActivity.kt Android audio focus and keep-awake host
```

The original sword tuning is preserved: 32 px sprite, idle follow/bob/lean, three attack variants with 0.2 s, 0.2 s and 0.4 s recovery, lunge decay, slash spawn offsets and rotations, 1 damage per hit, Mumford's 5 health, shrine interaction offset `(0, 15)` and radius 27, cleanse 2000 units at 91 units/s, and one coin reward.

Phase 3 preserves the original Mumford timings and attack geometry: 0.46 s spawn, 1.0 s idle, 3.0 s walk, 1.5 s attack, 20 px/s walk speed, 600 px/s² acceleration, 241 px attack area, 0.583 s telegraph before three spears, spear travel 1.0 s, 6 damage frames at 16 fps, 3.0 s fade delay and 0.2 s fade. Fall respawn now applies 1 damage, camera shake, hit-stop and the 5-frame `awaken` animation.

Phase 4 preserves the original section order and per-section data. The intro gate costs 1 coin; halls cost 1 coin; combat sections use a free gate. Paying heals to full, forces the original dash, clears hazards and advances. Shops use the original four upgrades, starting prices of 1 and +1 escalation. Wave spawners use the original 16 s timer, 2 + iterations, 6-iteration growth cap and per-section enemy caps.

Phase 5 preserves the original presentation data: seven stems with default mute states and per-section mute patterns, four SFX with the original pitch range, sky/section/slash lights, section particle emitters and the screen-space background placement. It adds a 0.35 s section fade and applies the reduced-motion setting to camera shake.

Phase 6 adds platform behaviour without changing gameplay rules. `MainActivity` owns Android audio focus and `FLAG_KEEP_SCREEN_ON`; Dart owns immersive system UI, back-gesture pause/exit confirmation and haptics. Audio-focus loss pauses the simulation through the existing pause path, and focus gain deliberately does not auto-resume. Haptics are limited to dash, sword hit and player hurt and are gated by a persisted setting.

What is deliberately absent: controller support, a right-stick aim control, run saves and golden HUD snapshots. Stun and the unused horizontal spear are omitted because the original has no reachable transition and no use. There are no fake gameplay buttons: the attack button appears only after the sword is owned, the cleanse button only when a shrine is in range, and the return button only while cleansing.

## 4. Responsibility split

| Concern | Owner | Why |
|---|---|---|
| Menus, settings, pause, game over, shop UI | Dart | Flutter UI is the right tool; no gameplay rules |
| Touch/keyboard/mouse/gamepad input mapping | Dart | Platform-specific; produces `InputFrame` |
| Gameplay simulation | Rust | Deterministic, testable, performance headroom |
| Combat math and damage | Rust | Rules must be testable without rendering |
| Enemy AI and state machines | Rust | Same |
| Waves, section progression, shops, upgrades | Rust | Same |
| Collision queries | Rust (analytic Phase 2; Rapier2D when needed) | Shared by all gameplay systems |
| Camera state (centre, zoom, shake) | Rust | Gameplay-driven feel; snapshot to Dart |
| Rendering, draw order, sprite atlases | Dart | Flutter Canvas; no simulation rules |
| Animation frame selection | Dart, from Rust animation enum + `animation_time` | Presentation concern |
| Particles and cosmetic effects | Dart | Thousands of particles must not cross the FFI boundary |
| Audio playback, stem mixing | Dart | Platform audio; Rust emits audio/mood events |
| Haptics | Dart | Platform service |
| Settings persistence | Dart | UI/platform concern |
| Run state and gameplay persistence | Rust (in memory) | No original run save; settings only |

Rule: if a change can alter gameplay outcomes, it belongs in Rust and needs a Rust test. If it only changes how something looks, sounds or is presented, it belongs in Dart.

## 5. Dart–Rust boundary

### 5.1 Bridge

Use `flutter_rust_bridge` v2 (FRB) with generated bindings. Do not hand-edit generated files. Pin the FRB version in `app/pubspec.yaml` and `rust/monolith_core/Cargo.toml`; CI checks that generated code is current.

Why FRB:
- Mature Flutter↔Rust bridge with Android NDK integration through Cargokit.
- Generates type-safe Dart bindings for structs and enums.
- Supports synchronous calls, which are appropriate for a 60 Hz tick.
- Avoids hand-written JNI/FFI glue and platform channel serialization.

Alternatives considered:
- Hand-written `dart:ffi` + C ABI: fewer generated files, but more unsafe glue, manual memory management and error-prone struct layouts.
- Platform channels: too slow and stringly typed for 60 Hz snapshots.
- JSON over FFI: simple but allocates and parses every frame; avoid.

### 5.2 Exposed API (conceptual)

```rust
pub struct GameCore { /* Rust-owned state */ }

impl GameCore {
    pub fn new(seed: u64) -> anyhow::Result<Self>;
    pub fn load_room(&mut self, room: RoomDefinition);
    pub fn tick(&mut self, input: InputFrame, delta_seconds: f64) -> anyhow::Result<GameSnapshot>;
    pub fn game_snapshot(&self) -> GameSnapshot;
    pub fn set_paused(&mut self, paused: bool);
    pub fn reset(&mut self, seed: u64);
}
```

- `GameCore` is an opaque Rust object held by Dart (`RustOpaque`/generated handle).
- `load_room`, `game_snapshot`, `set_paused` and `tick` are synchronous; asset decoding is async in Dart before the room is passed in.
- `load_sections(data, start_index)` loads the generated section chain; `buy_upgrade(kind)` performs a shop purchase in Rust.
- Section, wave, shop, gate and upgrade state cross the boundary only through `GameSnapshot`.
- `tick` receives the current input and advances the simulation by a fixed number of 60 Hz steps based on elapsed time supplied by Dart. Dart may call `tick` once per display frame; Rust owns the accumulator.
- `tick` returns a complete `GameSnapshot` including player, camera, pickups, sword, slashes, enemies, beam telegraphs, spears, shrines, coins and HUD; events are not yet a separate stream.
- `set_paused` stops simulation time but keeps the snapshot available for the pause overlay.
- `dispose` releases Rust resources when the game page is destroyed.

### 5.2a Phase 1A API (implemented)

The Phase 1A surface is intentionally small. It proves that Dart can load the Rust library, call sync functions, hold an opaque Rust object, exchange errors and advance a fixed-step clock.

```rust
pub struct CoreInfo {
    pub name: String,
    pub version: String,
    pub api_version: u32,
    pub fixed_step_hz: u32,
    pub target: String,
    pub build_profile: String,
}

pub struct CoreHealth {
    pub healthy: bool,
    pub api_version: u32,
    pub tick: u64,
    pub simulated_seconds: f64,
    pub step_seconds: f64,
    pub dropped_seconds: f64,
}

pub struct TickReport {
    pub steps: u32,
    pub tick: u64,
    pub simulated_seconds: f64,
    pub clamped: bool,
    pub dropped_seconds: f64,
}

pub struct SelfTestReport {
    pub iterations: u32,
    pub ticks: u64,
    pub simulated_seconds: f64,
    pub checksum: u64,
    pub passed: bool,
}

pub fn core_info() -> CoreInfo;
pub fn echo(message: String) -> EchoReply;
pub fn self_test(iterations: u32) -> anyhow::Result<SelfTestReport>;

#[frb(opaque)]
pub struct GameCore { /* FixedStepClock + seed */ }

impl GameCore {
    pub fn new(seed: u64) -> anyhow::Result<Self>;
    pub fn advance(&mut self, delta_seconds: f64) -> anyhow::Result<TickReport>;
    pub fn health(&self) -> CoreHealth;
    pub fn snapshot(&self) -> CoreSnapshot;
    pub fn reset(&mut self, seed: u64);
    pub fn seed(&self) -> u64;
}
```

Dart enforces a contract at startup (`CoreContract`): name `monolith_core`, API version 1 and fixed step 60 Hz. A mismatch disposes the core and shows a startup error. `RustGameCoreService.initialize` initializes the native library once and converts load failures into `StartupFailure`; the app never falls back to a fake core.

The implemented gameplay API is `GameCore.tick(InputFrame, deltaSeconds) -> GameSnapshot`; `GameHandle` was the design placeholder and is not a separate type. `GameSnapshot` carries player, camera, pickups, sword, slashes, enemies, beam telegraphs, spears, shrines, coins, HUD and flow state. Dart calls `tick` from its `Ticker` and never advances gameplay rules itself.

### 5.3 Input frame

The implemented `InputFrame` is a typed FRB struct:

```text
InputFrame {
  move_x: f64
  move_y: f64              // raw axis; Rust applies the original /2
  dash_pressed: bool
  aim_x: f64               // last nonzero movement direction, normalised
  aim_y: f64
  attack_pressed: bool     // edge, consumed once
  attack_held: bool        // held; drives the original auto-combo queue
  cleanse_pressed: bool    // edge
  return_sword_pressed: bool // edge
}
```

The earlier bitfield sketch was not implemented because typed booleans are clearer across FRB and have no measurable cost at this scale. Dart latches edge-triggered actions between ticks so a tap is not lost when a display frame contains zero or multiple fixed steps. Rust consumes edges once. Aim uses the last nonzero movement direction on touch; mouse/controller aim remains future work.

Aim:
- Mouse: Dart converts pointer position to world coordinates using the camera from the last snapshot, then computes a normalised direction from the player.
- Touch: movement direction. A right-stick aim control is deferred; the original mouse aim has no direct touch equivalent.
- Controller: right stick; apply the original 0.8 magnitude dead zone.

### 5.4 Render snapshot

The snapshot is a complete, self-contained view of the simulation for one render frame. It contains no asset paths and no Flutter types. The implemented `GameSnapshot` is:

```text
GameSnapshot {
  api_version: u32
  tick: u64
  paused: bool
  room_loaded: bool
  player: PlayerSnapshot
  camera: CameraSnapshot
  pickups: Vec<DashPickupSnapshot>
  sword: SwordSnapshot
  slashes: Vec<SlashSnapshot>
  enemies: Vec<EnemySnapshot>
  shrines: Vec<ShrineSnapshot>
  coins: Vec<CoinSnapshot>
  hud: HudSnapshot
  section: SectionSnapshot
  events: Vec<GameEvent>
}
```

View structs carry stable IDs, positions, facing, animation enum + time, health, state enums and flags. Rust never knows frame counts or file names; Dart selects frames from the animation clips.

`GameEvent` is a one-shot channel inside the snapshot. Rust drains events in `GameCore::tick`, so a snapshot never replays an old sound or effect. Event kinds cover sword, cleanse, coin, gate, section, hazard, shop, spawn, damage and game-over facts. Flutter currently maps only `SwordPickup`, `SwordSwing`, `SwordHit` and `CleanseCompleted` to the four SFX that exist in the original. The other event kinds are available for haptics and future presentation but do not invent sounds. Camera shake and hit flash remain derived from snapshot state.

### 5.5 State transfer format and performance

Phase 1A uses FRB-generated typed structs. This is the simplest maintainable option and keeps the boundary readable.

Budget: the snapshot is expected to stay under ~10 KB with 25 enemies, ~75 spears and ~20 pickups. At 60 Hz that is ~600 KB/s of transient data, which modern Android devices handle.

Optimisation path if profiling shows a problem:
1. Measure the FRB serialization cost in `tool/test_integration.sh` and Android profile mode.
2. If `tick` plus serialization exceeds 2 ms on the target device, add a versioned binary snapshot (`Vec<u8>`) with a hand-written codec in Rust and Dart, tested by round-trip and golden fixtures.
3. Do not optimise before measuring.

The boundary is versioned from day one (`snapshot.version`, `InputFrame` layout). A mismatch fails loudly in debug builds.

### 5.6 Threading and frame loop

Initial design: `tick` is called synchronously from the Flutter UI thread once per display frame.

- Fixed step: 1/60 s.
- Dart clamps `dt_seconds` to avoid spiral-of-death after a stall.
- Rust accumulates time and runs 0..N fixed steps; input is applied to each step in the frame.
- Rust returns `interpolation_alpha`; Dart interpolates render positions between the previous and current snapshots.

If the measured tick budget is exceeded, move the Rust simulation to a dedicated isolate/worker thread and double-buffer snapshots. The boundary API stays the same; only the call site changes. Do not add threading in Phase 1B without evidence.

### 5.7 Determinism

- Fixed 60 Hz step; no frame-rate-dependent gameplay.
- Rust-owned RNG (`rand` with a seeded `SmallRng` or `ChaCha8Rng`) for enemy wander, spear offsets, sound-pitch-like values (Rust emits a normalized value; Dart maps to pitch).
- Separate cosmetic RNG in Dart for particles and shake jitter; cosmetic randomness must never affect gameplay.
- Tests use fixed seeds and scripted inputs.
- Cross-platform bit-exactness is not required (single-player, local). Same-platform reproducibility is required for tests.

## 6. Simulation design

### 6.1 Entities and data layout

Start with plain structs and vectors, not a full ECS. The current implementation is:

- `Player`
- `Sword`
- `Vec<Mumford>` (currently stationary targets)
- `Vec<Shrine>`
- `Vec<Coin>`
- `Vec<Slash>`
- `Vec<PickupState>` (dash pickups)
- `RoomDefinition` (tiles, spawn, sword, shrines, interaction radius, enemies)
- `GameCore` (health, currency, cleanse power, hit-stop, pause, room-loaded flags)

`Vec<Projectile>`, shops, sections and run upgrades remain future work. Why not ECS: the entity count is small (≤25 enemies, ≤75 projectiles), the systems are tightly coupled to a single game, and an ECS would add complexity without a measurable benefit. Revisit only if profiling or content growth demands it.

Why not ECS: the entity count is small (≤25 enemies, ≤75 projectiles), the systems are tightly coupled to a single game, and an ECS would add complexity without a measurable benefit. Revisit only if profiling or content growth demands it.

### 6.2 Collision

Phase 2 uses analytic collision, not Rapier2D:

- Floor membership is an exact diamond test with the original 6 px margin and the player foot offset of 10 px.
- Sword slashes use the original polygon vertices, scaled and rotated by the attack variant, and are tested against the Mumford hurt circle.
- Player and enemy bodies are circles for overlap tests; the player's small body and larger hurtbox remain separate values.
- Coin attraction uses a distance threshold and a constant 120 px/s home speed.
- No physics engine dependency was added.

Why analytic: the Phase 2 shapes are a diamond floor, three slash polygons and circles. An analytic test is smaller, deterministic, dependency-free and directly testable against the original scene numbers. The original Godot `Area2D` overlap semantics are approximated by the same polygon/circle geometry.

Rapier2D remains a candidate for later phases if waves or many projectiles justify a solver. Phase 3 keeps the same analytic approach for Mumford and spears. If Rapier2D is introduced, the tuning and the boundary snapshot must not change.

Alternatives:
- Rapier2D now: robust, but adds a large dependency and tuning surface before it is needed.
- `parry2d` only: good shapes/queries, but we would still write the controller and sensor bookkeeping.
- No physics crate, pure manual math: chosen for Phase 2.

### 6.3 Fixed timestep and original frame-rate dependencies

The original mixes `_physics_process`-like movement (delta-based) with `_process` per-frame logic. The port normalises everything to 60 Hz:

- Cleanse progress: `cleanse_power * 60` units per second, plus the shrine timer's 1 unit/s. Base 1.5 → 90 units/s; 2000 units ≈ 22.2 s. Upgraded 3.0 → 180 units/s; ≈ 11.1 s.
- Camera lean: convert per-frame lerp constants to exponential smoothing with a 60 Hz equivalent.
- Shrine/attack/idle/walk timers already use seconds; keep them.
- Animation playback is presentation-only and uses `anim_time`; it does not drive gameplay.

Document each normalisation in the code and in `docs/TESTING.md` regression cases.

### 6.4 Section data

The original level layout is hand-authored in Godot scenes: tile instances on a 32 × 16 grid, each with shrine/shop flags, plus spawn positions, next section, next-level position, camera zoom, colors and audio settings.

Phase 4 implements the converter inside `tools/extract_game_assets.py`. It parses the recovered `.tscn` files and emits `app/assets/game/sections.json`:

```json
{
  "sections": [
    {
      "name": "combat_section_1",
      "spawn": {"x": 29, "y": -17},
      "tiles": [{"x": 29, "y": -17}],
      "dashPickups": [],
      "sword": null,
      "shrines": [],
      "shops": [],
      "gate": {"x": 0, "y": 0, "cost": 0, "nextIndex": 3, "exitRadius": 32},
      "exit": {"x": 260, "y": -137},
      "wave": {"enabled": true, "maxEnemies": 16, "baseSpawnAmount": 2, "maxIterations": 6, "intervalSeconds": 16, "spawnPositions": []},
      "gateEnemies": [],
      "cameraZoom": 0.6,
      "canvasColor": [0.8, 0.427, 0.098, 1],
      "backgroundColor": [0.302, 0.216, 0.102, 1],
      "audioMutes": [false, false, false, false, false, false, false]
    }
  ],
  "enemyTemplate": {"kind": "mumford", "maxHealth": 5, "...": "..."}
}
```

The JSON is generated, committed and validated against the audit. Dart parses it and passes `SectionsDefinition` to Rust through `loadSections`; Rust owns the active section, wave, shops, gate and run state. The extractor is read-only against `original-godot/`; CI reruns it and fails on drift.

Tile collision uses the original diamond footprint with a 6 px margin. The original dynamic edge walls (`tile_wall.gd`) disable collision when the player's floor sensor overlaps a check area. The migration reproduces the observable effect with a contiguous-floor model: the player moves across connected tiles and falls at open edges. This remains a fidelity risk to validate with side-by-side play.

Two deliberate corrections are recorded in the extractor and handoff:
- Hall spawn is placed on the first floor tile because the original entrance origin is off the floor; off-floor gates are moved to the nearest reachable tile, and paid hall gates go to the adjacent tile so they are not paid on spawn.
- Shops and shrines survive gate payment, because the original frees every section object and would erase the hall shop.

## 7. Rendering architecture

### 7.1 Decision: custom Flutter Canvas renderer, not a game engine

Use a dedicated rendering layer inside Flutter:
- A `GameView` widget with a `Ticker`.
- A `CustomPainter` (or a small `RenderBox`) that draws a sorted display list every frame.
- `RepaintBoundary` around the game surface.
- `ui.Image` atlases loaded from `rootBundle`.
- `Canvas.drawAtlas` / `drawImageRect` for sprites.
- `FilterQuality.none`, `isAntiAlias = false`, integer pixel snapping for pixel art.

Why not Flame:
- The simulation is already in Rust; Flame's component/game loop would duplicate or fight the authoritative loop.
- Flame's collision system would duplicate Rust collision.
- We need precise control over isometric draw order, lighting blend modes and snapshot interpolation.
- Fewer dependencies and less framework surface.

Why not a Rust renderer (wgpu/OpenGL) in a platform view:
- Adds a texture bridge, surface lifecycle, shader/asset pipeline and platform-view complexity.
- The game is modest 2D pixel art; Flutter's Canvas is sufficient.
- Revisit only if profiling proves Flutter cannot hit the frame budget.

Why not embed Godot:
- Does not meet the Flutter + Rust target.
- Ships a second engine and its runtime.
- The original is Godot 3.5 (EOL) and recovered from a PCK, not a maintained source project.

Flame remains a fallback if the custom renderer becomes unmaintainable. The decision is recorded as an ADR and can be revisited with evidence.

### 7.2 Coordinate system and camera

- Logical UI canvas: 640 × 360, scaled to the device with `BoxFit.contain` and safe-area insets.
- World: pixels, y-down; isometric diamond grid (32 × 16 step).
- Camera transform: world → screen using camera centre, zoom (0.4–0.8) and shake offset from the snapshot.
- Draw order:
  1. Background gradient / sky.
  2. Far lighting / background particles.
  3. Tile platforms and pillars (z-index layers).
  4. Tile walls.
  5. Y-sorted actors (player, sword, enemies, projectiles, pickups, shrines, shops, buttons).
  6. Foreground effects (slashes, dust, cleanse effect).
  7. Lighting overlay (multiply/plus).
  8. HUD (separate Flutter widget layer).
- Y-sort key: `(z_index, y, stable_id)`. Match the original `z_index` values for tiles, walls, pillars and the sword's cleanse state.

### 7.3 Snapshot interpolation

Dart keeps the previous and current snapshots. For each entity with a stable ID:
- `render_pos = lerp(prev.pos, curr.pos, interpolation_alpha)`.
- If an entity is new, use `curr.pos`; if removed, drop it.
- Animation time uses `curr.anim_time`; do not interpolate frame indices.
- Camera uses the current snapshot; optionally smooth zoom with the snapshot's zoom target.

This avoids visible 60 Hz stepping on 90/120 Hz displays.

### 7.4 Sprites and animation

- Asset pipeline extracts every `SpriteFrames` animation from the original scenes, preserving the exact frame order and speed.
- Generated manifest:
  ```json
  {
    "player_idle": {"atlas": "actors", "frames": [[0,0,32,32], ...], "fps": 14, "loop": true},
    "mumford_attack": {"atlas": "enemies", "frames": [...], "fps": 12, "loop": false}
  }
  ```
- Rust emits `AnimId` + `anim_time`; Dart selects `frame = floor(anim_time * fps) % frame_count` for loops, or clamps for one-shots.
- One-shot animations are restarted by Rust resetting `anim_time` on state entry.
- Facing: Rust emits `facing` (−1/1) and `flip_h`; Dart mirrors the sprite.
- Hit flash: draw the sprite through a white color filter or a pre-generated white silhouette; match the original 0.2 s flash.
- Do not reorder frames by filename. The audit contains examples of non-sequential order.

### 7.5 Lighting, particles and post-processing

- `CanvasModulate` tint: draw the world into a layer and apply a multiply color filter, or pre-tint sprites. Use `saveLayer` + `BlendMode.multiply` for the global tint.
- `Light2D` textures: draw additive light sprites with `BlendMode.plus`; scale/position from the section data. The sky light is a very large texture (9000 × 1080); consider downscaling or tiling it for memory.
- Background gradient: `LinearGradient` shader on a full-screen rect.
- Level particles: Dart-only particle system, seeded cosmetic RNG, 2,000 stars in intro and 900 later. Use `drawPoints`/small quads or a pre-rendered star texture; do not send 2,000 particles through FFI.
- Camera shake: use the snapshot's shake offset; optionally add a tiny Dart-only jitter. Haptics on the same events as the original.
- No bloom, blur or post-processing beyond blend modes unless profiling shows headroom and the look requires it.

### 7.6 HUD and menus

- HUD is a Flutter widget tree above the game surface, using the 640 × 360 logical canvas and Bebas Neue.
- Health hearts, dash charges, currency counter, cleanse prompt, shop prompt, pause overlay, game-over overlay.
- Menus: title, settings, pause, game over. These are new Android UX, not new gameplay.
- The shop is a gameplay interactable in Rust; its menu is Flutter UI. Rust owns prices, affordability and purchase results; Dart sends an `INTERACT`/purchase intent and renders the result. Do not duplicate price math in Dart.
- Do not ship fake buttons. If a setting or menu item has no implementation, it does not appear.

## 8. Audio architecture

Decision: use `flutter_soloud` 5.6.1 (SoLoud) behind a `GameAudio` interface.

Why:
- Low-latency SFX suitable for a sword game.
- One mixing engine for seven music stems; start all stems together and control per-stem volume/mute.
- Decodes MP3 to PCM and loops without ExoPlayer's loop gaps.
- Supports many simultaneous voices (slashes, hits, spears).

Alternatives rejected:
- `audioplayers`: separate players per stem can drift and loop gaps are more likely.
- `just_audio`: capable, but separate players and heavier for short SFX.
- Native platform channels: unnecessary complexity.

Implemented:
- `app/lib/src/audio/game_audio.dart` defines `GameAudio`, `SilentGameAudio` for tests and `MonolithAudio` for SoLoud.
- `initialize()` loads the seven stems and four SFX from `assets/game/audio.json`. Failure leaves the game silent; it never blocks gameplay.
- `startMusic()` plays every stem with `looping: true` in one pass, then applies section mutes and volumes.
- `applySectionMutes()` stores the seven booleans from `SectionSnapshot.audioMutes`; `_applyVolumes()` maps index → stem and falls back to `defaultMuted`.
- `playSfx()` maps four `GameEventKind`s: `SwordPickup` → `unsheath`, `SwordSwing` → `woosh`, `SwordHit` → `sword_hit_3`, `CleanseCompleted` → `monolith done`.
- The swing uses the original pitch range (`pitchMin`/`pitchMax`) from the stream's random pitch settings.
- Decibels become linear volume with `10^(dB/20)`; `-60 dB` is treated as silence.
- `setVolumes()` receives master/music/effects values from settings; master scales both channels, and `setMuted()` silences both.
- `pause()`/`resume()` set the pause flag on every stem handle. `GamePage` calls them from the pause menu and app lifecycle.
- `dispose()` stops handles and disposes every source.

Not implemented:
- An explicit 10–20 ms volume ramp; SoLoud volume changes are applied directly.
- A separate master audio bus. The master setting multiplies the existing per-stem and SFX gains; it is an additive Android control, not an original Godot bus.
- Explicit Android audio focus is implemented by `MainActivity` and `AndroidGamePlatform`; focus loss pauses, focus gain does not auto-resume. Device verification is pending.
- SFX for events without an original sound. Coin, dash, damage, gate, shop and UI events stay silent.

Risk: stem synchronization and loop gaps are unverified on Android. Validate with a full-loop device check; if SoLoud drifts, fall back to pre-mixed stem combinations or a single mixed track per mood.

## 9. Input architecture

### 9.1 Action mapping

| Game action | Touch | Keyboard/mouse | Controller |
|---|---|---|---|
| Move | Floating left stick | WASD / arrows | Left stick / D-pad |
| Aim | Movement direction | Mouse position | Right stick (deferred) |
| Attack | Attack button (hold for combo) | Left mouse | RB |
| Dash | Dash button | Space | A |
| Cleanse | Cleanse button (contextual) | F | X |
| Return sword | Return button (contextual) | Right mouse | B |
| Pause | Pause button / back gesture | Enter | Start |

Touch controls are a new requirement. They must not change the underlying rules: the same `InputFrame` is produced, and Rust applies the same movement/aim/dash/attack semantics.

### 9.2 Touch layout

- Left half: floating joystick; appears where the thumb lands, with a visible base and knob.
- Right half: attack (large), dash, cleanse, return. Cleanse/return are contextual and disabled when not applicable; do not show fake enabled buttons.
- Aim: movement direction. A right-stick aim control is deferred; the original mouse aim has no direct touch equivalent.
- Safe areas and notches: keep controls inside `MediaQuery.padding`.
- Haptics: selection click on dash, light impact on sword hit, medium impact on player hurt; all gated by the persisted setting.
- Landscape orientation, immersive fullscreen, keep screen awake during play.

### 9.3 Keyboard/mouse and controller

- Preserve the original bindings for desktop/dev builds.
- Controller support is deferred. Do not add a gamepad package without an ADR and a roadmap phase.
- Input source switching mirrors `GlobalStats.keyboard_and_mouse_support`: last used device wins.

## 10. Android integration

### 10.1 Android application structure

```
app/android/
  app/
    build.gradle.kts             min/target SDK, NDK, ABI filters, signing
    src/main/AndroidManifest.xml landscape, label/icon, no unnecessary permissions
    src/main/kotlin/.../MainActivity.kt  FlutterActivity host
  build.gradle.kts
  gradle.properties
  settings.gradle.kts
  key.properties                CI-only, never committed
```

- `MainActivity` extends `FlutterActivity`; there is no native game UI. All UI is Flutter. `MainActivity` exposes `monolith/platform` for audio focus, keep-awake and focus-change callbacks.
- Cargokit packages the Rust `.so` files into the APK's `jniLibs` for the selected ABIs.
- Flutter assets (atlases, audio, fonts, section JSON) are bundled under `app/assets/`.
- `AndroidManifest.xml` declares landscape orientation, the application label/icon, and no network/storage/location permissions.
- `build.gradle.kts` reads `key.properties` only when it exists; debug builds do not require signing secrets.
- `local.properties` and `key.properties` are gitignored.

### 10.2 Platform behaviour

- Flutter Android host, Kotlin/Gradle.
- Orientation: landscape; lock in the manifest/activity.
- Fullscreen immersive mode; hide system bars during gameplay.
- Keep screen awake during gameplay (`wakelock`/platform channel).
- Lifecycle:
  - `AppLifecycleState.paused/inactive`: pause simulation and audio.
  - `resumed`: show pause overlay; do not auto-resume without user action.
  - `detached`: dispose the Rust handle and audio.
- Back button/gesture: open the pause menu; from the menu, confirm exit.
- Audio focus: request and handle loss; duck or pause.
- Haptics: Flutter `HapticFeedback` or a small platform channel; no vibration permission needed for `HapticFeedback`, but verify on target devices.
- Permissions: none required for the core game. Do not add internet, storage, location or analytics permissions.
- ABIs: `arm64-v8a` (primary), `armeabi-v7a` (optional), `x86_64` (emulator). Build a universal release APK initially; add split APKs only if the universal size becomes a problem. Debug builds are universal for easy device/emulator installation.
- NDK: pin a version in `app/android/app/build.gradle` and CI. Rust Android targets: `aarch64-linux-android`, `armv7-linux-androideabi`, `x86_64-linux-android`.
- Min SDK is 24 and target SDK is 36 (Flutter 3.50 defaults; recorded in Phase 1A). Revisit target SDK at release time if Google Play requires a newer level.
- Application ID/display name/icon/version: decide with the user; do not reuse the Godot jam name by accident.
- Signing: release keystore only in GitHub Actions secrets; never in the repository. See `docs/CI_CD.md`.

## 11. Persistence

The original has no save system. Do not add a run save or meta-progression.

Phase 7 persists presentation and configuration settings only:
- Theme, text scale, high contrast and reduce motion.
- Master/music/SFX volume, mute and haptics.
- Touch-control opacity.

Storage is one schema-versioned JSON string in `shared_preferences` under `settings.json`:
- Every write includes `schema: 2`.
- Loading prefers the JSON record; when it is absent, legacy per-key values are migrated.
- Corrupt JSON, non-object JSON and schemas newer than the build throw `FormatException`; `AppBootstrap` catches that and starts with defaults plus a visible warning.
- Individual fields are type-checked and clamped. Unknown theme names fall back to `system`.
- Writes are serialised through a queue so rapid slider updates cannot complete out of order.
- The controller updates the in-memory value first, then persists asynchronously; storage never blocks the game loop.
- A failed write leaves the session value in place and surfaces a warning; it does not crash gameplay.

Run state stays in Rust memory and resets on app restart, matching the original. There is no checkpoint, run save or permanent progression.

## 12. Asset pipeline

1. Treat `original-godot/` as read-only.
2. Extract animation metadata from `.tscn` `SpriteFrames`:
   - animation name, exact frame order, fps, loop.
   - Do not sort by filename.
3. Pack frames into atlases (Phase 2):
   - `actors.png` (player, sword, enemies, pickups)
   - `effects.png` (slashes, dust, breath, beams, spears, cleanse)
   - `environment.png` (tiles, props, shrine, shop, buttons)
   - `lighting.png` (light textures; consider separate large textures)
   - `ui.png` (HUD, cards, icons)
4. Generate a manifest with frame rects and animation metadata.
5. Copy audio:
   - 7 stems + 4 used SFX.
   - Do not bundle unreferenced `theme.mp3`, `sword_hit.mp3`, `sword_hit_2.mp3` unless a later decision uses them.
6. Fonts:
   - Bebas Neue only; include the OFL license text.
   - Do not bundle Pixeled or Retro Gaming.
7. Convert section scenes to JSON (Phase 4).
8. Validate:
   - Every manifest entry exists and is in bounds.
   - Frame counts match the audit.
   - Atlas dimensions are power-of-two-friendly (not required, but good for GPU).
   - No missing audio/font files.
   - No unused fonts/audio in the app bundle.
9. Never edit original PNGs/MP3s. If an asset must be adjusted (e.g., downscale sky light), write a generated derivative and document it.

## 13. Performance and memory targets

These are targets to validate, not measured facts.

- Simulation: < 2 ms per 60 Hz tick on a mid-range Android device (excluding rendering).
- Snapshot serialization: < 0.5 ms per tick.
- Frame: 60 fps sustained; < 16.6 ms per frame in profile mode.
- Memory: < 200 MB peak; no unbounded growth across 30 minutes of section loops.
- APK: < 60 MB universal; split APKs smaller.
- Load time: < 3 s to title on a mid-range device.
- No per-frame allocations in the renderer hot path where avoidable (reuse lists, atlas handles).
- Particle budget: 2,000 stars in intro, 900 later; degrade gracefully on low-end devices.

Measure with Flutter DevTools, Android Studio profiler, `flutter run --profile`, and Rust benchmarks. Record results in `PROGRESS.md`.

## 14. Testing and CI summary

- Detailed strategy: [`docs/TESTING.md`](docs/TESTING.md).
- CI/CD design and secrets: [`docs/CI_CD.md`](docs/CI_CD.md).
- Rust unit/integration tests are the primary gameplay safety net.
- Dart unit/widget tests cover input, rendering math, HUD, menus and settings.
- Boundary tests load the real host Rust library and run scripted ticks.
- Android debug builds run in CI and upload APKs.
- Release builds are signed only in CI with GitHub secrets, verified with `apksigner`, and published as GitHub Releases.
- CI is authoritative; local toolchains are optional.

## 15. Architecture decision record (ADR)

| ID | Decision | Alternatives | Rationale | Status |
|---|---|---|---|---|
| ADR-001 | Rust owns the authoritative simulation | Dart-only; Godot embed | Meets the target stack; deterministic; testable | Accepted |
| ADR-002 | Flutter owns UI, input and presentation | Flame; Rust renderer | Avoids a second game loop; precise control; fewer deps | Accepted |
| ADR-003 | `flutter_rust_bridge` v2 | dart:ffi; platform channels | Type-safe, maintained, Android NDK support | Accepted |
| ADR-004 | Typed FRB snapshot first; binary only if measured | Binary from day one | Simplicity; measure before optimizing | Accepted |
| ADR-005 | Fixed 60 Hz simulation with render interpolation | Variable timestep | Matches original feel; deterministic tests | Accepted |
| ADR-006 | Rapier2D for collision | Custom math; parry2d only | Robust capsules/sensors/character controller | Accepted |
| ADR-007 | Plain structs, no ECS | Full ECS | Small entity counts; less complexity | Accepted |
| ADR-008 | Custom Canvas renderer | Flame; wgpu | Sufficient for 2D pixel art; no engine overhead | Accepted |
| ADR-009 | SoLoud for audio | audioplayers; just_audio | Low latency; one mixer for seven stems | Accepted; device sync pending |
| ADR-010 | Settings persistence only; no run save | Full save system | Original has no save; avoid new meta-progression | Accepted |
| ADR-011 | Touch controls are a new input layer, not a rules change | Change gameplay for mobile | Preserve original rules | Accepted |
| ADR-012 | Do not ship unused fonts/audio | Ship everything | Licensing and size | Accepted |

| ADR-013 | Use the official `material_ui` package on Flutter 3.50 | `package:flutter/material.dart` | The Flutter 3.50 toolchain deprecates the old Material import; `material_ui` is the current official package | Accepted |
| ADR-014 | Use `shared_preferences` for settings only | File storage; database | Small, standard, sufficient for presentation preferences; no run save | Accepted |
| ADR-015 | Use synchronous FRB calls for `core_info`, `echo`, `self_test` and `GameCore::advance` | Async for everything | These calls are short; sync avoids event-loop latency and keeps the fixed-step probe simple | Accepted |
| ADR-016 | Application ID `com.seniortoasty.monolith`, display name `Monolith`, version `0.8.3+8003` for the Phase 9 background-modulation release | Placeholder IDs | Concrete identity needed for Android builds and artifacts; icon remains the Flutter default until a later decision | Accepted |
| ADR-017 | Verify APK ABIs, package, label and version in CI | Trust the build | Catches missing Rust libraries, wrong labels and version drift before upload | Accepted |
| ADR-018 | Run the Android emulator integration test on pushes and manual runs, not pull requests | Run on every PR | Keeps PR feedback fast while still proving native loading on `main` | Accepted |
| ADR-019 | Keep gameplay out of the Phase 1A UI | Fake gameplay screen | No placeholders; the foundation must be honest about what exists | Accepted |
| ADR-020 | Analytic floor test for Phase 1B; defer Rapier2D | Rapier2D immediately | The slice only needs floor/pickup queries; a 6 px margin approximates the original floor capsule. Add Rapier when combat collision needs capsules/sensors | Accepted (revisit in Phase 2) |
| ADR-021 | `GameCore.tick`/`GameSnapshot` is the gameplay boundary | Separate `GameHandle` wrapper | The opaque `GameCore` already owns the state; one handle avoids a redundant layer | Accepted |
| ADR-022 | Keep analytic collision for Mumford and spears | Add Rapier2D | The shapes are a capsule hurtbox, a circle body and a circle damage query; analytic math is deterministic, testable and avoids a new dependency | Accepted (revisit for waves/projectiles if needed) |
| ADR-023 | Omit the unreachable Mumford stun state and unused horizontal spear | Port every script branch | No transition enters stun and the horizontal spear is unused; porting them would add dead states and untested branches | Accepted |
| ADR-024 | One-shot `GameEvent` list inside `GameSnapshot` | Separate event stream; poll snapshot state | Audio needs exact hit/swing edges; draining events per tick avoids replay and a second boundary call | Accepted |
| ADR-025 | Additive lighting and deterministic point particles | Godot `Light2D`; GPU particle engine | Flutter Canvas has no direct `Light2D` blend; the approximation uses the original textures and data without a new renderer | Accepted; visual comparison pending |
| ADR-026 | Use a small `MethodChannel` for Android audio focus and keep-awake | Add `audio_session`/`wakelock` packages | Two platform operations do not justify two dependencies; the native code is small and needs no permission | Accepted; device verification pending |
| ADR-027 | Haptics only on dash, sword hit and player hurt | Vibrate on every event | These are the original feedback moments; more haptics would be invented feedback | Accepted |
| ADR-028 | Audio-focus loss pauses and never auto-resumes | Duck and resume automatically | The project rule is to show pause on resume and require user action; pausing avoids surprise gameplay | Accepted |
| ADR-029 | Persist settings as one schema-versioned JSON value with legacy migration | Keep individual preference keys | Gives one atomic record, explicit versioning and a place to recover from corrupt data; legacy values still migrate | Accepted |
| ADR-030 | Master volume multiplies music and SFX gains | Add a new audio bus; omit master | The original has no master bus, but Android users expect one; multiplying existing gains is simple, reversible and does not change the audio mix | Accepted |
| ADR-031 | High contrast changes the Material colour scheme; control opacity changes rendered touch controls | Add an overlay filter; add decorative toggles | Both settings have a direct, testable effect without replacing the original art or creating a second theme system | Accepted |
| ADR-032 | Release CI revalidates the candidate and enforces monotonic versions and `main` ancestry | Trust the ordinary CI run; publish any tag | A tag can point at unvalidated code; release preflight, version and branch gates prevent accidental downgrade, branch releases and unverified publication | Accepted |
| ADR-033 | Publish a universal APK plus per-ABI APKs, with combined checksums | Universal APK only; AAB only | Sideloading needs an installable file; per-ABI APKs cut the download from 68.7 MB to 22.8–27.9 MB without removing content; the universal APK stays for unknown devices | Accepted |
| ADR-034 | Defer AAB publication until Play distribution and licensing are approved | Publish the AAB now | An AAB is not directly installable from GitHub Releases; it builds and measures at 13.4 MB per-device download, so it is ready when the store path is approved | Accepted; revisit with Play/licensing decision |
| ADR-035 | Re-baseline APK size budgets to per-device 30 MB, universal 70 MB, AAB download 15 MB | Keep the 60 MB universal target | The universal APK carries three ABI copies of the engine; the old target measured the wrong artifact. Per-device size is what users download | Accepted |

## 16. Known risks and unresolved decisions

Risks:
- Asset/music/SFX licensing is unconfirmed. Public release is blocked until resolved.
- Original frame-rate-dependent logic and isometric collision are easy to get subtly wrong.
- The analytic diamond floor and slash polygons approximate Godot `Area2D`/capsule semantics; validate side-by-side and keep the original geometry as the source of truth.
- Moving enemies and spears use analytic collision in Phase 3; revisit Rapier2D only if measured gameplay or collision needs justify it.
- Flutter lighting/blend modes do not match Godot's `Light2D` exactly; additive drawing is an approximation.
- The 2000-particle hall needs profile-mode measurement on a mid-range device.
- Seven-stem audio sync, loop gaps and audio-focus behaviour on Android need validation.
- Touch control design changes the feel; needs playtesting.
- FRB/NDK/Cargokit build complexity and CI time.
- Release signing secrets and key ownership.
- Android emulator integration is configured in CI but has not yet been observed locally; no KVM is available in the Phase 1A sandbox.
- Release signing secrets and key ownership remain with the repository owner. Signed releases `v0.1.0`, `v0.2.0`, `v0.3.0`, `v0.6.0`, `v0.7.0`, `v0.8.0`, `v0.8.1` and `v0.8.2` were published by CI, and `v0.8.3` is the pending background-modulation release; local builds without `key.properties` still fall back to debug signing and must never be distributed.

Unresolved decisions (see audit §12 for the full list):
- Fix or preserve original bugs.
- Touch aim policy.
- Controller support priority.
- Audio engine confirmation (SoLoud chosen; device validation pending).
- Resolution/aspect adaptation.
- Application icon (the current icon is the Flutter default).
- Play Store vs sideload. Sideload is the current release channel (universal + per-ABI APKs); the AAB is built and measured but not published. Play distribution remains an owner decision tied to licensing.
- Restart/menu scope.

## 17. What Phase 1A, Phase 1B, Phase 2 and Phase 3 proved

Phase 1A proved:
- A Flutter app and Rust crate exist and build.
- FRB generates working bindings; the host Rust library is callable from Dart.
- The opaque `GameCore` advances a real fixed-step clock and returns deterministic reports.
- Native load failures and contract mismatches produce a real startup error with retry.
- Settings persist and the shell handles narrow and wide layouts.
- Rust, Dart, widget and real boundary tests pass.
- Debug and release APKs build; native libraries and metadata verify.
- CI is configured to build, test, verify and upload APKs.

Phase 1B proved:
- The real player sprite moves and dashes in the extracted original intro room.
- The Rust player, dash, pickup, floor/fall and pause rules are tested and deterministic.
- Touch and keyboard input both produce `InputFrame`.
- The debug APK builds with the original assets and Rust library.
- No gameplay rules exist in Dart.
- Documentation is updated with actual commands and results.

Phase 2 proved:
- The real sword can be picked up and driven through all three combo variants in Rust.
- Slash polygons damage the real Mumford hurtbox, with hit flash and camera shake.
- Shrine cleansing completes at the normalized rate and produces one collectable coin.
- Health, invulnerability, hit-stop, death and game over work through the real boundary.
- The Flutter renderer draws the sword, slashes, Mumford, shrines, coins and cleanse effect.
- The HUD, contextual controls and game-over restart use real snapshots only.

Phase 3 proved:
- Mumford spawns, idles, walks toward the player or wanders, attacks, is damaged, dies and fades.
- The attack emits three beam telegraphs and then three vertical spears at the player with the original timing and offsets.
- Spears land, damage the player once, and fade without leaking entities.
- Fall respawn applies 1 damage, camera shake, hit-stop and the `awaken` animation.
- The Flutter renderer draws Mumford animation states, beam telegraphs, spear shadows, falling spears, landing effects and landed variants.
- The HUD shows a `SPEARS INCOMING` warning while any spear is falling.
- Rust, Dart, widget and real boundary tests pass locally; the debug APK contains the Phase 3 assets and libraries.

Phase 3 still needs:
- A physical-device or KVM emulator run of the Android integration test.
- Profile-mode frame-time and memory measurements on a mid-range device.
- Review and acceptance before Phase 5.

Phase 4 proved:
- The six original sections load in order with their real tiles, spawns, gates, exits, shops, shrines, wave positions and moods.
- The wave spawner produces the original counts, timing, caps and deterministic shuffled positions.
- Shops sell the four original upgrades at escalating prices, and purchases change real Rust statistics.
- The next-level gate deducts currency, heals, forces the dash and advances; invalid next sections never softlock.
- Currency, upgrades and health persist across section transitions.
- Flutter draws section tiles, the gate, shop floor, section tint, gate/wave HUD and a real shop overlay.
- Rust, Dart, widget and real boundary tests pass; a debug APK builds and verifies.

## 18. Phase 1B, Phase 2 and Phase 3 implementation details

### 18.1 Room data

`app/assets/game/intro_room.json` contains the 75 floor-tile centres, the player spawn, the two dash-pickup positions, the ground sword, three shrines, the shrine interaction radius and two Mumford test targets from `intro_section.tscn`, `test_level.tscn` and the original entity scenes. The second Mumford is a test-slice extension on an original floor tile, not original intro content. `tools/extract_game_assets.py` regenerates it, the player manifest and `combat_manifest.json` from the original scenes. The extraction is read-only against `original-godot/`.

Rust receives the room through `GameCore.loadRoom(RoomDefinition)`. Dart parses the JSON once and passes the same definition; Rust owns floor and pickup state.

### 18.2 Player simulation

`sim/player.rs` uses the original constants:
- Speed 85 px/s, acceleration/friction 850 px/s².
- Vertical input is divided by two before normalisation, preserving the isometric diagonal.
- Dash 318.75 px/s, decay 552.5 px/s², 0.5 s duration, 2 s recharge.
- Pickup radius 12 px; pickups increase `max_dashes` and refill charges.
- Dash input is a one-frame edge from Dart; holding the key does not repeat a dash.

The player uses a point foot at `position.y + 10` for the floor query. `sim/room.rs` treats each tile as a diamond and adds a 6 px margin, approximating the original capsule and avoiding gaps at tile seams. This is a deliberate Phase 1B simplification; it is not a physics engine.

Phase 3 fall behaviour: leaving the floor starts the 0.2 s `fallen` clip; the player returns to the last safe position, takes 1 damage (bypassing invulnerability, as in the original `_fall_damage`), shakes the camera, triggers 0.2 s hit-stop and plays the 5-frame `awaken` clip before control returns.

### 18.3 Camera and snapshots

`sim/camera.rs` follows the player at zoom 0.4 with a 32-world-unit velocity lean. `CameraSnapshot` carries `shake_x`/`shake_y` and strength; slash hits and player damage add shake in Rust.

`GameSnapshot` is copied across FRB once per display frame:
- `tick`, `paused`, `room_loaded`.
- `PlayerSnapshot`: position, velocity, facing, animation, animation time, dash charges/max, floor/fall, health, invulnerability, cleanse prompt and swing state.
- `CameraSnapshot`: x, y, zoom, shake.
- `DashPickupSnapshot`: id, position, collected.
- `SwordSnapshot`, `SlashSnapshot`, `EnemySnapshot`, `BeamStartSnapshot`, `SpearSnapshot`, `ShrineSnapshot`, `CoinSnapshot` and `HudSnapshot` for the Phase 2/3 combat loop.

### 18.4 Rendering and input

Dart renders with a single `CustomPaint`:
- Full-screen original background.
- Isometric tiles in Y order: wall, top and pillar sprites at the original offsets.
- Pickups with the original shadow and a small bob.
- Player frame selected from the manifest; horizontal flip for facing.
- `FilterQuality.none`, `isAntiAlias: false`, `CanvasModulate`-equivalent tint over the world.

Input is mapped to one `InputFrame`: keyboard WASD/arrows, Space dash, J attack, F cleanse, R return, Esc pause; touch joystick, dash, attack, cleanse and return buttons. The game page owns a `Ticker`, clamps delta to 250 ms and calls Rust. Pause stops the ticker and sets Rust paused; resume restarts it. Game over stops the ticker and offers a real reset.

### 18.5 Deliberate deviations

- The original `floor_area` capsule is approximated by a point plus 6 px margin.
- The original camera `offset_h/v` (2% of viewport) is approximated by a 32-world-unit lean.
- The original coin leak is fixed: the coin fades and is freed without waiting for a missing audio stream.
- Cleanse progress is normalized to 91 units/s at 60 Hz instead of depending on render frame rate.
- The original dash animation completion drives dash end; Phase 1B uses the 0.5 s animation duration explicitly.
- Fall respawn updates the last safe position while walking, rather than only at dash start; this is more forgiving and avoids respawning at the initial spawn after a long walk.
- Mumford stun and the unused horizontal spear are omitted; see ADR-023.
- Audio playback and SFX were implemented in Phase 5.

### 18.6 Mumford AI

`sim/enemy.rs` implements the observed original loop:
- Spawn: 0.46 s with a 0 → 1 scale and no damage.
- Idle: 1.0 s. The seeded RNG chooses walk-to-player with 1/3 probability and wander with 2/3.
- Walk: 3.0 s toward the player or a random wander point, speed 20 px/s, acceleration 600 px/s². A wander point outside the floor reverses direction.
- Attack: 1.5 s. At 0.583 s it emits three beam-start telegraphs and three spear targets at the player with offsets within ±45 x and ±40 y.
- Damage: 1 health per slash; white hit flash for 0.2 s; death fade 0.3 s; no drops.
- Stun is omitted because no transition reaches it.

The hurtbox and body are the original scene values: body offset `(5, 10)`, body radius 3, hurt offset `(5, 3)`, hurt radius 7, max health 5.

### 18.7 Beam and spear hazards

`sim/hazard.rs` implements:
- `BeamStart`: 8-frame telegraph at 16 fps, 0.5 s lifetime, additive presentation.
- `Spear`: spawns above the target, travels for 1.0 s, lands, damages the player once during the 6-frame landing window (16 fps), then waits 3.0 s and fades for 0.2 s.
- Damage radius 2.98 around the landing point; the player hurt point is `(x, y + 2)` with radius 5.
- Four landed variants selected from the seeded RNG; shadow scale and alpha grow during travel.
- `GameCore.update_hazards` resolves all hits in a tick against one invulnerability snapshot, then calls `damage_player` once per hit, preserving the 2 s invulnerability and 0.2 s hit-stop.

`tools/extract_game_assets.py` copies the beam and spear PNGs byte-for-byte from the original scenes and records the frame order in `combat_manifest.json`. `GameAssets` decodes them; `GameView` draws shadows, travel, landing effects and landed variants.


## 19. Phase 4 implementation details

### 19.1 Section loading

`GameCore.load_sections(data, start_index)` stores the generated sections and enemy template, then calls `load_section(index)`:
- Replaces the room tiles, spawn, dash pickups, sword, shrines and shops.
- Places the player at the section spawn with `player.place_at` and `sword.place_at`, preserving health, dash charges, currency and upgrades.
- Resets section-scoped enemies, telegraphs, spears, coins, gate state, active shop and wave state.
- Starts the wave spawner immediately when `wave.enabled`.
- Applies the section camera zoom and exposes canvas/background colors and audio mutes in `SectionSnapshot`.
- Rejects out-of-range section indices.

The gate is evaluated after player movement. It pays only when the player is within 8 px, has enough currency and the next index exists. Payment deducts currency, heals to full, forces the original dash, clears enemies/hazards/coins and starts the 0.35 s transition timer. Reaching the exit radius loads the next section. Shops and shrines are deliberately retained after payment. The intro gate's two authored enemies spawn when the player comes within 180 px, approximating `intro_combat._level_effect`.

### 19.2 Wave spawner

`sim/wave.rs` is the authoritative wave system:
- First wave on section load, then one wave every 16 s.
- Spawn count is `base_spawn_amount + iterations`, clamped by the per-section cap.
- Iterations stop growing at 6; the cap check happens before incrementing, matching the original.
- Spawn positions are shuffled with the seeded RNG; the list is cloned rather than mutated, so the exact Godot shuffle order can differ while counts, timing and determinism are preserved.
- `WaveSnapshot` reports enabled, active enemies, cap, iterations and seconds until the next wave.

### 19.3 Shops and upgrades

`ShopDefinition` carries the original interaction centre (the shop root is 26 px above the tile; its capsule is 19 px below the root) and the 10 px capsule radius. The shop opens when the player is within that radius. While open, Rust blocks attack and cleanse input, matching the original `shop_showing` guard. `buy_upgrade(kind)` validates affordability, deducts currency atomically, applies the effect and raises that upgrade's price by 1.

| Upgrade | Effect | Initial price | Escalation |
|---|---|---|---|
| Damage | `damage_power += 0.2`; sword damage multiplier updates | 1 | +1 |
| Cleanse | `cleanse_power += 1.5` | 1 | +1 |
| Health | `max_health += 1`; current health is unchanged | 1 | +1 |
| Dash | `max_dashes += 1`; refill charges | 1 | +1 |

Prices and upgrades persist across sections. `ShopSnapshot` exposes each item's kind, price and affordability; Flutter renders those values and calls `buyUpgrade`; it never calculates prices.

### 19.4 Presentation

`GameView` draws the active section's tiles, gate button with the original up/down and 12 cost frames, the animated shop floor and the section canvas/background tint. `GamePage` shows the gate prompt (`NEED n COINS FOR THE GATE`), wave status and the shop overlay with four real purchase buttons. The shop overlay only appears when Rust reports `activeShop >= 0`; it does not invent inventory.

Section mood changes are immediate; the 0.35 s section fade and section audio mutes are Phase 5 work.

## 20. Phase 5 implementation details

### 20.1 Audio manifest and section mutes

`tools/extract_game_assets.py` reads the seven `AudioStreamPlayer` nodes from `levels/test_level.tscn`, the bus names, the stream volume, the random pitch range and the loop flags. It copies the seven stems into `app/assets/game/audio/stems/` and the four used SFX into `app/assets/game/audio/sfx/`. It writes `audio.json` with:

- `stems`: stable order, id, file, source path, volume dB, default mute, send and loop.
- `sfx`: cue id → file, source, volume dB, pitch range and the originating scene.
- `unavailableTriggers`: original SFX references with no usable stream.
- `unusedSources`: original audio files that are not bundled (`theme.mp3`, `sword_hit.mp3`, `sword_hit_2.mp3`).

Each section's `audioMutes` array lives in `sections.json`, is in stem order and comes from the original `audio_settings` export. `GamePage` passes it to `GameAudio.applySectionMutes`; the audio service applies it by index and never decides which stem should be muted.

### 20.2 Presentation manifest

`presentation.json` contains:

- `skyLight`: texture, world position, rotation, scale, texture scale, energy and colour from the original `sky_light` node.
- `slashLight`: the original slash light parameters.
- `sections`: for each of the six scenes, the `Light2D`/light nodes and the `level_particles` `Particles2D` parameters (amount, lifetime, position, box extents, direction, speed, gradient).
- `background`: the `background_gradient` texture's screen-space position, scale, width and height.

The extractor resolves `ExtResource` textures to copied files under `app/assets/game/lighting/` and `app/assets/game/background_gradient.png`. `PresentationAssets` loads images once and caches them by path.

### 20.3 Rendering

`_GamePainter` draws in this order:

1. Screen-space background gradient with the section's `backgroundColor` modulate.
2. Save layer with the section's `canvasColor` modulate.
3. World camera transform, including shake unless reduced motion is enabled.
4. Section tiles, then section lights with additive blending.
5. Section particles as deterministic points.
6. Gate, shops, pickups, shrines and actors in Y order.
7. Slash light and slash geometry.
8. Restore layer, then the section fade overlay.

Light textures are drawn as rotated, scaled rects with `BlendMode.plus` and a colour filter. The original `Light2D` mode is not available in Flutter, so this is an approximation. Particle positions use a stable hash of particle index, section name and a 5 s cycle so they are deterministic without a simulation dependency.

### 20.4 SFX mapping and lifecycle

`GamePage` drains `snapshot.events` once per snapshot, calls `_syncAudio` and then plays the mapped cue. The audio object is initialized asynchronously; events that arrive before initialization are not replayed. `_syncAudio` applies the section mutes whenever the section index changes. Pause, resume and dispose follow the game pause state and app lifecycle.

### 20.5 Platform integration (Phase 6)

`GamePage` enters immersive-sticky mode and requests platform game mode when it initializes. `AndroidGamePlatform` calls `enterGameMode`, which requests `AUDIOFOCUS_GAIN` with `USAGE_GAME`/`CONTENT_TYPE_MUSIC`, sets `FLAG_KEEP_SCREEN_ON`, and installs a method handler for focus changes. Focus loss, transient loss and duck all route through the existing pause path; `AUDIOFOCUS_GAIN` is ignored so the player must resume explicitly. `dispose` abandons focus, clears keep-awake and restores edge-to-edge system UI.

Back is handled by `PopScope(canPop: false)`: the first back pauses, and a back while paused opens a leave confirmation. The pause overlay also exposes the same confirmation. Haptics are emitted from the same one-shot event drain as SFX: `Dash` → selection click, `SwordHit` → light impact, `PlayerDamaged` → medium impact. The setting is read on every event, so toggling it takes effect immediately.

### 20.5 Deliberate presentation deviations

- Lighting is additive, not Godot's `Light2D` blend modes.
- Particles are deterministic points, not a GPU particle system.
- The section fade is 0.35 s and does not tween mood colours.
- Background placement maps the original 640 × 360 design to the current view height and centres the design width.
- Only four SFX are played; the rest of the event stream is silent.

## 21. Phase 7 implementation details

### 21.1 Settings flow

`AppSettings` is the single typed settings model. `AppSettingsController` owns the current value, updates it synchronously, notifies listeners and then enqueues a save. The queue is a chained `Future`, so the last update is the last write even when several sliders move quickly. A save failure is stored in `persistenceError`; the session value stays applied and the UI can report the failure.

`SharedPreferencesSettingsStore` reads and writes one JSON object under `settings.json`. Schema `2` is current. If the JSON key is absent, it reads the legacy individual keys. If the JSON is malformed or from a newer schema, it throws `FormatException`; `AppBootstrap` catches it, uses defaults and exposes `settingsWarning`. Field-level corruption is handled inside `AppSettings.fromJson` with defaults and clamping.

### 21.2 Application

`MonolithApp` combines the Android system text scale with `AppSettings.textScale`, and combines the system `disableAnimations` flag with `AppSettings.reduceMotion`. The theme is built by `AppTheme.light`/`AppTheme.dark` with `highContrast` selecting `contrastLevel: 1.0`. The settings route and the game route read the same controller, so a change made in Settings is already applied when the game is opened and updates immediately when the game is in the background route.

`GamePage` registers one listener for audio, motion and control opacity. It applies master/music/SFX volumes and mute to `GameAudio`, passes reduce motion to `GameView`, and multiplies the touch-control opacity by the setting. The setting is not copied into a second state store.

### 21.3 Accessibility

- Text: app text scale multiplies the system scale. Layouts use scrolling and wrapping; settings was checked at 320 × 640 and 1200 × 800.
- Motion: the app toggle and the Android disable-animations flag both suppress camera shake. Gameplay timers are unchanged.
- Contrast: the high-contrast theme raises Material colour contrast; it does not recolour the original pixel art.
- Semantics: every settings slider has a container label; HUD health, currency, dash charges and cleanse progress have labels; spear, wave and gate warnings are live regions.
- Touch targets: the dash button is at least 48 × 48 logical pixels; the joystick, attack and contextual buttons keep their existing large targets.
- Audio: master, music and effects are separate; the mute switch disables both channels. Values are shown as percentages.

### 21.4 Deliberate scope limits

- No settings for control remapping or layout; the touch layout remains fixed and only opacity is configurable.
- No run save, checkpoint or meta-progression.
- No new audio bus or per-stem settings; master multiplies the existing gains.
- No new art, font or sound asset was added for settings.
