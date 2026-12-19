# HANDOFF — Monolith Phase 2

Date: 2026-12-19
Phase: 2 — Sword, combat and cleansing
Status: Implemented and locally validated. Rust, Dart, widget, renderer and real Dart–Rust boundary tests pass. A debug APK builds and verifies with the Phase 2 assets. Android runtime acceptance and profile-mode performance still need a physical device or KVM runner.

The published `v0.1.0` APK predates gameplay. Do not describe it as containing the playable slice.

## 1. What was done in this handoff

- Re-read the project documents and the original Godot sword, slash, Mumford, shrine, HUD and intro-scene data.
- Extended `tools/extract_game_assets.py` to extract, without modifying `original-godot/`:
  - Sword idle and cleanse frames.
  - Three slash variants and the cleanse effect.
  - Mumford idle frames.
  - Shrine and shrine-progress art.
  - Health, dash and currency HUD art.
  - Sword/attack SFX files for Phase 5; they are extracted but not bundled or played yet.
- Extended `app/assets/game/intro_room.json` with the ground sword, three shrines, one stationary Mumford target and the shrine interaction radius. Generated `app/assets/game/combat_manifest.json`.
- Implemented the Rust gameplay systems:
  - `sim/math.rs`: `Vec2`.
  - `sim/collision.rs`: point-in-polygon, circle overlap and the real slash polygon test.
  - `sim/sword.rs`: pickup, idle follow, bob/lean, three-hit combo, queueing, lunge, slash spawn, cleanse flight/plunge and return.
  - `sim/shrine.rs`: interaction area, cleanse progress at 91 units/s, completion and one reward.
  - `sim/enemy.rs`: stationary Mumford with the original 5 health, hurt circle, hit flash, death fade and no drops.
  - `sim/coin.rs`: attraction at 120 px/s, pickup, currency and fade.
  - `sim/player.rs`: health, 2 s invulnerability, death, hit-stop support and swing state.
  - `sim/room.rs`: the original diamond floor test and room data.
- Extended the FRB API:
  - `InputFrame` now carries aim, attack pressed/held, cleanse and return-sword edges.
  - `GameSnapshot` now carries sword, slashes, enemies, shrines, coins and HUD state.
  - `GameCore.damagePlayer(amount)` exists for scripted damage tests and future hazards.
- Implemented the Flutter presentation:
  - Sword, slash, Mumford, shrine, coin and cleanse-effect rendering with the original sprite offsets and rotations.
  - Health, dash and currency HUD from real snapshots.
  - Attack, cleanse and return controls that appear only when they are valid.
  - Keyboard `J` attack, `F` cleanse, `R` return, plus the existing WASD/arrows, Space dash and Esc pause.
  - Game-over overlay with a real restart that resets the Rust run.
- Added tests:
  - Rust: 56 tests, including combo variants, attack blocking, slash collision, cleansing, coin cleanup, health, invulnerability, hit-stop and death.
  - Dart: 63 tests, including input mapping, asset manifests, combat rendering, HUD, game over and controls.
  - Real boundary: 11 tests, including sword pickup → slash damage, cleanse → coin → currency, and damage → invulnerability → death.
- Built and verified a debug APK containing the Phase 2 assets and Rust libraries.

## 2. What exists now

```
app/
  assets/game/                        original player, sword, slash, enemy, shrine, HUD, tile assets
  assets/game/combat_manifest.json    sword/slash/cleanse/Mumford clips
  assets/game/intro_room.json         tiles, spawn, dash pickups, sword, shrines, Mumford, interaction
  lib/src/features/game/game_page.dart game page, HUD, controls, pause, game over, restart
  lib/src/game/game_assets.dart       asset loading and room construction
  lib/src/game/game_view.dart         isometric renderer for all Phase 2 actors
  lib/src/game/game_input.dart        movement, dash, attack, cleanse, return, aim
  lib/src/game/virtual_controls.dart  joystick, dash, attack and action buttons
  lib/src/rust/                       FRB-generated bindings (do not edit)
  test/                               Dart unit, widget, renderer and real boundary tests
  integration_test/                   Android native-core and game integration test
rust/
  monolith_core/src/api/core.rs       API, snapshots and API-level gameplay tests
  monolith_core/src/sim/math.rs       Vec2
  monolith_core/src/sim/collision.rs  polygon/circle collision
  monolith_core/src/sim/sword.rs      sword state machine and slash spawning
  monolith_core/src/sim/shrine.rs     cleansing
  monolith_core/src/sim/enemy.rs      stationary Mumford
  monolith_core/src/sim/coin.rs       coin attraction and pickup
  monolith_core/src/sim/player.rs     movement, dash, health, invulnerability, death
  monolith_core/src/sim/room.rs       floor and room data
  monolith_core/src/sim/camera.rs     follow, zoom, lean and shake
  monolith_core/src/frb_generated.rs  generated bridge (do not edit)
tools/
  extract_game_assets.py              reproducible original-asset extraction
  validate_original_project.py        original ZIP/reference validation
tool/
  test_integration.sh                 host Rust library + real Dart boundary tests
  verify_apk.sh                       APK ABI, package, label and version checks
```

