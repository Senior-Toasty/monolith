# Monolith — Migration Roadmap

Status: Phase 0 complete. Phase 1A (core foundation and Android build) complete. Phase 1B (player vertical slice) complete. Phase 2 (sword, combat and cleansing) complete. Phase 3 (enemies and hazards) complete, CI-verified and published as `v0.2.0`. Phase 4 (sections, waves, shops and progression) complete, CI-verified and published as `v0.3.0`. Phase 5 (presentation and audio) complete and CI-verified. Phase 6 (Android UX and platform) implemented and CI-verified; Android runtime acceptance pending.

Guiding rule: preserve working gameplay before adding polish. A phase is complete only when its acceptance criteria are met, its tests pass, and `PROGRESS.md` and `HANDOFF.md` are updated.

## Phase overview

| Phase | Name | Goal | Status |
|---|---|---|---|
| 0 | Audit and foundation | Understand the original; define architecture; document; CI plan | Complete |
| 1A | Core foundation and Android build | Flutter + Rust + FRB + Android build; real diagnostics and settings | Complete |
| 1B | Player vertical slice | Real player movement and dash in a real room | Complete (implementation); device runtime pending |
| 2 | Sword, cleansing and core HUD | Three-hit combo, damage, shrines, currency, health/dash/currency HUD | Complete (implementation); device runtime pending |
| 3 | Enemies and hazards | Mumford AI, telegraphs, spears, player damage/invuln/fall | Complete (implementation); device runtime pending |
| 4 | Sections, waves, shops and progression | Section loading, transitions, wave spawner, shops, upgrades | Complete (implementation); device runtime pending |
| 5 | Presentation and audio | Lighting, particles, VFX, camera shake, layered music, SFX | Complete; CI-verified; device acceptance pending |
| 6 | Android UX and platform | Touch controls, gamepad, lifecycle, haptics, performance | Implemented and CI-verified; device acceptance pending |
| 7 | Settings, accessibility and persistence | Settings only; no run save; accessibility options | Not started |
| 8 | Release engineering | Signed release APK, verification, GitHub Release | In progress — v0.1.0 published; gameplay release pending |
| 9 | QA and gameplay regression | Full playthrough, device matrix, performance, bug fixes | Not started |

---

## Phase 0 — Audit and foundation (complete)

### Scope and objectives
- Locate, extract and inspect the original Godot project.
- Inventory every gameplay system and asset.
- Evaluate the Flutter + Rust architecture for Android.
- Create the six source-of-truth documents plus audit/testing/CI detail.
- Define the migration phases and testing strategy.
- Establish GitHub Actions as the CI/CD system.
- Commit the Phase 0 foundation to `main`.

### Systems implemented
- None. This is an audit phase.

### Dependencies
- `recovered-project.zip` present in the repository.
- Godot 3.5.3 headless available for validation (downloaded in the sandbox; not a runtime dependency of the port).

### Required tests
- Static validation: `python3 tools/validate_original_project.py`.
- Godot 3.5.3 import and main-scene run (validation only).
- Runtime probes for sword damage, spear damage, currency pickup and beam lifetime.

### Acceptance criteria
- [x] Original ZIP located, hashed and extracted.
- [x] Full inventory documented in `docs/ORIGINAL_GAME_AUDIT.md`.
- [x] Flutter + Rust architecture and Dart–Rust boundary documented in `ARCHITECTURE.md`.
- [x] All six required documents exist and are consistent.
- [x] Detailed migration phases exist.
- [x] Testing strategy documented.
- [x] GitHub Actions strategy documented and initial workflows added.
- [x] Validation checks run and results recorded.
- [x] Phase 0 committed to `main`.

### Risks
- Original asset licensing is unresolved.
- The recovered project is a jam prototype with defects; "intended" behaviour sometimes has to be inferred.
- No Flutter/Rust/Android toolchain is available in the Phase 0 sandbox; builds must be proven in CI.

### Deliverables
- `AGENTS.md`, `rulestofollow.md`, `HANDOFF.md`, `PROGRESS.md`, `ROADMAP.md`, `ARCHITECTURE.md`
- `docs/ORIGINAL_GAME_AUDIT.md`, `docs/TESTING.md`, `docs/CI_CD.md`
- `tools/validate_original_project.py`
- `.github/workflows/ci.yml`, `.github/workflows/release.yml`
- `original-godot/` read-only reference copy

---

