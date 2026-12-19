# Monolith — Migration Roadmap

Status: Phase 0 complete. Phase 1 has not started. Do not begin Phase 1 until Phase 0 is reviewed and accepted.

Guiding rule: preserve working gameplay before adding polish. A phase is complete only when its acceptance criteria are met, its tests pass, and `PROGRESS.md` and `HANDOFF.md` are updated.

## Phase overview

| Phase | Name | Goal | Status |
|---|---|---|---|
| 0 | Audit and foundation | Understand the original; define architecture; document; CI plan | Complete |
| 1 | Foundation and player vertical slice | Flutter + Rust + FRB + Android build; real player movement in a real room | Not started |
| 2 | Sword, cleansing and core HUD | Three-hit combo, damage, shrines, currency, health/dash/currency HUD | Not started |
| 3 | Enemies and hazards | Mumford AI, telegraphs, spears, player damage/invuln/fall | Not started |
| 4 | Sections, waves, shops and progression | Section loading, transitions, wave spawner, shops, upgrades | Not started |
| 5 | Presentation and audio | Lighting, particles, VFX, camera shake, layered music, SFX | Not started |
| 6 | Android UX and platform | Touch controls, gamepad, lifecycle, haptics, performance | Not started |
| 7 | Settings, accessibility and persistence | Settings only; no run save; accessibility options | Not started |
| 8 | Release engineering | Signed release APK, verification, GitHub Release | Not started |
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

## Phase 1 — Foundation and player vertical slice

### Scope and objectives
Prove the architecture end-to-end on Android with the smallest real slice: the real player sprite moving and dashing in a real original room, driven by Rust, rendered by Flutter, built by CI.

This is not a placeholder. It uses the original player art, animation data, room layout and movement tuning. Combat, enemies and progression are intentionally absent.

### Systems being implemented
- Flutter app shell:
  - App entry point, landscape orientation, immersive mode.
  - Title screen with real Play and Settings entry points (Settings can be minimal but must work and persist).
  - Game page hosting the game surface.
  - Pause overlay and resume/exit.
- Rust core:
  - `GameHandle`, fixed 60 Hz accumulator, seeded RNG.
  - Player entity: position, velocity, facing, dash state, health placeholder? No — health is Phase 2; keep only movement/dash state.
  - Input application: movement, aim, dash.
  - Camera state: follow, zoom, shake offset (no shake source yet).
  - Snapshot with player, camera and flow state.
- FRB v2 integration and generated bindings.
- Asset pipeline:
  - Extract player animations from `main_player.tscn` preserving frame order.
  - Extract one real room (intro area or a small section) into JSON.
  - Load original tile and player art.
- Renderer:
  - Custom Canvas renderer with isometric camera transform.
  - Y-sorted draw order.
  - Sprite animation driven by `AnimId` + `anim_time`.
  - Pixel-art filtering.
- Input:
  - Touch joystick + dash button.
  - Keyboard/mouse for desktop/dev.
- Android:
  - Flutter Android host, NDK, Rust targets, Cargokit.
  - Debug APK build in CI and uploaded as an artifact.
- CI:
  - Activate Rust, Flutter, integration and Android debug jobs.
  - Foundation job remains green.

### Dependencies
- Phase 0 accepted.
- Flutter stable pinned (record the exact version in `.flutter-version`).
- Rust stable pinned (`rust-toolchain.toml`).
- Android SDK/NDK versions pinned.
- FRB version pinned.
- User decision on application ID/display name/icon (can use a working title for debug, but record it).

### Required tests
- Rust:
  - Movement acceleration/friction.
  - Halved vertical input.
  - Dash speed/decay, dash requires input and a charge.
  - Fixed-step accumulator determinism.
  - Snapshot invariants (finite floats, stable IDs, version).
- Dart:
  - Input mapping (touch/keyboard) to `InputFrame`.
  - Camera screen↔world transform.
  - Snapshot interpolation.
  - Animation frame selection for player idle/walk/dash.
- Flutter widget:
  - Title → game → pause → resume.
  - Settings persistence round-trip.
  - Touch controls present and inside safe area.
- Boundary:
  - `tool/test_integration.sh` loads the host Rust library, runs 600 ticks with scripted input, asserts player moved and dashed.
  - FRB generated code is current.
- Android:
  - Debug APK builds in CI.
  - Manual smoke test on at least one physical device and one emulator: launch, move, dash, pause, resume.