## 3. What does not exist yet

- Mumford AI, wander/walk/attack states, telegraphs and vertical spears.
- Waves, hazards, section transitions, shops, upgrades, prices and progression.
- Audio playback, music stems, sword/attack SFX, haptics and final VFX.
- Run saves or meta-progression. `shared_preferences` stores presentation settings only.
- A title screen beyond the home page.
- Android runtime evidence on a physical device or KVM runner.
- Profile-mode performance and memory measurements.
- A release APK for the Phase 2 commit. The published `v0.1.0` release predates gameplay.

## 4. Validation performed

### Rust

```bash
cd rust
cargo fmt --all -- --check
cargo clippy --workspace --all-targets --all-features -- -D warnings
cargo test --workspace --all-features
```

- `cargo fmt`: pass.
- `cargo clippy`: pass.
- `cargo test`: **56 passed, 0 failed**.

### Dart and Flutter

```bash
cd app
flutter pub get
dart format --output=none --set-exit-if-changed lib test integration_test
flutter analyze
MONOLITH_CORE_LIB=/workspace/project/monolith/rust/target/release/libmonolith_core.so flutter test
```

- `dart format`: pass.
- `flutter analyze`: no issues.
- `flutter test`: **63 passed, 0 failed**, including the real host Rust boundary tests.

### Boundary

```bash
bash tool/test_integration.sh
```

The host library is built, then `test/rust_boundary_test.dart` and `test/gameplay_boundary_test.dart` run against it. Result: **11 passed** (6 core + 5 gameplay). The gameplay tests cover movement, pickup, dash, pause, reset, sword pickup, slash damage, cleansing, coin collection, damage, invulnerability, hit-stop and death.

### Android debug build

```bash
cd app
flutter build apk --debug
cd ..
bash tool/verify_apk.sh debug
```

Result: **pass**.
- APK: `app/build/app/outputs/flutter-apk/app-debug.apk`.
- Package `com.seniortoasty.monolith`, label `Monolith`, version `0.1.0`.
- Size: about 188 MB (debug, four ABIs).
- SHA-256: `fcbb7ef1956b245a880cf37aaaa5c6467520fef7e9bcdf5856061cf8c4c43eeb`.
- Contains `libmonolith_core.so` for `arm64-v8a`, `armeabi-v7a` and `x86_64`.
- Contains the Phase 2 assets under `assets/flutter_assets/assets/game/` (sword, slashes, Mumford, shrine, HUD and combat manifest).

### Android release build

```bash
cd app
flutter build apk --release
cd ..
bash tool/verify_apk.sh release
$ANDROID_HOME/build-tools/36.0.0/apksigner verify --verbose --print-certs app/build/app/outputs/flutter-apk/app-release.apk
```

Result: **pass** for the local Phase 2 build.
- Size: about 53.4 MB.
- SHA-256: `cf5796baed91fd083a8d233f04b5207b0066ed4213cc206e375a32f8b0fc7f23`.
- Certificate SHA-256: `67f87c8f385b3ff2daa3e8854c12162664f7ed48e48a650d131373fa226f695b`.
- This is the local Android debug signing key, not a distributable release signature. CI signing still requires the four repository secrets.

### Original project validation

`python3 tools/validate_original_project.py` passed before extraction. `tools/extract_game_assets.py` only reads `original-godot/` and writes into `app/assets/game/`.

## 5. Open questions / blockers