## Phase 1A — Core foundation and Android build (complete)

### Scope and objectives
Establish the smallest end-to-end Flutter + Rust + Android foundation that can be built, tested and verified by CI, without implementing gameplay. This phase proves the toolchain, the Dart–Rust boundary, the application shell and the Android packaging path.

### Systems implemented
- Flutter application shell in `app/`:
  - Startup gate with loading, error and retry states.
  - Responsive home page showing real Rust core information.
  - Diagnostics page with a real 600-tick self-test, echo round-trip and fixed-step probe.
  - Settings page with theme, text scale and reduce-motion preferences persisted through `shared_preferences`.
  - Material 3 theming through the official `material_ui` package for Flutter 3.50.
- Rust workspace in `rust/`:
  - `monolith_core` crate with a fixed 60 Hz clock, clamped frame deltas, tick accounting and deterministic snapshots.
  - Stable `CoreError` codes and actionable messages.
  - `GameCore` opaque handle with `advance`, `health`, `snapshot` and `reset`.
  - `core_info`, `echo` and `self_test` free functions.
  - 19 Rust unit tests.
- `flutter_rust_bridge` 2.13.0 integration:
  - Generated Dart and Rust bindings committed; no hand editing.
  - Idempotent native library initialization and a Dart-side API contract check.
  - Real host boundary test that loads the Rust library and exercises the API.
- Android host:
  - Application ID `com.seniortoasty.monolith`, display name `Monolith`, version `0.3.0+3000`.
  - NDK 28.2.13676358, Cargokit Rust builds, debug and release APK paths.
  - Release signing reads `android/key.properties` when present; secrets are never committed.
- Tooling and CI:
  - `tool/test_integration.sh`, `tool/verify_apk.sh`.
  - GitHub Actions: foundation, Rust, Flutter, binding drift, boundary integration, Android debug APK, manual emulator integration and signed release.
  - Pinned Flutter 3.50.3, Rust 1.100.1 and FRB 2.13.0.

### Dependencies
- Phase 0 accepted.
- Flutter 3.50.3, Dart 3.14.3.
- Rust 1.100.1 with Android targets.
- Android SDK 36, build-tools 36.0.0, NDK 28.2.13676358.
- Java 21 for local builds; CI uses Temurin 21.
- `flutter_rust_bridge` / codegen 2.13.0.

### Required tests
- Rust: `cargo fmt --check`, `cargo clippy -D warnings`, `cargo test`.
- Dart: `dart format --set-exit-if-changed`, `flutter analyze`, `flutter test`.
- Boundary: `tool/test_integration.sh` loads the host Rust library and exercises the generated API.
- Bindings: codegen must be idempotent and CI must reject drift.
- Android: debug APK builds, contains `libmonolith_core.so` for every packaged ABI, and passes `tool/verify_apk.sh`.
- Android runtime: emulator or physical-device integration test loads the native library and starts the app. The GitHub-hosted emulator job is manual because the runner has no KVM.
- Release: release APK builds, is signed with configured secrets, verifies with `apksigner`, and is published with a checksum.

### Acceptance criteria
- [x] `cargo fmt --all -- --check` passes.
- [x] `cargo clippy --workspace --all-targets --all-features -- -D warnings` passes.
- [x] `cargo test --workspace --all-features` passes (19 tests).
- [x] `dart format --output=none --set-exit-if-changed lib test integration_test` passes.
- [x] `flutter analyze` reports no issues.
- [x] `flutter test` passes (40 tests, including the real host Rust boundary).
- [x] `tool/test_integration.sh` passes.
- [x] `flutter build apk --debug` succeeds; APK metadata and native libraries verify.
- [x] `flutter build apk --release` succeeds locally with debug signing; signature verifies.
- [ ] Android emulator or physical-device integration passes. The hosted software-emulated run booted but failed at `adb install` with `Broken pipe`; the job is manual and advisory.
- [ ] Signed release with repository secrets (requires the user to configure secrets).
- [x] `PROGRESS.md` and `HANDOFF.md` updated with commands and results.

### Risks
- FRB/NDK/Cargokit integration is the highest-risk part; version drift can break generated bindings or native builds.
- GitHub-hosted Linux runners have no KVM. Software emulation is too slow for a reliable install/test gate, so the emulator job is manual; a physical device is required for runtime acceptance.
- Release signing depends on four repository secrets that the user must configure.
- The debug APK is large (about 162 MB) because it contains four-ABI debug artifacts; release is about 52.5 MB.
- No gameplay exists yet; the foundation must not be mistaken for a playable build.

