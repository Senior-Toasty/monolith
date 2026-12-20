# HANDOFF — Monolith Phase 3

Date: 2026-12-19
Phase: 3 — Enemies and hazards
Status: Implemented, CI-verified and published as `v0.2.0`. Rust, Dart, widget, renderer and real Dart–Rust boundary tests pass. CI built and verified the debug APK and the signed release APK. Android runtime acceptance and profile-mode performance still need a physical device or KVM runner.

The published `v0.2.0` APK is the Phase 3 gameplay slice. `v0.1.0` remains published but predates gameplay.

## 1. What was done in this handoff

- Re-read the original Mumford, beam-start, spear and player-fall scripts and scenes.
- Extended `tools/extract_game_assets.py` to extract, without modifying `original-godot/`:
  - Mumford idle, walk, attack and stun frames.
  - Beam-start frames.
  - Spear travel, shadow, landing-effect and four landed variants.
  - Player `awaken` and `fallen` frames (already present in the manifest; now wired to the API).
- Extended `app/assets/game/intro_room.json` with two Mumford test targets on original floor tiles and generated the Phase 3 parts of `combat_manifest.json`.
- Implemented the Rust gameplay systems:
  - `sim/rng.rs`: deterministic seeded RNG.
  - `sim/enemy.rs`: Mumford spawn, idle, walk-to-player, wander, attack, damage, death and fade.
  - `sim/hazard.rs`: beam-start telegraph, vertical spear travel, shadow, landing, one-shot damage, variants and fade.
  - `sim/player.rs`: fall damage and the 5-frame `awaken` animation.
  - `api/core.rs`: enemy animation/facing/scale, beam and spear snapshots, hazard ids, fall damage and API tests.
- Extended the FRB API:
  - `PlayerAnimation` now includes `fallen` and `awaken`.
  - `EnemySnapshot` now carries animation, facing and scale.
  - `GameSnapshot` now carries `telegraphs` and `spears`.
  - `GameCore` keeps one hazard id sequence across telegraphs and spears.
- Implemented the Flutter presentation:
  - Mumford animation states, facing flip, spawn scale, hit flash and death fade.
  - Beam-start telegraphs with additive blending.
  - Spear shadows, falling spear, landing effect and four landed variants.
  - `SPEARS INCOMING` HUD warning while a spear is falling.
  - Player `fallen`/`awaken` animation playback.
- Added tests:
  - Rust: 70 tests, including AI state/timers, wander bounce, three-spear offsets, spear damage once, landing variants, death fade, fall damage, ids and API snapshots.
  - Dart: 65 tests, including asset manifests, renderer, HUD and input.
  - Real boundary: 13 tests, including Mumford telegraphs → three spears, fall damage → awaken, sword pickup → slash damage, cleanse → coin → currency, and damage → invulnerability → death.
- Repaired the release workflow:
  - Manual dispatch now requires an existing tag and has a `prerelease` input.
  - The workflow refuses to run when the tag does not exist or a GitHub Release already exists.
  - Prerelease runs are marked on the release and are not marked latest.
- Built and verified a debug APK containing the Phase 3 assets and Rust libraries.

## 2. What exists now