Blocking a public release:
- Asset/music/SFX licensing. The repository has no license. Confirm rights for the art, music and SFX.
- Whether the original defects in `docs/ORIGINAL_GAME_AUDIT.md` §8 should be preserved or fixed.

Before Phase 2 is accepted:
- Run `integration_test/android_boundary_test.dart` on a physical device or KVM runner.
- Measure profile-mode frame time and memory on a mid-range device.
- Review the sword combo feel, slash hitboxes and cleanse timing against the original.

Before Phase 3:
- Decide whether moving enemies and spears need Rapier2D or the analytic collision layer can be extended. Phase 2 chose analytic collision because the shapes are simple and deterministic.
- Decide how to handle the gaps between floor islands. The original movement can dash across them; do not add invisible bridges.
- Decide whether audio arrives in Phase 3 or waits for Phase 5. The current plan keeps it in Phase 5.

## 6. Exact objectives for Phase 3

Phase 3 is Mumford AI and hazards. Do not add shops, sections, waves or progression yet.

1. Implement Mumford spawn, idle, wander, walk-to-player, attack and death states from `enemy.gd` and `mumford.tscn`.
2. Implement the attack area trigger and the beam-start telegraph.
3. Implement the three vertical spears with the original offsets, travel, shadow, landing variants, damage window and fade.
4. Connect spear damage to the existing player damage, 2 s invulnerability, 0.2 s hit-stop and camera shake.
5. Implement fall damage and the `awaken` presentation hook where the original supports it.
6. Add the real Mumford walk/attack/stun animation clips and the spear art to the asset pipeline.
7. Add Rust tests for every state transition, timer, spear offset and damage window.
8. Add boundary tests for enemy attack → player damage once per invulnerability window, and player attack → enemy death.
9. Keep all Phase 2 tests green. Update `PROGRESS.md`, `HANDOFF.md`, `ROADMAP.md` and `ARCHITECTURE.md`.

## 7. Environment notes

- Flutter 3.50.3 at `/workspace/toolchains/flutter`.
- Rust 1.100.1 at `~/.cargo`.
- FRB codegen at `/workspace/toolchains/frb/flutter_rust_bridge_codegen`.
- Android SDK at `/workspace/toolchains/android-sdk`.
- NDK 28.2.13676358 at `/workspace/toolchains/android-sdk/ndk/28.2.13676358`.
- Java 21 at `/usr/lib/jvm/java-21-openjdk-amd64`.
- Toolchain environment file: `/workspace/toolchains/env.sh`.
- No KVM; the Android emulator was not started locally.

Useful commands:
```bash
source /workspace/toolchains/env.sh
cd /workspace/project/monolith
python3 tools/validate_original_project.py
python3 tools/extract_game_assets.py
bash tool/test_integration.sh
cd app && flutter build apk --debug
```

## 8. Published release

- Release: https://github.com/Senior-Toasty/monolith/releases/tag/v0.1.0
- APK: https://github.com/Senior-Toasty/monolith/releases/download/v0.1.0/Monolith-v0.1.0-release.apk
- Checksum: https://github.com/Senior-Toasty/monolith/releases/download/v0.1.0/Monolith-v0.1.0-release.apk.sha256
- Version: `0.1.0`, versionCode `1000`.
- APK SHA-256: `a60c2b9e3ceffc50369f4880bb81ecab0e0cd1e06b83e69afcc8747fd15b551f`.
- Certificate SHA-256: `66e69358486bfae8a395be864d29b48a5f1081ab8bb0c34f013aeae110ecd109`.

This release predates Phase 1B and Phase 2 gameplay. Do not describe it as a gameplay release.

## 9. Handoff checklist

- [x] Repository docs and original project re-read.
- [x] Phase 2 assets extracted without modifying `original-godot/`.
- [x] Rust sword, cleansing, coin, stationary enemy and health systems implemented and tested.
- [x] FRB gameplay boundary regenerated and committed.
- [x] Flutter combat renderer, HUD, controls, game over and restart implemented.
- [x] Dart unit/widget/renderer/asset tests added.
- [x] Real combat/cleansing boundary tests added and passed.
- [x] Debug APK built and verified with Phase 2 assets.
- [x] Documentation updated.
- [ ] Android runtime test observed on a physical device or KVM runner.
- [ ] Profile-mode performance measured on a mid-range device.
- [ ] Phase 2 reviewed and accepted.
- [ ] Phase 3 started.