### Deliverables
- `app/` Flutter application shell.
- `rust/` workspace with `monolith_core` and generated FRB bindings.
- `tool/test_integration.sh`, `tool/verify_apk.sh`.
- Working debug and release APK paths.
- Active CI and release workflows.
- Phase 1A report in `PROGRESS.md` / `HANDOFF.md`.

---

## Phase 1B — Player vertical slice (complete, device runtime pending)

### Scope and objectives
Prove the gameplay architecture end-to-end on Android with the smallest real slice: the real player sprite moving and dashing in a real original room, driven by Rust, rendered by Flutter, built by CI.

This is not a placeholder. It uses the original player art, animation data, room layout and movement tuning. Combat, enemies and progression are intentionally absent.

### Systems being implemented
- Flutter game page and pause overlay.
- Rust player entity: position, velocity, facing, dash state.
- Input application: movement, aim, dash.
- Camera state: follow, zoom and shake offset (no shake source yet).
- Snapshot with player, camera and flow state.
- Asset pipeline: player animations from `main_player.tscn`, one real room into JSON, original tile/player art.
- Custom Canvas renderer: isometric transform, Y-sort, sprite animation, pixel filtering.
- Touch joystick + dash button; keyboard/mouse for development.
- Android smoke test on a physical device and an emulator.

### Dependencies
- Phase 1A complete.
- User decisions on application identity and touch controls if they differ from the working defaults.
- Asset extraction must preserve original frame order and must not modify source assets.

### Required tests
- Rust: movement acceleration/friction, halved vertical input, dash speed/decay and charge, fixed-step determinism, snapshot invariants.
- Dart: input mapping to `InputFrame`, camera screen↔world transform, snapshot interpolation, animation frame selection.
- Flutter widget: title → game → pause → resume; touch controls inside safe areas.
- Boundary: 600 scripted ticks assert the player moved and dashed.
- Android: debug APK installs; launch, move, dash, pause and resume work.
- Performance: 60 fps in profile mode on a mid-range device for this slice.

### Acceptance criteria
- [x] `flutter analyze`, `dart format`, `cargo fmt`, `cargo clippy` and all tests pass.
- [x] Boundary integration passes (8 tests, including movement/pickup/dash/pause).
- [x] Debug APK builds locally and `tool/verify_apk.sh debug` passes.
- [x] The player moves and dashes with the original tuning in the extracted intro room.
- [x] No gameplay rules are implemented in Dart.
- [x] `PROGRESS.md` and `HANDOFF.md` updated with commands and results.
- [ ] Android integration test observed on a physical device or KVM runner.
- [ ] Profile-mode frame time and memory measured on a mid-range device.
- [ ] Phase 1B reviewed and accepted.

### Risks
- Flutter Canvas performance on low-end devices.
- Isometric camera/coordinate mistakes.
- Touch layout feel.
- Asset extraction errors that change animation order or collision geometry.

### Deliverables
- [x] Game page, renderer, input layer and player simulation.
- [x] Asset manifest and room JSON.
- [x] Updated boundary and Android integration tests.
- [x] Phase 1B report in `PROGRESS.md` / `HANDOFF.md`.
- [ ] Physical-device or KVM runtime evidence.
- [ ] Profile-mode performance measurement.

---

## Phase 2 — Sword, cleansing and core HUD (complete, device runtime pending)

### Scope and objectives
Implement the complete combat loop without enemies first: pick up the sword, perform the three-hit combo, damage a stationary test target (using the real Mumford hurtbox), cleanse shrines, collect coins, and display health/dash/currency HUD.

### Systems being implemented
- Ground sword pickup and sheath sound.
- Sword idle follow, bob, lean, and cleanse state.
- Three-hit combo: timings, lunge, slash spawn, collision, damage, camera shake, hit flash.
- Enemy hurtbox target (real Mumford scene data; AI can remain static in this phase).
- Cleansing: shrine prompt, sword flight/plunge, progress, completion, coin spawn.
- Currency pickup and attraction.
- HUD: health hearts, dash charges, currency counter, cleanse prompt.
- Player damage from a scripted test source, invulnerability, hit-stop, game-over overlay (no enemies yet).
- Sword pickup and attack SFX.