### Acceptance criteria
- `flutter analyze` and `dart format --set-exit-if-changed` pass.
- `cargo fmt --check`, `cargo clippy -D warnings`, `cargo test` pass.
- Boundary integration test passes.
- Debug APK artifact exists in CI and installs.
- The player moves and dashes with the original feel in a real original room.
- No gameplay rules are implemented in Dart.
- 60 fps in profile mode on a mid-range device for this slice.
- `PROGRESS.md` and `HANDOFF.md` updated with commands and measurements.

### Risks
- FRB/NDK/Cargokit integration is the highest-risk part; time-box it and document blockers.
- Flutter Canvas performance on low-end devices.
- Isometric camera/coordinate mistakes.
- Toolchain version drift.
- Touch layout feel.

### Deliverables
- `app/` Flutter application.
- `rust/` workspace with `monolith_core`.
- Generated FRB bindings.
- `tool/` asset extraction, atlas packing and integration test script.
- Working debug APK artifact.
- Phase 1 report in `PROGRESS.md` / `HANDOFF.md`.

---

## Phase 2 — Sword, cleansing and core HUD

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
- Phase 1 renderer, input, FRB, asset pipeline.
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
- Sword pickup and all three combo hits work with original timings and damage.
- Slash collision and hit flash work.
- Cleansing completes in the normalized time and spawns one coin.
- Coins are collected and freed (no leak).
- HUD reflects health, dashes and currency.
- Player invulnerability and hit-stop work.
- No placeholder target remains; the test target is the real Mumford hurtbox.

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

## Phase 3 — Enemies and hazards

### Scope and objectives
Implement Mumford's full state machine, attack telegraph, vertical spears, player damage, invulnerability, fall/respawn, and enemy death. Preserve the one-enemy design.

### Systems being implemented
- Mumford spawn effect.
- Idle/walk-to-player/wander/attack states.
- Attack area trigger.
- Beam-start telegraphs.
- Three vertical spears with travel, shadow, landing effect, variants, damage window and fade.
- Enemy hurt/death and white hit flash.
- Player damage from spears, invulnerability, hit-stop, camera shake, haptics.
- Fall detection/respawn with damage and `awaken` animation.
- Enemy hit SFX.

### Dependencies
- Phase 2 combat and HUD.
- Rapier sensors/collision groups.
- Decision on stun state (recommended: omit it because it is unreachable; document).
- Decision on unused horizontal spear (recommended: omit; document).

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
- Mumford behaves like the original within tolerance.
- Spears damage the player exactly once per landing window.
- Player invulnerability and hit-stop match the original.
- Fall/respawn works at open tile edges.
- Enemy death works with no drops (matching the original).
- No boss or extra enemy was added.

### Risks
- Reproducing the large attack-area trigger and AI timing.
- Spear sensor timing.
- Isometric fall detection.
- Frame-rate independence.

### Deliverables
- Enemy and hazard systems in Rust.
- Damage/invulnerability/fall systems.
- Tests and tuning notes.

---

## Phase 4 — Sections, waves, shops and progression

### Scope and objectives
Rebuild the section flow, wave spawner, shops, upgrades and next-level gates from the original scene data.

### Systems being implemented
- Section JSON converter and generated section data.
- Additive section loading and fading.
- `next_level_button` gate: cost, prompt, forced dash, full heal, `show_level`.
- `enter_level_area` transitions: mood colors, camera zoom, audio mutes, level effect, sibling fade.
- Wave spawner: 16 s timer, 2 + iterations, caps, spawn positions, local difficulty.
- Shops: four upgrades, prices, affordability, show/hide, attack lock.
- Currency persistence across sections.
- Section loop and `thanks for playing!` label (as original; no forced ending).
- Checkpoint decision: omit dead checkpoint content or implement only if the user asks.

### Dependencies
- Phase 3 enemies.
- Section converter tool.
- Decision on old-block fade bug (recommended: fade the triggering block too, or free it after the new section is active).
- Decision on health upgrade mismatch (recommended: keep `GlobalStats.health` consistent and heal the new heart).
- Decision on intro area off-map gate (recommended: omit the unreachable gate; keep the effective intro_combat gate).
- Decision on `intro_combat` transparent mood (recommended: set sensible colors or skip the tween).

### Required tests
- Rust:
  - Section chain matches the audit.
  - Costs and full heal.
  - Wave counts/caps/timing.
  - Shop prices and upgrade effects.
  - Health upgrade consistency.
  - Section transition cleanup (no duplicate actors, no lingering old block).
  - Currency carries across sections.