```
app/
  assets/game/                        original player, Mumford, beam, spear, sword, shrine, HUD, tile assets
  assets/game/combat_manifest.json    sword/slash/cleanse/Mumford/beam/spear clips
  assets/game/intro_room.json         tiles, spawn, dash pickups, sword, shrines, two Mumfords, interaction
  lib/src/features/game/game_page.dart game page, HUD, hazard warning, controls, pause, game over, restart
  lib/src/game/game_assets.dart       asset loading and room construction
  lib/src/game/game_view.dart         isometric renderer for all Phase 2/3 actors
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
  monolith_core/src/sim/enemy.rs      Mumford AI and death
  monolith_core/src/sim/hazard.rs     beam telegraph and vertical spear
  monolith_core/src/sim/rng.rs        deterministic seeded RNG
  monolith_core/src/sim/coin.rs       coin attraction and pickup
  monolith_core/src/sim/player.rs     movement, dash, health, invulnerability, death, fall damage, awaken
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

- Waves, sections, section transitions, shops, upgrades, prices and progression.
- Audio playback, music stems, enemy hit SFX, haptics and final VFX.
- Run saves or meta-progression. `shared_preferences` stores presentation settings only.
- A title screen beyond the home page.
- Android runtime evidence on a physical device or KVM runner.
- Profile-mode performance and memory measurements.
- A signed `v0.2.0` release, published through the release workflow (run `50564149439`).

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
- `cargo test`: **70 passed, 0 failed**.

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
- `flutter test`: **65 passed, 0 failed**, including the real host Rust boundary tests.

### Boundary

```bash
bash tool/test_integration.sh
```

The host library is built, then `test/rust_boundary_test.dart` and `test/gameplay_boundary_test.dart` run against it. Result: **13 passed** (6 core + 7 gameplay). The gameplay tests cover movement, pickup, dash, pause, reset, sword pickup, slash damage, Mumford telegraphs and three spears, fall damage and awaken, cleansing, coin collection, damage, invulnerability, hit-stop and death.

### Android debug build

```bash
cd app
flutter build apk --debug
cd ..
bash tool/verify_apk.sh debug
```

Result: **pass**.
- APK: `app/build/app/outputs/flutter-apk/app-debug.apk`.
- Package `com.seniortoasty.monolith`, label `Monolith`, version `0.2.0`.
- Size: about 189 MB (debug, four ABIs).
- SHA-256: `2dbf7c8ad354817e7a2ba40451ab332b123b61d88e90b35ef7795afc51c1db5c`.
- Contains `libmonolith_core.so` for `arm64-v8a`, `armeabi-v7a` and `x86_64`.
- Contains the Phase 3 assets under `assets/flutter_assets/assets/game/` (Mumford walk/attack/stun, beam, spear travel/shadow/landing/landed).

### Android release build

A local release build is recorded in `PROGRESS.md`. It uses the Android debug key because no release keystore is present in this sandbox; it is not distributable. CI signing requires the four repository secrets.

### Original project validation

`python3 tools/validate_original_project.py` passed. `tools/extract_game_assets.py` only reads `original-godot/` and writes into `app/assets/game/`.

## 5. Open questions / blockers

Blocking a public release:
- Asset/music/SFX licensing. The repository has no license. Confirm rights for the art, music and SFX.
- Whether the original defects in `docs/ORIGINAL_GAME_AUDIT.md` §8 should be preserved or fixed.

Before Phase 3 is accepted:
- Run `integration_test/android_boundary_test.dart` on a physical device or KVM runner.
- Measure profile-mode frame time and memory on a mid-range device.
- Review Mumford telegraph readability, spear hit feel and fall respawn against the original.

Before Phase 4:
- Decide how waves reuse the current room/enemy APIs.
- Decide how section data will be converted from the original scenes.
- Decide whether audio arrives with sections in Phase 4 or waits for Phase 5. The current plan keeps audio in Phase 5.

## 6. Exact objectives for Phase 4

Phase 4 is sections, waves, shops and progression. Do not add audio, new enemies or new mechanics.

1. Convert the original section scenes into reproducible JSON data.
2. Implement additive section loading, transitions, camera/mood changes and cleanup.
3. Implement the original wave spawner: timing, counts, cap and shuffled spawn positions.
4. Implement shops with the original four upgrades and escalating prices.
5. Implement the next-level gate and currency cost.
6. Preserve the existing Mumford, spear, sword and shrine behaviour inside sections.
7. Add Rust tests for waves, shops, prices, section transitions and cleanup.
8. Add boundary tests for a full section transition and a shop purchase.
9. Keep all Phase 3 tests green. Update `PROGRESS.md`, `HANDOFF.md`, `ROADMAP.md` and `ARCHITECTURE.md`.

## 7. Environment notes

- Flutter 3.50.3 at `/workspace/toolchains/flutter`.
- Rust 1.100.1 at `~/.cargo`.
- FRB codegen at `/workspace/toolchains/frb/flutter_rust_bridge_codegen`.
- Android SDK at `/workspace/toolchains/android-sdk`.
- NDK 28.2.13676358 at `/workspace/toolchains/android-sdk/ndk/28.2.13676358`.
- Java 21 at `/usr/lib/jvm/java-21-openjdk-amd64` (installed with `openjdk-21-jdk-headless` in this sandbox).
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

`v0.2.0` is the Phase 3 gameplay slice, published from commit `904deb4018c1426ceb153f59160d73bc1426fedf` by release run `50564149439`:

- Release: https://github.com/Senior-Toasty/monolith/releases/tag/v0.2.0
- APK: https://github.com/Senior-Toasty/monolith/releases/download/v0.2.0/Monolith-v0.2.0-release.apk
- Checksum: https://github.com/Senior-Toasty/monolith/releases/download/v0.2.0/Monolith-v0.2.0-release.apk.sha256
- Version: `0.2.0`, versionCode `2000`.
- APK SHA-256: `bd18a5aa4ffc16a956f8da53ca0e7c6c4c43b32ce086173dd068ca2d8507fddb`.
- Certificate SHA-256: `66e69358486bfae8a395be864d29b48a5f1081ab8bb0c34f013aeae110ecd109`.
- Downloaded asset passes checksum and `apksigner` v2 verification.

`v0.1.0` remains published from commit `12b5cb3b4189f7d624f37e244af9796fcdd7ab85` but predates gameplay. Do not describe it as a gameplay release.

## 9. Handoff checklist

- [x] Repository docs and original project re-read.
- [x] Phase 3 assets extracted without modifying `original-godot/`.
- [x] Mumford AI, beam telegraphs, vertical spears and fall damage implemented and tested.
- [x] FRB gameplay boundary regenerated and committed.
- [x] Flutter enemy/hazard renderer and HUD warning implemented.
- [x] Dart unit/widget/renderer/asset tests added.
- [x] Real enemy/hazard/fall boundary tests added and passed.
- [x] Debug APK built and verified with Phase 3 assets.
- [x] Release workflow repaired for existing-tag and prerelease testing.
- [x] `v0.2.0` release built, signed, verified and published by CI.
- [x] Documentation updated.
- [ ] Android runtime test observed on a physical device or KVM runner.
- [ ] Profile-mode performance measured on a mid-range device.
- [ ] Phase 3 reviewed and accepted.
- [ ] Phase 4 started.