### Dependencies
- Phase 1B renderer, input, FRB gameplay API and asset pipeline.
- Decision on coin leak fix (recommended: free the coin after the fade without waiting for a missing sound).
- Decision on cleanse frame-rate normalization (recommended: 90 units/s base, 180 upgraded).

### Required tests
- Rust:
  - Combo iteration/order and queue behavior.
  - Damage multipliers and `damage_power` interaction.
  - Attack blocked while dashing/falling/shop.
  - Cleansing progress and completion at 60 Hz.
  - Coin spawn, attraction, pickup, and cleanup.
  - Health/invulnerability/hit-stop timing.
  - Game-over state.
- Dart:
  - Slash animation frame selection.
  - HUD values match snapshot.
  - Cleanse prompt visibility.
- Widget:
  - Health/dash/currency HUD.
  - Game-over overlay.
- Boundary:
  - Scripted attack → enemy health decreases → death.
  - Scripted cleanse → coin → currency increases.
- Manual:
  - Combo feel and camera shake match the original.

### Acceptance criteria
- [x] Sword pickup and all three combo hits work with original timings and damage.
- [x] Slash collision and hit flash work.
- [x] Cleansing completes in the normalized time and spawns one coin.
- [x] Coins are collected and freed (no leak).
- [x] HUD reflects health, dashes and currency.
- [x] Player invulnerability and hit-stop work.
- [x] No placeholder target remains; the test target is the real Mumford hurtbox.
- [ ] Android integration test observed on a physical device or KVM runner.
- [ ] Profile-mode performance measured on a mid-range device.
- [ ] Enemy hit SFX and music stems implemented (deferred to Phase 5 with the audio service).

### Risks
- Recreating Godot's Area2D overlap semantics with Rapier sensors.
- Slash polygon shapes and facing.
- Camera shake feel.
- Cleanse timing deviation from the frame-rate-dependent original.

### Deliverables
- Combat/cleansing systems in Rust.
- HUD widgets.
- Rust/Dart/boundary tests.
- Updated audit deviation notes.

---

## Phase 3 — Enemies and hazards (complete, device runtime pending)

### Scope and objectives
Implement Mumford's full state machine, attack telegraph, vertical spears, player damage, invulnerability, fall/respawn, and enemy death. Preserve the one-enemy design. Two Mumford instances are placed on original intro-room floor tiles as a test-slice extension so multiple enemies and overlapping spear attacks can be exercised; this is not a new enemy type.

### Systems being implemented
- Mumford spawn effect.
- Idle/walk-to-player/wander/attack states.
- Attack area trigger.
- Beam-start telegraphs.
- Three vertical spears with travel, shadow, landing effect, variants, damage window and fade.
- Enemy hurt/death and white hit flash.
- Player damage from spears, invulnerability, hit-stop, camera shake, haptics.
- Fall detection/respawn with damage and `awaken` animation.
- Enemy hit SFX (deferred to Phase 5 with the audio service).

### Dependencies
- Phase 2 combat and HUD.
- Rapier sensors/collision groups.
- Stun state omitted because it is unreachable; documented in ADR-023.
- Unused horizontal spear omitted; documented in ADR-023.

### Required tests
- Rust:
  - State transitions and timers (idle 1 s, walk 3 s, attack 1.5 s).
  - Wander bounce behavior.
  - Three spears at offsets within ±45/±40.
  - Spear travel/damage window/landing variants.
  - Enemy health/death.
  - Player damage, 2 s invulnerability, 0.2 s hit-stop.
  - Fall respawn and damage.
  - No damage during dash/invulnerability.
- Boundary:
  - Scripted enemy attack → player health decreases once per invulnerability window.
  - Scripted player attack → Mumford dies.
- Manual:
  - Telegraph readability, spear hit feel, fall respawn.

### Acceptance criteria
- [x] Mumford behaves like the original within tolerance.
- [x] Spears damage the player exactly once per landing window.
- [x] Player invulnerability and hit-stop match the original.
- [x] Fall/respawn works at open tile edges and applies 1 damage plus `awaken`.
- [x] Enemy death works with no drops (matching the original).
- [x] No boss or extra enemy type was added.
- [x] Rust, Dart, widget, asset and real boundary tests pass.
- [x] Debug APK builds and verifies with the Phase 3 assets.
- [ ] Android integration test observed on a physical device or KVM runner.
- [ ] Profile-mode performance measured on a mid-range device.
- [ ] Enemy hit SFX implemented (deferred to Phase 5).