- Dart:
  - Shop UI values and affordability.
  - Transition prompts.
  - Mood/audio transitions.
- Boundary:
  - Scripted full loop through at least two sections.
- Manual:
  - Section pacing and transition feel.

### Acceptance criteria
- The section chain matches the original (with documented deviations).
- Waves spawn at the correct counts and caps.
- Shops sell all four upgrades at escalating prices.
- Currency and upgrades persist across sections.
- No duplicate or lingering level geometry after transitions.
- No new progression system was added.

### Risks
- Parsing .tscn tile/section data correctly.
- Isometric tile collision and edge walls.
- Transition cleanup order.
- Shop UI input on touch.

### Deliverables
- Section converter and generated JSON.
- Section/wave/shop systems.
- Tests and a section-flow diagram.

---

## Phase 5 — Presentation and audio

### Scope and objectives
Match the original look and sound: lighting, particles, VFX, camera shake, layered music, SFX, fonts, HUD polish.

### Systems being implemented
- CanvasModulate tint and Light2D-equivalent lighting.
- Background gradient and sky light.
- Level particles.
- Dash trail, dust, breath, cleanse effect, slash light.
- White hit flash.
- Seven-stem music with per-section mutes and bus volumes.
- SFX mapping and pitch variation.
- Bebas Neue typography.
- HUD final layout at 640 × 360.
- Reduced-motion option for shake (accessibility).

### Dependencies
- Phase 4 complete.
- SoLoud decision and integration.
- Asset atlas pipeline.
- Decision on coin SFX (recommended: keep silent).
- Decision on stem mute ramp (recommended: 10–20 ms to avoid clicks).

### Required tests
- Dart:
  - Animation manifest matches original frame counts/order.
  - Audio event mapping.
  - Stem mute state per section.
  - Particle budget.
- Widget/golden:
  - HUD at 640 × 360 and phone sizes.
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

### Risks
- Flutter blend modes vs Godot lighting.
- Large sky-light texture memory.
- Stem drift.
- Visual over/under-saturation.

### Deliverables
- Final presentation layer.
- Audio service.
- Golden tests and visual comparison notes.

---

## Phase 6 — Android UX and platform

### Scope and objectives
Make the game feel native and playable on Android: touch controls, gamepad, lifecycle, haptics, safe areas, performance and memory.

### Systems being implemented
- Floating left joystick and right action buttons.
- Aim policy (right stick or movement/auto-aim).
- Contextual cleanse/return buttons (disabled when not applicable).
- Controller support (if approved).
- Pause via back gesture.
- App lifecycle pause/resume and audio focus.
- Immersive fullscreen, landscape lock, keep awake.
- Haptics on dash/hit/hurt.
- Safe-area handling and control scaling.
- Device performance/memory profiling.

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

### Deliverables
- Touch/gamepad input layer.
- Platform integration.
- Performance report and device matrix.

---

## Phase 7 — Settings, accessibility and persistence

### Scope and objectives
Add settings persistence and accessibility without adding gameplay progression.

### Systems being implemented
- Settings: master/music/SFX volume, control scale/opacity, reduced motion/shake, input preference.
- Persistence with schema versioning and corrupt-data recovery.
- Accessibility: readable HUD scaling, reduced motion, optional high-contrast prompts.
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
- Accessibility options do not alter gameplay rules.

### Risks
- Scope creep into a full save system.
- Platform storage quirks.

### Deliverables
- Settings service and UI.
- Tests and documentation.

---

## Phase 8 — Release engineering

### Scope and objectives
Produce a signed, verified release APK through GitHub Actions and publish it as a GitHub Release.

### Systems being implemented
- Release signing configuration in Gradle, reading `key.properties` from CI only.
- GitHub Actions secrets for keystore, passwords and alias.
- Release workflow: tests, build, `apksigner verify`, SHA-256, GitHub Release.
- Versioning from `pubspec.yaml` and git tags.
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

### Deliverables
- Release workflow.
- Signing documentation.
- First GitHub Release.

---

## Phase 9 — QA and gameplay regression

### Scope and objectives
Validate the complete port against the original and against the acceptance criteria. Fix defects without adding features.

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
- All automated tests pass.
- No P0/P1 defects.
- 60 fps target met on the reference device.
- Memory stable over 30 minutes.
- Gameplay matches the original within documented tolerances.
- Release APK installs and runs on a clean device.
- Documentation reflects the final state.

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
