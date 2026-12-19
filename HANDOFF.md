# HANDOFF — Monolith Phase 1B and signed release

Date: 2026-12-19
Phase: 1B — Player vertical slice / first playable build
Status: Implemented and locally validated; debug APK built and verified. Android runtime acceptance still needs a physical device or KVM runner. Signed release `v0.1.0` remains the published baseline and does not contain Phase 1B gameplay.

## 1. What was done in this handoff

- Read all project documents and re-inspected the original Godot project.
- Reconstructed the intro room and player animation data directly from the original scenes:
  - `tools/extract_phase1b_assets.py` copies bytes unchanged from `original-godot/`.
  - It writes `app/assets/game/player_manifest.json` and `app/assets/game/intro_room.json`.
  - It produced 46 player frames, 75 floor tiles and 2 dash pickups.
- Implemented the Rust gameplay simulation:
  - Player position, velocity, facing and animation state.
  - Original speed 85 px/s, acceleration/friction 850 px/s², vertical input halving.
  - Dash speed 318.75 px/s, decay 552.5 px/s², 0.5 s duration, 2 s recharge.
  - Dash pickups increase maximum charges and refill them.
  - Analytic diamond-floor test with a 6 px margin matching the original floor capsule; fall/respawn at the last safe position.
  - Camera follow with 0.4 zoom and velocity lean; shake fields exist but no gameplay source yet.
  - Pause state and deterministic fixed-step ticking.
- Implemented the FRB boundary:
  - `GameCore.loadRoom`, `tick(InputFrame, deltaSeconds)`, `gameSnapshot`, `setPaused`, `isPaused`.
  - `GameSnapshot` carries player, camera, pickups and flow state.
- Implemented the Flutter game page:
  - Real game loop driven by `Ticker`, clamped delta, Rust `tick`.
  - Custom Canvas renderer: background, isometric tiles, pickups, player frames, facing, pixel filtering.
  - Touch joystick, dash button, keyboard WASD/arrows, Space dash, Esc pause.
  - Pause overlay, lifecycle pause, load/error/retry states, landscape orientation.
- Added real tests:
  - Rust: 31 tests, including movement, dash, recharge, pickup, floor/fall, pause, reset and tick behaviour.
  - Dart: input mapping, asset manifest/room validation, game page pause/error, existing settings/contract/widget tests.
  - Boundary: existing six tests plus two gameplay tests against the real host library.
  - Android integration test now navigates into the game and asserts the renderer loads.
- Updated `tool/test_integration.sh` to run both boundary test files.
- Built and verified a debug APK containing the game assets and Rust library.

## 2. What exists now

```
app/                                  Flutter application
  assets/game/                        original player/tile/background assets + manifests
  lib/main.dart                       startup gate and global error handling
  lib/src/app/                        theme, routes, MaterialApp, bootstrap
  lib/src/core/settings/              settings model, persistence, controller
  lib/src/features/home/              real core status, Play entry point
  lib/src/features/diagnostics/       self-test, echo, fixed-step probe
  lib/src/features/settings/          theme, text scale, reduce motion
  lib/src/features/game/              game page, HUD, pause overlay, load failure
  lib/src/game/                       boundary, assets, input, renderer, controls
  lib/src/rust/                       FRB-generated bindings (do not edit)
  test/                               Dart unit, widget and real boundary tests
  integration_test/                   Android native-core and game integration test
rust/
  monolith_core/src/api/core.rs       public API, snapshots and gameplay tests
  monolith_core/src/sim/player.rs     player movement, dash, pickups, fall
  monolith_core/src/sim/room.rs       diamond floor test
  monolith_core/src/sim/camera.rs     follow, zoom and lean
  monolith_core/src/sim/clock.rs      fixed-step clock and per-step callback
  monolith_core/src/frb_generated.rs  generated bridge (do not edit)
tools/
  extract_phase1b_assets.py           reproducible original-asset extraction
  validate_original_project.py        original ZIP/reference validation
tool/
  test_integration.sh                 host Rust library + Dart boundary tests
  verify_apk.sh                       APK ABI, package, label and version checks
.github/workflows/ci.yml              CI
.github/workflows/release.yml         signed release
```

## 3. What does not exist yet

- No sword, combat, damage, cleansing, enemies, waves, shops, currency or health HUD.
- No audio playback or music stems.
- No title screen beyond the home page; no game-over or restart flow.
- No section transitions, second room, save data or meta-progression.
- No camera-shake source; the snapshot fields are reserved.
- No performance measurement in profile mode on a physical device.
- No passing Android runtime test in this sandbox. The sandbox has no KVM; a physical device or KVM runner is still required.
- The published `v0.1.0` APK predates the playable slice; do not describe it as containing gameplay.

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
- `cargo test`: **31 passed, 0 failed**.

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
- `flutter test`: **53 passed, 0 failed**, including the real host Rust boundary tests.