### Risks
- Reproducing the large attack-area trigger and AI timing.
- Spear sensor timing.
- Isometric fall detection.
- Frame-rate independence.

### Deliverables
- Enemy and hazard systems in Rust (`sim/enemy.rs`, `sim/hazard.rs`, `sim/rng.rs`).
- Damage/invulnerability/fall systems and `awaken` animation.
- Beam/spear rendering, HUD warning and asset extraction.
- Tests and tuning notes.

---

## Phase 4 — Sections, waves, shops and progression (complete, CI and release verified; device runtime pending)

### Scope and objectives
Rebuild the section flow, wave spawner, shops, upgrades and next-level gates from the original scene data. Implemented without adding new mechanics.

### Systems implemented
- `tools/extract_game_assets.py` now emits `app/assets/game/sections.json` and extracts gate/shop art.
- Section chain: `intro_section -> intro_game_loop -> hall_section -> combat_section_1 -> hall_section_2 -> combat_section_2 -> hall_section`.
- Section data: tiles, spawn, gate, exit radius, next index, wave positions, shops, shrines, sword, dash pickups, camera zoom, canvas/background colors and seven audio mutes.
- Rust section loading, transition state, gate cost, full heal, forced dash and invalid-next-section protection.
- Rust wave spawner: immediate first wave, 16 s interval, 2 + iterations, 6-iteration growth cap, hall cap 16, intro cap 2, shuffled spawn positions and seeded determinism.
- Rust shops: four upgrades, price 1, +1 escalation, atomic purchase, persistent effects and attack/cleanse lock while open.
- Original upgrade effects: damage +0.2, cleanse +1.5, max health +1 (cap only), max dash +1 and refill.
- Flutter section tiles, gate button/cost frames, shop floor, section tint, gate/wave HUD and shop overlay.

### Dependencies
- Phase 3 enemies and combat.
- Section extractor.
- Original scene data.

### Required tests and results
- Rust: **83 passed**, including section load/mood, transition, gate payment/refusal, missing next section, shop purchase, wave cap and disabled spawner.
- Dart/Flutter: **54 passed, 2 skipped**, including the six-section asset chain and the shop/gate widget.
- Real boundary: **15 passed**, including a section transition and a shop purchase that raises max health.
- Android debug APK: built and verified.
- Original project and asset drift checks: pass.

### Acceptance criteria
- [x] Section chain matches the original.
- [x] Waves spawn at the correct counts and caps.
- [x] Shops sell all four upgrades at escalating prices.
- [x] Currency and upgrades persist across sections.
- [x] Gate costs currency, heals and advances.
- [x] No duplicate or lingering level geometry after transitions.
- [x] No new progression system was added.
- [ ] Android runtime acceptance on a physical device or KVM runner.
- [x] CI and release verification for the Phase 4 commit (`v0.3.0`).

### Risks and deviations
- Parsing `.tscn` tile/section data correctly.
- Isometric tile collision and edge walls.
- Hall spawn moved to the first floor tile because the original entrance origin is off the floor; off-floor gates moved to the nearest reachable tile, with paid hall gates on the adjacent tile.
- Shops and shrines are retained after gate payment; the original frees them, which would erase the hall shop.
- Gate trigger is 8 px; prompt uses the original 39 px player area.
- Section mood changes are immediate; the original tween is deferred to Phase 5.
- Wave shuffle clones positions; exact Godot shuffle order may differ.
- Health upgrade raises the cap only, matching `GlobalStats._increase_max_health`.

### Deliverables
- Section extractor and `sections.json`.
- Rust sections/waves/shops/gates and tests.
- Flutter section/shop/gate presentation and tests.
- Updated documentation.

---

## Phase 5 — Presentation and audio (implemented and CI-verified; device acceptance pending)

### Scope and objectives
Match the original look and sound: lighting, particles, VFX, camera shake, layered music, SFX, fonts, HUD polish.

### Systems implemented
- CanvasModulate section tint and additive Light2D-equivalent lighting.
- Screen-space background gradient at its original position and scale.
- Sky light, per-section lights and slash light.
- Section particles from the original emission boxes, direction, speed, lifetime and gradient.
- Existing white hit flash retained.
- Seven-stem music with per-section mutes and default mute states.
- Four original SFX with pitch variation on the sword swing.
- Music and effects volume sliders plus a mute switch.
- Bebas Neue typography with its OFL licence.
- Reduced-motion setting applied to camera shake.
- Section transition fade from the Rust transition timer.

### Deferred to a later phase
- Dash trail, dust, breath and cleanse particle effects without an original emitter to copy.
- Golden HUD snapshots at 640 × 360 and phone sizes.
- Explicit 10–20 ms stem volume ramp.
- Haptics (Phase 6).

### Dependencies
- Phase 4 complete.
- SoLoud decision and integration.
- Asset atlas pipeline.
- Decision on coin SFX: keep silent because the original has no coin sound.
- Decision on stem mute ramp: deferred; SoLoud volume changes are applied directly.

### Required tests
- Dart:
  - Animation manifest matches original frame counts/order.
  - Audio manifest stems/cues/files.
  - Audio event mapping and decibel conversion.
  - Stem mute state per section and pause/resume.
  - Presentation lights/particles/slash and background data.
  - Particle budget.
- Widget/golden:
  - Settings audio controls.
  - HUD at 640 × 360 and phone sizes (golden snapshots still deferred).
- Manual:
  - Side-by-side visual/audio comparison with the original Godot build.
  - 10-minute music loop sync check.
  - Performance in profile mode.

### Acceptance criteria
- Visual identity matches the original within reasonable tolerance.
- Seven stems stay synchronized and follow section mutes.
- All used SFX play at the right events.
- Particles and lighting do not break the frame budget.
- Fonts are correct and licensed.
- No unused fonts/audio are bundled.
- Android runtime acceptance observed on a device or KVM runner.

### Risks
- Flutter blend modes vs Godot lighting.
- Large sky-light texture memory.
- Stem drift.
- Visual over/under-saturation.
- Music/SFX licensing for public distribution.

### Deliverables
- Presentation layer.
- Audio service.
- Audio/presentation tests and a visual comparison note.

---

## Phase 6 — Android UX and platform (implemented and CI-verified; device acceptance pending)

### Scope and objectives
Make the game feel native and playable on Android: touch controls, gamepad, lifecycle, haptics, safe areas, performance and memory.

### Systems implemented
- Floating left joystick and right action buttons.
- Movement-direction aim; the original mouse aim has no touch equivalent.
- Contextual cleanse/return buttons that exist only when Rust reports them available.
- Pause via back gesture; a second back asks before exiting.
- App lifecycle pause; resume shows pause and never auto-resumes.
- Native Android audio focus with pause on loss; focus gain does not auto-resume.
- Immersive-sticky fullscreen, landscape lock and keep-awake.
- Haptics on dash, sword hit and player hurt, behind a persisted setting.
- Safe-area handling around controls and HUD.
- Existing keyboard controls retained for desktop/dev builds.

### Deferred
- Controller support; no gamepad package was added.
- A right-stick aim control; movement-direction aim is the current policy.
- Device performance/memory profiling and the device matrix.
- Golden HUD snapshots and control scaling.

### Dependencies
- Phase 5 presentation.
- User decisions on touch scheme and controller support.
- Physical test devices/emulator.

### Required tests
- Widget:
  - Touch controls produce correct `InputFrame`.
  - Buttons disabled when unavailable.
  - Safe-area layout.
- Integration:
  - Android lifecycle pause/resume.
  - Back gesture opens pause.
  - Audio-focus loss pauses the simulation.
- Manual:
  - Device matrix: low-end, mid-range, high-end; different aspect ratios/notches.
  - 30-minute session memory/frame stability.

### Acceptance criteria
- The game is fully playable with touch only.
- Controls are reachable and readable on common phones.
- Pause/resume does not lose or duplicate state.
- Audio focus behaves correctly.
- 60 fps target met on the chosen reference device.
- No unnecessary permissions.

### Risks
- Touch control feel and aim policy.
- Gamepad package maturity.
- Device fragmentation.
- Thermal throttling.

### Current verification
- Dart tests: haptics mapping/persistence, silent platform safety, audio-focus pause, back-gesture pause/confirmation.
- Android debug build: Kotlin platform channel compiles and the APK verifies as version `0.5.0`.
- CI run `50624372003` is green on commit `5da134a`.
- Not verified: physical-device audio focus, haptics, immersive behavior, touch-only play, frame time, memory and 30-minute stability.

### Deliverables
- Touch input layer and platform integration.
- Performance report and device matrix (pending).