### Boundary

`tool/test_integration.sh` builds the host library and runs `rust_boundary_test.dart` and `gameplay_boundary_test.dart`. The gameplay test moves the player, collects a pickup, dashes, pauses, resumes and resets. Result: **8 passed**.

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
- SHA-256: `d6e60ef4a9702b09d751a057ee44d65aaa8b3b938221d96f73ad6c0d1beae49b`.
- Size: about 188 MB (debug, four ABIs).
- Contains `libmonolith_core.so` for `arm64-v8a`, `armeabi-v7a` and `x86_64`, and the `assets/game/` files.

### Release build

```bash
cd app
flutter build apk --release
cd ..
bash tool/verify_apk.sh release
$ANDROID_HOME/build-tools/36.0.0/apksigner verify --verbose app/build/app/outputs/flutter-apk/app-release.apk
```

Result: **pass**. The APK is about 51 MB, contains the Rust library and game assets, and verifies with APK Signature Scheme v2. It is signed with the local Android debug key because no release keystore is present in this sandbox; CI release signing was not run for this commit.

### Original project validation

`python3 tools/validate_original_project.py` passed. The extraction script only reads `original-godot/` and writes into `app/assets/game/`; rerunning it produced no content changes.

## 5. Open questions / blockers

Blocking a public release:
- Asset/music/SFX licensing. The repository has no license. Bebas Neue is OFL; Pixeled is non-commercial; Retro Gaming is all rights reserved (both unused). Confirm rights for the art, music and SFX.
- Confirm whether the original defects listed in `docs/ORIGINAL_GAME_AUDIT.md` §8 should be preserved or fixed.

Before Phase 2:
- Run the Android integration test on a physical device or KVM runner.
- Measure profile-mode performance and memory on a mid-range device.
- Decide whether to keep the analytic floor test or introduce Rapier2D when combat collision arrives.
- Decide the exact Phase 2 scope and acceptance criteria; do not start combat by accident.

## 6. Exact objectives for Phase 2

Phase 2 is the combat foundation, not a continuation of the movement slice. Do not begin until Phase 1B is reviewed.

1. Extract and preserve the ground sword, sword idle/combo animations and relevant SFX.
2. Implement the Rust sword state machine: pickup, follow, bob/lean, three-hit combo timings, lunge, slash hitbox and damage.
3. Add a stationary Mumford hurtbox using the real original scene data; keep AI out of scope.
4. Implement cleansing shrines: prompt, sword flight/plunge, progress, completion and coin spawn.
5. Implement health/damage/invulnerability/status state in Rust, with tests for each rule.
6. Add the HUD for health, dash charges and currency; no fake values.
7. Add camera shake and hit feedback as presentation driven by Rust events/snapshots.
8. Extend boundary tests to a scripted combat scenario and the Android test to pick up the sword and hit the target.
9. Keep all Phase 1B tests green; update `PROGRESS.md`, `HANDOFF.md`, `ROADMAP.md` and `ARCHITECTURE.md`.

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
python3 tools/extract_phase1b_assets.py
bash tool/test_integration.sh
cd app && flutter build apk --debug
```

## 8. Published release

- Release: https://github.com/Senior-Toasty/monolith/releases/tag/v0.1.0
- APK: https://github.com/Senior-Toasty/monolith/releases/download/v0.1.0/Monolith-v0.1.0-release.apk
- Checksum: https://github.com/Senior-Toasty/monolith/releases/download/v0.1.0/Monolith-v0.1.0-release.apk.sha256
- Tag-triggered workflow: run `50541221348`, success.
- Manual-dispatch workflow: run `50542335940`, success; it rebuilt and updated the same release.
- Version: `0.1.0`, versionCode `1000`.
- APK SHA-256: `a60c2b9e3ceffc50369f4880bb81ecab0e0cd1e06b83e69afcc8747fd15b551f`.
- Certificate SHA-256: `66e69358486bfae8a395be864d29b48a5f1081ab8bb0c34f013aeae110ecd109`.
- Downloaded asset checks: `sha256sum -c` passes; `apksigner verify` reports APK Signature Scheme v2.

## 9. Handoff checklist

- [x] Repository docs and original project re-read.
- [x] Original intro room and player animations extracted without modifying `original-godot/`.
- [x] Rust player/camera/room simulation implemented and tested.
- [x] FRB gameplay boundary generated and committed.
- [x] Flutter game page, renderer, input, pause and load states implemented.
- [x] Dart unit/widget/asset tests added.
- [x] Real gameplay boundary test added and passed.
- [x] Debug APK built and verified with game assets.
- [x] Documentation updated.
- [ ] Android runtime test observed on a physical device or KVM runner.
- [ ] Phase 1B reviewed and accepted.
- [ ] Phase 2 started.