---

## Phase 7 — Settings, accessibility and persistence

**Status: Complete and release-verified; signed `v0.6.0` published. Device acceptance remains separately tracked.**

### Scope and objectives
Add settings persistence and accessibility without adding gameplay progression.

### Systems implemented
- Settings: master/music/SFX volume, mute, theme, text scale, high contrast, reduced motion, haptics and touch-control opacity.
- Schema-versioned JSON persistence, legacy per-key migration, corrupt-data recovery and serialised writes.
- Accessibility: system/app text scaling, reduce motion, high-contrast theme, semantic slider labels and live-region HUD warnings.
- No run save, no meta-progression.

### Dependencies
- Phase 6.
- User decisions on settings scope.

### Required tests
- Dart unit: settings serialization/migration/defaults.
- Widget: settings changes apply immediately and persist across restart.
- Manual: corrupt settings file falls back to defaults.

### Acceptance criteria
- Settings persist across app restarts.
- Defaults match the original experience.
- No gameplay save or meta-progression exists.

### Current verification
- Rust: 85 tests pass; fmt and Clippy with warnings denied pass.
- Flutter: 92 tests pass with the host boundary; 77 pass with 2 skipped without it; analysis clean.
- Boundary: 15 tests pass; asset validation and drift check pass.
- Android debug and release APKs build and verify locally at `0.6.0` / `6000`.
- CI run `50635721664` and release run `50637540717` passed; `v0.6.0` signature and checksum verified. Device acceptance remains pending.
- Accessibility options do not alter gameplay rules.

### Risks
- Scope creep into a full save system.
- Platform storage quirks.

### Deliverables
- Settings service and UI.
- Tests and documentation.

---

## Phase 8 — Release engineering

**Status: Complete and release-verified; signed `v0.7.0` published. Clean-device acceptance remains separately tracked.** Signed release `v0.1.0` was published from commit `12b5cb3` with an APK and SHA-256 checksum; `v0.6.0` was the latest published release at Phase 8 close and `v0.3.0` is the latest gameplay-slice release. Clean-device install/update smoke tests, an AAB/Play path and release QA remain.

### Scope and objectives
Produce a signed, verified release APK through GitHub Actions and publish it as a GitHub Release.

### Systems being implemented
- Release signing configuration in Gradle, reading `key.properties` from CI only.
- GitHub Actions secrets for keystore, passwords and alias.
- Release workflow: tests, build, `apksigner verify`, SHA-256, GitHub Release.
- Versioning from git tags, with the version name checked against `pubspec.yaml` and a deterministic `versionCode` derived from the semantic tag.
- Release checklist and rollback procedure.

### Dependencies
- Phase 7.
- User-provided keystore and secrets (never committed).
- Decision on application ID and distribution channel.

### Required tests
- CI: release APK builds; signature verifies; version matches tag.
- Manual: install release APK on a clean device; smoke test; verify update over previous version.
- Security: no secrets in logs/artifacts; keystore cleaned up.

### Acceptance criteria
- Release APK is signed with the expected certificate.
- `apksigner verify` passes in CI.
- GitHub Release contains the APK and SHA-256.
- No signing material is committed or printed.
- Release notes describe the changes.

### Risks
- Lost keystore (irrecoverable for Play Store updates).
- Secret misconfiguration.
- Version/tag mismatch.
- Play Store policy requirements (target SDK, data safety).

### Current verification
- Release workflow now revalidates documentation, original-project integrity, extracted assets, signing-material absence, FRB binding drift, Rust checks, the real boundary and Flutter checks before building.
- Monotonic versionCode, `main` ancestry, duplicate tag/release, post-staging checksum and per-ABI `libapp.so` gates are implemented.
- Workflow YAML and shell syntax parse; existing-APK and monotonic-arithmetic checks pass locally.
- CI run `50640359798` and release run `50641943949` passed; `v0.7.0` signature, checksum and ABIs verified. Clean-device install/update and 30-minute stability remain pending.

### Deliverables
- Release workflow.
- Signing documentation.
- First GitHub Release.

---

## Phase 9 — QA and gameplay regression

**Status: Automated acceptance complete. Signed `v0.8.3` QA release is pending release CI; `v0.8.2` is the previous QA release. `v0.8.1` and `v0.8.0` remain earlier QA releases. Not fully accepted: clean-device, profile-mode performance and device side-by-side checks need a physical device or KVM runner; art/music/SFX licensing needs an owner decision. Phase 9 is the final phase.**

### Scope and objectives
Validate the complete port against the original and against the acceptance criteria. Fix defects without adding features.

### Current progress
- Added five real-core scripted replays in `app/test/qa_replay_test.dart`: intro, combat, two-section loop, six-section chain twice and death.
- Added `rust/monolith_core/src/qa_soak.rs`: 108,000 ticks, bounded entities, finite state, resident-memory measurement and a six-section two-loop case.
- Added `tool/qa_regression.sh` and included the replay suite in `tool/test_integration.sh`.
- Automated results: **88 Rust tests**, **103 Flutter tests with the host library**, **20 boundary/replay tests**, clean format/analyze, `VALIDATION OK`, no asset drift.
- 30-minute soak, release profile: **108,000 ticks in 0.462 s, 4.279 µs average, +20,480 bytes RSS**.
- Measured `0.8.3` release artifacts: universal **68,740,254 bytes**; `arm64-v8a` **26,055,660**; `armeabi-v7a` **22,770,252**; `x86_64` **27,860,344**; AAB **65,118,140** upload. The AAB per-device download remains **13,385,336–13,406,597** for a Pixel-class `arm64-v8a` device.
- Extended the release workflow to build, verify and publish per-ABI APKs and combined checksums; extended `tool/verify_apk.sh` with `release-split`.
- Recorded findings in `docs/QA_REPORT.md`: the three-hit combo deals 4.5 damage and needs a fourth hit against 5 HP; the health-upgrade cap-only behavior is preserved; the coin leak is fixed by an explicit lifetime; the old 60 MB universal target is replaced by per-device budgets.
- Fixed four presentation regressions found by a Linux Flutter render harness and a limited Godot 3.5.3 side-by-side: background shader suppression of the section colour filter, top-left background anchoring, y-sorted/reversed tile draw order, and missing global `CanvasModulate` background tint. Added `app/test/game_view_test.dart`.
- Open blockers: clean-device install/update, device audio focus/haptics/safe area, profile-mode performance and memory, device visual/audio side-by-side comparison and licensing.

### Systems being implemented
- No new systems. Stabilization only.

### Dependencies
- Phase 8.
- Original Godot build available for side-by-side comparison.
- Test devices.

### Required tests
- Full scripted regression suite (Rust + Dart + boundary).
- Manual playthrough of the full section loop, including shops, shrines, deaths and falls.
- Performance: 30-minute session, memory, thermal, frame pacing.
- Device matrix.
- Asset validation.
- Release APK verification.

### Acceptance criteria
- All automated tests pass. **Met locally and in release CI (88 Rust, 103 Flutter, 20 boundary/replay).**
- No P0/P1 defects. **No P0/P1 found in automated coverage; device triage not performed.**
- 60 fps target met on the reference device. **Not measured.**
- Memory stable over 30 minutes. **Host simulation met (+20 KB); device process memory not measured.**
- Gameplay matches the original within documented tolerances. **Automated rules met; a limited Godot visual side-by-side under Xvfb was performed; device side-by-side not performed.**
- Release APK installs and runs on a clean device. **Not run.**
- Documentation reflects the final state. **Met.**
- Visual fidelity regressions fixed and covered. **Met for canvas background modulation, background anchor and tile order; limited Godot side-by-side under Xvfb performed; device comparison not performed.**
- Signed release published and verified. **Met: `v0.8.2`, run `50691173751`, signature and checksums verified. `v0.8.3` is the pending background-modulation QA release; `v0.8.2` remains the previous verified release.**
- Art/music/SFX licensing resolved. **Blocked: owner decision required.**

### Risks
- Late discovery of fidelity issues.
- Device-specific bugs.
- Performance regressions.

### Deliverables
- QA report.
- Final release candidate.
- Updated documentation and known-issues list.

---

## Cross-phase gates

A phase may not start until:
1. The previous phase's acceptance criteria are met.
2. Automated tests pass in CI.
3. `PROGRESS.md` records the completed work and validation results.
4. `HANDOFF.md` describes the current state and next steps.
5. Any architecture deviations are recorded in `ARCHITECTURE.md`.

A phase may not be marked complete while:
- Tests fail.
- Placeholders or fake UI remain.
- A required asset is unlicensed.
- Gameplay rules are duplicated in Dart.
- CI is red.
