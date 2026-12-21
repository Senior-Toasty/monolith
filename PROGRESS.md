# PROGRESS — Monolith

Last updated: 2026-12-20
Current phase: Phase 9 (QA and gameplay regression) — automated acceptance complete; signed `v0.8.3` QA release published and verified; `v0.8.2` is the previous QA release. `v0.8.1` and `v0.8.0` remain earlier QA releases. Clean-device, profile-mode performance, device side-by-side and licensing acceptance remain open. Phase 9 is the final phase; no Phase 10.
Phase 0 content commit: `44a4627ac1f0f47ec3c01a71baf999b12454d2f4`.
Phase 1A content commit: see `git log --oneline`.
Phase 1B content commit: see `git log --oneline`.
Release tags: `v0.8.3` -> `fb9a42a17ce007de4940f0d06c10cb1de9cdc126`; `v0.8.2` -> `3b9e52224777e5e7fb569fc518fc1596866e916f`; `v0.8.1` -> `ccd1808335ed49b558d6219183b53b00d8514e36`; `v0.8.0` -> `b0049bec1b3e89f90bb62587c2ded439b3b16c7c`; `v0.7.0` -> `dd22ce122b1978bf67141d48deaacff99ef96a66`; `v0.6.0` -> `82a11a1261c6a2d0a60e47d4c1d1dda96d4e23ec`; `v0.3.0` -> `3deb360b93a6782b8ae01712df214ffa447321cc`; `v0.2.0` -> `904deb4018c1426ceb153f59160d73bc1426fedf`; `v0.1.0` -> `12b5cb3b4189f7d624f37e244af9796fcdd7ab85`.

## Phase status

| Phase | Name | Status |
|---|---|---|
| 0 | Audit and foundation | Complete |
| 1A | Core foundation and Android build | Complete; required CI green; emulator manual |
| 1B | Player vertical slice | Complete (implementation); Android runtime acceptance pending |
| 2 | Sword, cleansing and core HUD | Complete (implementation); Android runtime acceptance pending |
| 3 | Enemies and hazards | Complete (implementation); Android runtime acceptance pending |
| 4 | Sections, waves, shops and progression | Complete (implementation, CI and signed release); Android runtime acceptance pending |
| 5 | Presentation and audio | Complete; CI-verified; device acceptance pending |
| 6 | Android UX and platform | Implemented and CI-verified; device acceptance pending |
| 7 | Settings, accessibility and persistence | Complete; CI and signed release verified; device acceptance pending |
| 8 | Release engineering | Complete; CI and signed release verified; clean-device acceptance pending |
| 9 | QA and gameplay regression | Automated acceptance complete; signed `v0.8.3` published; device/performance/device-side-by-side and licensing blocked |

## Phase 0 checklist

- [x] Located the original Godot project inside `recovered-project.zip`.
- [x] Read the repository structure and all existing documentation.
- [x] Verified the ZIP hash and integrity.
- [x] Extracted a byte-for-byte reference copy to `original-godot/`.
- [x] Inspected the project, scripts, scenes, audio buses, input map, physics layers and assets.
- [x] Documented every gameplay and presentation system in `docs/ORIGINAL_GAME_AUDIT.md`.
- [x] Evaluated the Flutter + Rust architecture and the Dart–Rust boundary.
- [x] Created the six required documents, the audit, testing strategy and CI/CD design.
- [x] Added the static validation tool.
- [x] Ran validation checks and committed Phase 0 to `main`.

## Phase 1A checklist

- [x] Reviewed the repository docs, Phase 0 audit, architecture and roadmap.
- [x] Installed and configured Flutter 3.50.3, Dart 3.14.3, Rust 1.100.1, Java 21, Android SDK 36 and NDK 28.2.13676358.
- [x] Created the Flutter application in `app/`.
- [x] Created the Rust workspace in `rust/` with `monolith_core`.
- [x] Integrated `flutter_rust_bridge` 2.13.0 and generated committed bindings.
- [x] Implemented the fixed-step clock, stable errors, self-test, echo and opaque `GameCore`.
- [x] Implemented the startup gate, loading, failure, retry and copy-details states.
- [x] Implemented a responsive home page with real core status.
- [x] Implemented diagnostics: 600-tick self-test, boundary echo and fixed-step probe.
- [x] Implemented settings: theme, text scale and reduce motion, persisted with `shared_preferences`.
- [x] Added real Dart unit, widget and host Rust boundary tests.
- [x] Added the Android native-core integration test.
- [x] Added `tool/test_integration.sh` and `tool/verify_apk.sh`.
- [x] Built and verified debug and release APKs locally.
- [x] Added CI jobs for foundation, Rust, Flutter, binding drift, boundary integration and Android debug APK, plus a manual emulator job.
- [x] Repaired the release workflow for tag pushes and manual dispatch, PKCS12 signing, signature verification and GitHub Release publication.
- [x] Published signed release `v0.1.0` with a named APK and SHA-256 checksum.
- [x] Updated the six required documents and the testing/CI docs.
- [x] Committed Phase 1A to `main`.

## Phase 1B checklist

- [x] Re-read the original Godot scenes and scripts relevant to the intro room.
- [x] Extracted 46 player frames, 75 floor tiles and 2 dash pickups without modifying `original-godot/`.
- [x] Added the original asset extraction tool and committed manifests under `app/assets/game/`.
- [x] Implemented the Rust player simulation: movement, vertical input halving, dash, recharge, pickups, floor/fall and pause.
- [x] Implemented the Rust camera and room floor test.
- [x] Added `GameCore.load_room`, `tick`, `game_snapshot`, `set_paused` and `is_paused` to the FRB boundary.
- [x] Implemented the Flutter game page, custom Canvas renderer, touch controls, keyboard controls, pause overlay and load failure state.
- [x] Added Dart input, asset, game-page and boundary tests.
- [x] Extended the Android integration test to enter the game and assert the renderer loads.
- [x] Built and verified a debug APK containing the game assets and Rust library.
- [ ] Run the Android integration test on a physical device or KVM runner.
- [ ] Measure profile-mode performance and memory on a mid-range device.
- [ ] Review and accept Phase 1B.

## Phase 2 checklist

- [x] Re-read the original sword, slash, enemy, shrine, HUD and intro-scene data.
- [x] Extended `tools/extract_game_assets.py` to extract sword, slash, cleanse, Mumford, shrine and HUD assets without modifying `original-godot/`.
- [x] Generated `combat_manifest.json` and extended `intro_room.json` with the ground sword, three shrines, one stationary Mumford target and shrine interaction radius.
- [x] Implemented the Rust sword state machine: pickup, idle follow, three-hit combo, lunge, slash spawn and damage.
- [x] Implemented real slash polygon/circle collision against the Mumford hurtbox from the original scene.
- [x] Implemented shrine cleansing: interaction prompt, sword flight, plunge, normalized progress, completion and one coin reward.
- [x] Implemented coin attraction, pickup, currency, fade and cleanup without a missing-sound wait.
- [x] Implemented player health, damage, 2 s invulnerability, 0.2 s hit-stop, death and game-over snapshot state.
- [x] Implemented camera shake from hits and cleansing.
- [x] Added the Flutter sword, slash, Mumford, shrine, coin and cleanse-effect renderer.
- [x] Added health, dash and currency HUD from real snapshots; added contextual attack, cleanse and return controls and keyboard bindings.
- [x] Added game-over overlay with a real restart that resets the Rust run.
- [x] Added Rust unit and API integration tests for combat, cleansing, coins and damage.
- [x] Added Dart input, HUD, renderer, game-over and real Dart-Rust combat/cleansing tests.
- [x] Built and verified a debug APK containing the Phase 2 assets and native libraries.
- [x] Updated `AGENTS.md`, `rulestofollow.md`, `HANDOFF.md`, `PROGRESS.md`, `ROADMAP.md` and `ARCHITECTURE.md`.
- [ ] Run the Android integration test on a physical device or KVM runner.
- [ ] Measure profile-mode performance and memory on a mid-range device.
- [ ] Implement sword/attack SFX and music stems in Phase 5.

## Phase 3 checklist

- [x] Re-read the original Mumford, beam-start, spear and player-fall scripts and scenes.
- [x] Extracted Mumford walk/attack/stun frames, beam-start frames, spear travel/shadow/landing/landed variants and player awaken/fallen frames without modifying `original-godot/`.
- [x] Implemented the deterministic seeded RNG used by AI state choice and spear placement.
- [x] Implemented Mumford spawn, idle, walk-to-player, wander, attack, stun omission, damage, death and fade.
- [x] Implemented the 241 px attack area, 0.583 s telegraph, three spear targets and the original offsets.
- [x] Implemented beam-start telegraphs, spear travel, shadow, landing window, damage radius, landed variants and fade.
- [x] Connected spear damage to health, 2 s invulnerability, 0.2 s hit-stop and camera shake.
- [x] Implemented fall damage and the 5-frame `awaken` animation.
- [x] Extended `GameSnapshot` with enemy animation/facing/scale, beam telegraphs and spears.
- [x] Added two Mumford test targets on original floor tiles to exercise multiple enemies.
- [x] Added the Flutter Mumford, beam, spear-shadow, falling-spear, landing and landed rendering.
- [x] Added the `SPEARS INCOMING` HUD warning while a spear is falling.
- [x] Added Rust unit/API tests for state transitions, spear timing, damage, fall damage and ids.
- [x] Added Dart asset/renderer tests and real boundary tests for enemy attack, spears and fall damage.
- [x] Built and verified a debug APK containing the Phase 3 assets and native libraries.
- [x] Regenerated and committed the FRB bindings.
- [ ] Run the Android integration test on a physical device or KVM runner.
- [ ] Measure profile-mode performance and memory on a mid-range device.
- [ ] Implement enemy hit SFX in Phase 5.

## Phase 4 checklist

- [x] Re-read the original section scenes, gate, shop, wave-spawner, camera and audio-mood scripts.
- [x] Extended `tools/extract_game_assets.py` to extract gate/shop art and generate `sections.json` from the original scenes without modifying `original-godot/`.
- [x] Preserved the section order `intro_section -> intro_game_loop -> hall_section -> combat_section_1 -> hall_section_2 -> combat_section_2 -> hall_section`.
- [x] Parsed tile layouts, spawns, gates, exits, wave positions, shops, shrines, sword, dash pickups, camera zoom, canvas/background colors and audio mutes.
- [x] Implemented Rust section loading, gate payment, full heal, forced dash, exit radius, transition state and invalid-next-section protection.
- [x] Implemented the Rust wave spawner with the original 2 + iteration count, 16 s interval, 16-enemy hall cap, 2-enemy intro cap, shuffled positions and iteration cap.
- [x] Implemented Rust shop proximity, the four original upgrades, starting price 1, +1 price escalation, atomic currency deduction and persistent run upgrades.
- [x] Matched the original upgrade effects: damage +0.2, cleanse +1.5, max health +1 (cap only), max dash +1 and refill.
- [x] Kept shops and shrines available after gate payment so the hall shop is not erased by the gate transition.
- [x] Added `sections`, `sectionIndex`, `gate`, `shops`, `wave` and upgrade prices to the FRB snapshot and Dart service.
- [x] Added Flutter rendering for section tiles, gate button/cost frames, shop floor and section canvas/background tint.
- [x] Added the shop overlay with real prices, affordability and purchase calls; no duplicate price rules in Dart.
- [x] Added Rust tests for section load, transition, gate payment/refusal, missing next section, shop purchase, wave cap and section mood.
- [x] Added Dart asset tests for the six-section chain and a widget test for the shop/gate HUD.
- [x] Added real Dart-Rust boundary tests for a section transition and a shop purchase that changes max health.
- [x] Ran the original-project validation, asset drift check, Rust fmt/clippy/tests, Dart format/analyze/tests, boundary integration and a debug APK build.
- [ ] Run the Android integration test on a physical device or KVM runner.
- [ ] Measure profile-mode performance and memory on a mid-range device.
- [x] Implement section mood audio and transition effects in Phase 5.

## Phase 5 checklist

- [x] Re-read the original lighting, background, level-particle, slash-light, audio-bus and font nodes.
- [x] Extended `tools/extract_game_assets.py` to emit `audio.json`, `presentation.json`, the seven music stems, the four original SFX, four lighting textures, Bebas Neue and its OFL licence.
- [x] Added `flutter_soloud` 5.6.1 and a `GameAudio` interface with `SilentGameAudio` and `MonolithAudio` implementations.
- [x] Loaded all seven stems and started them together with looping enabled.
- [x] Applied the original seven per-section audio mutes and the default mute state.
- [x] Added music and effects volume controls plus a mute switch to settings, persisted with `shared_preferences`.
- [x] Mapped the four original `GameEvent`s to `sword_pickup`, `sword_swing`, `sword_hit` and `cleanse_completed`; did not invent coin, dash, damage, gate, shop or UI sounds.
- [x] Added pitch variation for the sword swing from the original audio stream pitch range.
- [x] Paused and resumed stems with the game pause menu and Android app lifecycle.
- [x] Added the original sky light, section lights and slash light with additive blending.
- [x] Added deterministic section particles with the original amount, lifetime, emission box, direction, speed and three-stop gradient.
- [x] Added the screen-space background gradient at its original position and scale.
- [x] Added the 0.35 s section transition fade from the Rust transition timer.
- [x] Applied Bebas Neue to the title, app bar and game title; bundled its OFL licence.
- [x] Added Dart tests for the audio manifest, presentation manifest, decibel conversion, section mutes, pause/resume and settings controls.
- [x] Ran original-project validation, asset extraction, Rust fmt/clippy/tests, Dart format/analyze/tests and a debug APK build.
- [x] Phase 5 CI run `50618996428` passed every required job.
- [ ] Verify stem synchronization on a physical Android device over at least one full loop.
- [ ] Confirm Android audio focus, headphone changes and background/resume behaviour on a device.
- [ ] Measure profile-mode frame time and memory with lighting and 2000-particle sections.
- [ ] Compare lighting and particles side by side with the original Godot build.
- [ ] Review and accept Phase 5.

## Phase 6 checklist

- [x] Added `GamePlatform` with a no-op test implementation and an Android `MethodChannel` implementation.
- [x] Added native `MainActivity` audio-focus request/abandon with `USAGE_GAME` and `CONTENT_TYPE_MUSIC`.
- [x] Added keep-awake through `FLAG_KEEP_SCREEN_ON`; no wake-lock permission is required.
- [x] Added immersive-sticky system UI on game entry and restored edge-to-edge on exit.
- [x] Added back-gesture handling: first back pauses, second back asks before exiting.
- [x] Added an explicit Exit game action to the pause overlay.
- [x] Added a persisted Haptics setting, enabled by default.
- [x] Added event-driven haptics only for dash, sword hit and player damage.
- [x] Added Dart tests for settings persistence, haptics mapping, silent platform safety, audio-focus pause and the back-gesture pause/confirmation path.
- [x] Built and verified the debug APK with the Kotlin platform channel: version `0.5.0` / `5000`.
- [x] CI run `50624372003` is green for the Phase 6 commit `5da134a`.
- [ ] Verify audio focus, background/resume, immersive mode and haptics on a physical device or KVM runner.
- [ ] Verify the game is fully playable with touch only across common aspect ratios and notches.
- [ ] Measure profile-mode frame time, memory and 30-minute stability.
- [ ] Review and accept Phase 6.

## Phase 7 checklist

- [x] Re-read the phase prompt, audit, settings, UI, audio, input and persistence code.
- [x] Confirmed the original Godot project has no settings screen, save system or `user://` persistence.
- [x] Added master volume plus the existing music/effects volume and mute controls; master scales both channels.
- [x] Added high contrast, control opacity, theme, text scale and reduce motion to the central settings model.
- [x] Applied system text scale and system disable-animations on top of the app preferences.
- [x] Added semantic labels and percentage formatters to all settings sliders.
- [x] Added HUD live-region labels for spears, waves and gates, plus health/currency/dash/cleanse labels.
- [x] Replaced per-key writes with schema-versioned JSON settings, legacy migration, clamping and corrupt-data recovery.
- [x] Serialised writes so rapid changes cannot reorder persistence.
- [x] Added tests for defaults, JSON, legacy migration, corruption, unsupported schema, restart restoration, save failures and write ordering.
- [x] Added tests for master volume/mute application, reduced motion, control opacity, semantics and narrow/wide layouts.
- [x] Ran Rust fmt/Clippy/tests, Dart format/analyze/tests, real boundary tests and asset validation.
- [x] Built and verified debug and release APKs locally at `0.6.0` / `6000`.
- [x] Ran the mandatory release CI workflow and verified signature/checksum/release assets (`v0.6.0`).
- [ ] Android runtime acceptance on a physical device or KVM runner.
- [x] Review and accept the implementation and release; device acceptance remains separately tracked.

## Phase 8 checklist

- [x] Re-read the release workflow, CI workflow, signing documentation and APK verifier.
- [x] Added documentation, original-project, asset-drift and signing-material preflight to the release workflow.
- [x] Added FRB binding-drift verification to the release workflow.
- [x] Added a monotonic versionCode gate against the latest published release.
- [x] Added a gate requiring the tagged commit to be on `main`.
- [x] Added post-staging SHA-256 verification before publication.
- [x] Extended release APK verification to require `libapp.so` for every packaged ABI.
- [x] Added "Changes since the previous release" to release notes.
- [x] Documented keystore backup, rotation, compromise response, rollback and the Play/AAB boundary.
- [x] Bumped the build to `0.7.0+7000`.
- [x] Ran the hardened release CI for `v0.7.0` and verified the published signature and checksum.
- [ ] Clean-device install/update smoke test on a physical device or KVM runner.
- [x] Review and accept Phase 8; clean-device acceptance remains separately tracked.

## Validation results

### Toolchain

| Tool | Version |
|---|---|
| Flutter | 3.50.3 stable |
| Dart | 3.14.3 |
| Rust / Cargo | 1.100.1 |
| `flutter_rust_bridge` / codegen | 2.13.0 |
| Java | 21 (`openjdk-21-jdk-headless`) |
| Android SDK | build-tools 36.0.0; platforms 34, 35, 36 |
| Android NDK | 28.2.13676358 |

### Rust

Commands:

```bash
cd rust
cargo fmt --all -- --check
cargo clippy --workspace --all-targets --all-features -- -D warnings
cargo test --workspace --all-features
```

Results:
- `cargo fmt`: pass (exit 0).
- `cargo clippy`: pass (exit 0).
- `cargo test`: **85 passed, 0 failed**.

### Flutter and Dart

Commands:

```bash
cd app
flutter pub get
dart format --output=none --set-exit-if-changed lib test integration_test
flutter analyze
MONOLITH_CORE_LIB=/workspace/project/monolith/rust/target/release/libmonolith_core.so flutter test
```

Results:
- `dart format`: pass.
- `flutter analyze`: **No issues found**.
- `flutter test`: **65 passed, 0 failed, 2 skipped** without the host library; **80 passed, 0 failed** with `MONOLITH_CORE_LIB` set, including the 15 real boundary tests.

The test suite covers settings serialization and persistence, audio and presentation manifests, decibel conversion, section mutes, pause/resume, volume controls, haptics mapping and persistence, audio-focus pause, back-gesture pause/exit confirmation, the core API contract, bootstrap failure handling, startup loading/error/retry, home navigation and responsive layouts, diagnostics self-test/echo/probe, settings UI and persistence failures, player input mapping, the six-section asset chain, gate/shop HUD, game page pause/load-failure states, and the real generated Rust gameplay API.

### Dart–Rust boundary

`tool/test_integration.sh` builds the host Rust library, sets `MONOLITH_CORE_LIB`, and runs `test/rust_boundary_test.dart` plus `test/gameplay_boundary_test.dart`. It exercises `coreInfo`, `echo`, `selfTest`, opaque `GameCore` creation, `advance`, `health`, `snapshot`, `reset`, `loadRoom`, `tick`, movement, pickup, dash, pause, sword pickup, slash damage, cleansing, coin collection, player damage, invulnerability, hit-stop, death and error propagation.

Result: **15 boundary tests passed** (6 core boundary + 9 gameplay boundary). The gameplay tests include section loading/transition, a real shop purchase, Mumford telegraphs and three spears, fall damage/awaken, sword damage and cleansing.

### Android builds

Debug:

```bash
cd app
flutter build apk --debug
cd ..
bash tool/verify_apk.sh debug
```

Result: **pass** for Phase 7. The APK contains `libmonolith_core.so` for `arm64-v8a`, `armeabi-v7a` and `x86_64`, plus the extracted `assets/game/` files. Package `com.seniortoasty.monolith`, label `Monolith`, version `0.6.0` (version code `6000`).

- Size: about 177 MB.
- SHA-256: `0cc9b26cbb9496470a393939e06532b91e7065b518d9fb8a6b08e5163fdf9fb3`.
- The Kotlin `MainActivity` platform channel compiles into this APK; the build is the native integration check available without a device.

Release:

```bash
cd app
flutter build apk --release
cd ..
bash tool/verify_apk.sh release
$ANDROID_HOME/build-tools/36.0.0/apksigner verify --verbose app/build/app/outputs/flutter-apk/app-release.apk
```

Result: **pass** for the Phase 7 local build. The release APK is about 68.7 MB, contains `libapp.so` and `libmonolith_core.so` for the packaged ABIs, and verifies with APK Signature Scheme v2.

- SHA-256: `e49618ff68683aadd5032c1dd60daa9a59d46a7a6b1250b65d80900220034ac2`.
- Signer: local debug key because no `key.properties` exists in this sandbox.
- This local APK is not distributable; the mandatory release CI must sign the published APK with the repository release keystore.
- Published releases `v0.1.0`, `v0.2.0` and `v0.3.0` were signed by CI with the release keystore.
- Published `v0.1.0` SHA-256: `a60c2b9e3ceffc50369f4880bb81ecab0e0cd1e06b83e69afcc8747fd15b551f`.
- Published `v0.1.0` certificate SHA-256: `66e69358486bfae8a395be864d29b48a5f1081ab8bb0c34f013aeae110ecd109`.

### Bindings

`flutter_rust_bridge_codegen generate` was regenerated after the Phase 5 API changes (one-shot `GameEvent`/`GameEventKind` and API version 2). CI regenerates and fails on drift.

### CI

Phase 4 CI run `50568628764` passed on commit `3deb360`. Phase 5 CI run `50618996428` passed on commit `3b61dca`. Phase 6 CI run `50624372003` passed on commit `5da134a`. Phase 7 CI run `50635721664` and release run `50637540717` passed. Phase 8 local validation:

- Original-project validation: pass (`VALIDATION OK`).
- Rust format, Clippy and tests: pass (85 tests).
- Dart format, analysis and tests: pass (92 tests with the host boundary; 77 with 2 skipped without it).
- Dart-Rust boundary integration: pass (15 tests).
- Android debug APK build and verification: pass (version `0.6.0`, code `6000`).
- Android release APK build and verification: pass locally (version `0.6.0`, code `6000`; debug-signed only).
- Audio, presentation and extracted-asset validation: pass; no asset drift.
- Phase 7 CI run `50635721664` passed; release run `50637540717` published `v0.6.0`. Downloaded APK checksum, `apksigner` v2, package, label, version and ABIs verified.
- Phase 8: both workflow files parse as YAML; `bash -n tool/verify_apk.sh` passes; the new all-ABI release check passes on the `0.6.0` APK; monotonic arithmetic with `v0.6.0` and `0.7.0` passes.
- Phase 8 code: Rust **85 tests**, Flutter **92 tests** with the host boundary, **15 boundary** tests; `flutter analyze` and format clean.
- Phase 8 debug APK: `0.7.0` / `7000`, SHA-256 `ea8650d8deb64b3771433d8c5563b8fca6387d7ac7646cac0aa059d8bf2d4b93`.
- Phase 8 release APK: `0.7.0` / `7000`, locally debug-signed, SHA-256 `c6df8922b59263259f91f4ac64f39f12d9a7a74daa1119a61ca358d5e7ff3a73`.
- Phase 8 CI run `50640359798` passed; release run `50641943949` published `v0.7.0`. Downloaded APK checksum, `apksigner` v2, package, label, version, ABIs and three `libapp.so` entries verified. Clean-device install/update smoke test remains pending.

The configured jobs are:

- Foundation / original audit.
- Rust format, lint and tests.
- Dart format, analyze and tests with the real host Rust library.
- FRB generated bindings are current.
- Dart–Rust boundary integration.
- Android debug APK build, verification and artifact upload.
- Android emulator integration on manual runs only; it is advisory because GitHub-hosted Linux runners have no KVM.
- Signed release on tags (`v*`) and manual dispatch with a tag input.

### Signed GitHub Releases

Release `v0.3.0` (Phase 4 gameplay slice) was built and published from commit `3deb360b93a6782b8ae01712df214ffa447321cc`:

- Release workflow run: **50569435929**, success.
- Release: https://github.com/Senior-Toasty/monolith/releases/tag/v0.3.0
- APK asset: https://github.com/Senior-Toasty/monolith/releases/download/v0.3.0/Monolith-v0.3.0-release.apk
- Checksum asset: https://github.com/Senior-Toasty/monolith/releases/download/v0.3.0/Monolith-v0.3.0-release.apk.sha256
- Version name: `0.3.0`; version code: `3000`.
- APK SHA-256: `8a95086175360d378ec4e9b261b1781dfd8992dc8b366afb010039c452d1d35e`.
- Signing certificate SHA-256: `66e69358486bfae8a395be864d29b48a5f1081ab8bb0c34f013aeae110ecd109`.
- Downloaded asset passes `sha256sum -c`; the release workflow passed `apksigner verify --verbose --print-certs` (APK Signature Scheme v2) and reports package `com.seniortoasty.monolith`, label `Monolith`, version `0.3.0` / `3000`.
- The workflow deletes the temporary keystore, CSR and `key.properties` in an `if: always()` step.

Release `v0.2.0` (Phase 3 gameplay slice) was built and published from commit `904deb4018c1426ceb153f59160d73bc1426fedf`:

- Release workflow run: **50564149439**, success.
- Release: https://github.com/Senior-Toasty/monolith/releases/tag/v0.2.0
- APK asset: https://github.com/Senior-Toasty/monolith/releases/download/v0.2.0/Monolith-v0.2.0-release.apk
- Checksum asset: https://github.com/Senior-Toasty/monolith/releases/download/v0.2.0/Monolith-v0.2.0-release.apk.sha256
- Version name: `0.2.0`; version code: `2000`.
- APK SHA-256: `bd18a5aa4ffc16a956f8da53ca0e7c6c4c43b32ce086173dd068ca2d8507fddb`.
- Signing certificate SHA-256: `66e69358486bfae8a395be864d29b48a5f1081ab8bb0c34f013aeae110ecd109`.
- Downloaded asset passes `sha256sum -c`, `apksigner verify --verbose --print-certs` (APK Signature Scheme v2) and reports package `com.seniortoasty.monolith`, label `Monolith`, version `0.2.0` / `2000`.
- The workflow deletes the temporary keystore, CSR and `key.properties` in an `if: always()` step.

Release `v0.1.0` remains published from commit `12b5cb3b4189f7d624f37e244af9796fcdd7ab85` (tag run **50541221348**, manual run **50542335940**). It predates gameplay. Its APK SHA-256 is `a60c2b9e3ceffc50369f4880bb81ecab0e0cd1e06b83e69afcc8747fd15b551f` and it used the same signing certificate.

### Android runtime

Not yet observed passing. The sandbox has no KVM. A software-emulated API 30 run in CI booted in about 6.6 minutes, but `adb install` failed with `Broken pipe (32)` before the test could start. The emulator job is therefore manual and advisory. A physical-device run is still required before Phase 3 is accepted.

## Phase 9 checklist

- [x] Re-read the Phase 9 scope and acceptance criteria.
- [x] Added five real-core scripted replays for intro, combat, two-section loop, six-section chain twice and death.
- [x] Added finite-state, event-count and entity-cleanup assertions to the replay suite.
- [x] Added `rust/monolith_core/src/qa_soak.rs`: 108,000 ticks, bounded entities, finite state, resident-memory measurement and a six-section two-loop case.
- [x] Added `tool/qa_regression.sh` for the local full sequence.
- [x] Included the replay suite in `tool/test_integration.sh` and CI.
- [x] Recorded QA findings and the manual/device checklist in `docs/QA_REPORT.md`.
- [x] Corrected the inaccurate "three-hit combo kills a Mumford" test target.
- [x] Ran the full local suite: **88 Rust**, **103 Flutter with host library**, **20 boundary/replay**, clean analyze/format, `VALIDATION OK`, no asset drift.
- [x] Measured the 30-minute soak in release mode: **108,000 ticks, 0.462 s, 4.279 µs average, +20,480 bytes RSS**.
- [x] Measured the `0.8.3` release artifacts: universal **68,740,254 bytes**; `arm64-v8a` **26,055,660**; `armeabi-v7a` **22,770,252**; `x86_64` **27,860,344**; AAB **65,118,140** upload; per-device AAB download **13,385,336–13,406,597**.
- [x] Extended `tool/verify_apk.sh` with per-ABI split verification and Flutter's ABI version-code offsets.
- [x] Extended the release workflow to build, verify and publish per-ABI APKs and combined checksums.
- [x] Re-baselined the size budget to per-device APK ≤ 30 MB, universal ≤ 70 MB and AAB download ≤ 15 MB; recorded the APK/AAB decision.
- [x] Bumped the build to `0.8.1+8001`; release run `50686804770` published signed `v0.8.1` with verified checksums and signatures.
- [x] Corrected the global tile z-order, added a regression test, bumped the build to `0.8.2+8002`; release run `50691173751` published signed `v0.8.2` with verified checksums and signatures.
- [x] Fixed background colour modulation, background centering and tile draw order; added `app/test/game_view_test.dart` and verified with a Linux Flutter render harness.
- [x] Release run `50675010838` published signed `v0.8.0` with a verified checksum and signature.
- [ ] Clean-device install of `v0.8.3`.
- [ ] Upgrade over `v0.6.0`/`v0.7.0` without uninstalling.
- [ ] Full two-loop device playthrough, touch and controller.
- [ ] Device audio sync, audio focus, haptics and safe-area checks.
- [ ] Profile-mode 60 fps, process memory and 30-minute device soak.
- [ ] Side-by-side visual comparison with the original Godot build.
- [ ] Resolve art/music/SFX licensing.
- [ ] No P0/P1 defects and Phase 9 acceptance.

## Known issues / deviations

Original defects and open decisions are tracked in `docs/ORIGINAL_GAME_AUDIT.md` §8 and `ARCHITECTURE.md` §16. Current Phase 9 items:

1. The playable slice now contains movement, dash, sword pickup, a three-hit combo, Mumford AI, beam telegraphs, three vertical spears, fall damage/awaken, cleansing, coins, health/damage, HUD, game over, the six-section chain, wave spawners, shops, gates, run-persistent upgrades, layered music, four original SFX, lighting, particles, slash light, a section fade, immersive mode, keep-awake, audio focus, back-gesture pause and haptics. It is not a complete game: Android runtime acceptance, controller support, right-stick aim and final visual comparison remain.
2. Android runtime validation is manual and has not passed; a physical-device or KVM run is required before Phase 6 acceptance.
3. Stem synchronization, Android audio focus, headphone changes and background/resume audio have not been observed on a device. Audio focus is implemented and pauses on loss; focus gain does not auto-resume.
4. Lighting is an additive approximation of Godot `Light2D`; the original uses blend modes Flutter does not expose directly. The background modulation, background anchor and tile draw order were corrected in `0.8.1`, but a full side-by-side visual comparison with a running Godot build is still required.
5. Section particles are deterministic approximations of `Particles2D`, not a GPU particle system. The 2000-particle hall is drawn as points and still needs profile-mode measurement.
6. Only the four SFX present in the original project are bundled. Coin, dash, damage, gate, shop and UI sounds are silent because the original has no evidence of them.
7. Music/SFX licensing is not established for public distribution. Only Bebas Neue has a bundled licence; the audio provenance is documented as unresolved.
8. The launcher icon is still the Flutter default.
9. The debug APK is large because it contains four-ABI debug artifacts; use release builds for distribution.
10. `shared_preferences` stores presentation settings only; there is no run save.
11. The intro floor has gaps between tile islands. The original movement uses dash to cross them; Phase 2 does not add invisible bridges.
12. The release workflow publishes a universal APK, not an Android App Bundle. Play Store work remains.
13. The published `v0.1.0` APK predates gameplay; `v0.2.0` is the Phase 3 slice; `v0.3.0` is the Phase 4 slice. Phase 6 was `0.5.0` locally. Phase 7 is published as `v0.6.0`.
14. The floor, slash, enemy and spear tests are analytic, not a full physics engine; revisit only if measured gameplay needs justify Rapier2D.
15. Mumford stun and the unused horizontal spear are omitted; see ARCHITECTURE ADR-023.
16. The intro room contains two Mumford test targets on original floor tiles. This is a test-slice extension, not original intro content.
17. Master volume is an additive Android setting, not an original Godot setting. It scales the existing music/effects gains and does not create a new audio bus. The original has only per-bus mute.
18. The background gradient uses the original screen-space position and scale but maps it to a centred 640 × 360 design box; ultra-wide aspect handling needs a device check.
19. Settings persistence is presentation-only and schema-versioned. It is not a run save. Corrupt settings fall back to defaults with a warning; the next successful change overwrites the bad record.
20. Control remapping is not implemented. Touch controls remain fixed in the original corners; only opacity is configurable.
21. The release pipeline publishes a universal APK. There is no AAB/Play Store path, and no clean-device install/update test has run.
22. The release keystore is external. Losing it prevents in-place updates for sideloaded builds; rotation requires a new key and users may need to uninstall/reinstall.
23. Phase 9 automated replay found that a full three-hit combo deals 4.5 damage and does not kill a full-health Mumford (5 HP). A fourth hit is required. This matches the original arithmetic; the plan text was corrected in `docs/TESTING.md`.
24. The universal APK is 68.7 MB. Per-ABI APKs (22.8–27.9 MB) and an AAB (13.4 MB per-device download) are built and measured; the size budget was re-baselined in Phase 9. The universal APK remains the convenience sideload artifact.

## Next actions

1. Phase 7 is committed, pushed and published as `v0.6.0`; CI run `50635721664` and release run `50637540717` are green.
2. Phase 8 is committed, pushed and published as `v0.7.0`; CI run `50640359798` and release run `50641943949` are green.
3. The published APK signature, checksum, version and ABIs were verified.
4. Phase 9 automated acceptance is complete; signed `v0.8.3` is published (run `50703362238`), `v0.8.2` is the previous QA release and `v0.8.1`/`v0.8.0` remain earlier QA releases. Device, performance, device side-by-side and licensing acceptance remain open.
5. Run the clean-device install and `v0.6.0` upgrade smoke test on a physical device or KVM runner.
6. Run the Android integration test and record the result.
7. Verify audio focus, background/resume, immersive mode, haptics, settings persistence, text scaling, high contrast and control opacity on a device.
8. Verify touch-only play across common aspect ratios and notches.
9. Listen to the seven stems on a device for one full loop; confirm sync and section mutes.
10. Measure profile-mode frame time and memory on a mid-range device, especially `hall_section_2` with 2000 particles.
11. Compare lighting, particles, slash light and background against the original Godot build side by side.
12. Resolve licensing. The APK/AAB distribution decision is resolved: per-ABI APKs are published and the AAB is the Play path once licensing is cleared.
13. Back up the release keystore and passwords outside the repository; losing them prevents updates.

## Changelog

### 2026-12-20 — Phase 9 background canvas modulation (signed `v0.8.3` published)

- A limited Godot 3.5.3 side-by-side capture under Xvfb found that the background sprite was modulated by the section `background_color` but not by the scene `CanvasModulate`.
- Added `backgroundModulation` and applied it to the background filter; added a regression test.
- Re-ran the full local suite: 88 Rust tests, 103 Flutter tests, 20 boundary/replay tests, clean format/analyze, `VALIDATION OK`, no asset drift, Android debug and release builds.
- Bumped the build to `0.8.3+8003`; release run `50703362238` published signed `v0.8.3` with verified checksums and signatures.

### 2026-12-20 — Phase 9 tile z-order (signed `v0.8.2` published)

- Corrected tile draw order to the original global z bands: all walls, then all pillars, then all tops. The previous per-tile order could draw a front wall over a back top.
- Added a `tileDraws` regression test; Flutter suite is now **102 tests**.
- Validation: **88 Rust**, **102 Flutter** with the host library, **20 boundary/replay**, clean format/analyze, `VALIDATION OK`, no asset drift.
- Release run `50691173751` published signed `v0.8.2`; universal APK 68,740,254 bytes, SHA-256 `c6c9af7ef10f4afd00078efa9bbc020b18e188541d115f4a8dd07983a2f99902`.
- AAB 65,117,724 bytes; per-device `arm64-v8a` download 13,385,336–13,406,597 bytes.
- Device, performance, full side-by-side and licensing acceptance remain open.

### 2026-12-20 — Phase 9 visual fidelity (signed `v0.8.1` published)

- Fixed the background `ui.ImageShader` that suppressed the section `canvas.saveLayer` colour filter; replaced it with a full-image `drawImageRect` plus clamped edge/corner strips.
- Centered the background sprite at its original Godot design position `(123, 186)` instead of anchoring it top-left.
- Preserved the manifest tile order and drew wall, pillar, top per tile; v0.8.2 corrects this to the original global z bands.
- Added `app/test/game_view_test.dart` for the destination and clamped strip geometry.
- Validation: **88 Rust**, **101 Flutter** with the host library, **20 boundary/replay**, clean format/analyze, `VALIDATION OK`, no asset drift.
- Release run `50686804770` published signed `v0.8.1`; universal APK 68,740,250 bytes, SHA-256 `e4c8465db87931e1e4a8b4e9aa14cc908fbff0ea9841e5476d7c64cb2999cef1`.
- Device, performance, full side-by-side and licensing acceptance remain open.

### 2026-12-20 — Phase 9 QA (automated acceptance complete; signed `v0.8.0` published)

- Added five real-core scripted replays: intro, combat, two-section loop, six-section chain twice and death.
- Added `rust/monolith_core/src/qa_soak.rs`: 108,000 ticks, bounded entities, finite state, resident memory and a six-section two-loop case.
- Added `tool/qa_regression.sh`; `tool/test_integration.sh` now runs the replay suite.
- Recorded findings in `docs/QA_REPORT.md` and corrected the three-hit combo test target.
- Automated results: **88 Rust**, **97 Flutter** with the host library, **20 boundary/replay**, clean format/analyze, `VALIDATION OK`, no asset drift.
- 30-minute soak, release profile: 108,000 ticks in 0.462 s, 4.279 µs average, +20,480 bytes RSS.
- Extended the release workflow with per-ABI APKs and combined checksums; added `release-split` verification.
- Release run `50675010838` published signed `v0.8.0`; universal APK SHA-256 `2646f86516a5e785b800ebc6d1b0f7d812be1ead41276db46a97dea05547e463`.
- Device, performance, audio and side-by-side acceptance remain open. Licensing remains an owner decision.

### 2026-12-20 — Phase 8 release engineering

- Hardened the release workflow with documentation, original-project, asset-drift, signing-material, binding-drift and full test preflight.
- Added monotonic versionCode and `main` ancestry gates, post-staging checksum verification and per-ABI `libapp.so` checks.
- Added release-note change lists and documented key backup/rotation/compromise and rollback.
- Bumped to `0.7.0+7000`.
- Local validation: YAML parse, shell syntax, existing-APK verification, monotonic arithmetic, 85 Rust / 92 Flutter / 15 boundary tests and debug/release APK builds pass. Release CI and signature/checksum verification passed.

### 2026-12-20 — Phase 7 settings, accessibility and persistence

- Added master volume, high contrast and touch-control opacity to the central settings model.
- Added schema-versioned JSON persistence with legacy migration, clamping, corrupt-data recovery and serialised writes.
- Applied system text scale and disable-animations; added settings and HUD semantics.
- Added tests for defaults, changes, JSON, migration, corruption, restart, save failures, ordering, audio/mute, reduced motion, semantics and narrow/wide layouts.
- Validation: **85 Rust**, **92 Flutter (77 with 2 skipped without host)**, **15 boundary** tests; `flutter analyze` clean; debug APK `0.6.0` (`0cc9b26c...`) and local release APK `0.6.0` (`e49618ff...`) built and verified.
- CI run `50635721664` and release run `50637540717` passed; `v0.6.0` is published. Android runtime acceptance remains pending.

### 2026-12-20 — Phase 6 Android UX and platform

- Added native Android audio focus, keep-awake and focus-change callbacks through `monolith/platform`.
- Added immersive-sticky fullscreen, back-gesture pause/exit confirmation and an explicit Exit game action.
- Added a persisted Haptics setting and dash/hit/hurt cues.
- Paused on audio-focus loss; focus gain does not auto-resume.
- Added platform and settings tests.
- Validation: **85 Rust**, **65 Flutter (2 skipped; 80 with host boundary)**, **15 boundary** tests; `flutter analyze` clean; debug APK `0.5.0` built and verified (`c0a8834f...`).
- CI run `50624372003` is green; Android runtime acceptance remains pending; no release has been published for Phase 6.

### 2026-12-20 — Phase 5 presentation and audio

- Added the seven original music stems with default mute states and the original per-section mute patterns.
- Added the four original SFX (`unsheath`, `woosh`, `sword_hit_3`, `monolith done`) behind `GameEvent`s, with pitch variation for the swing.
- Added music/effects volume sliders and a mute switch, persisted with the existing settings store.
- Added sky light, section lights, slash light, section particles, the screen-space background gradient and a section fade.
- Bundled Bebas Neue and its OFL licence; applied it to the title, app bar and game title.
- Fixed the core contract to accept API version 2 and corrected the stale boundary expectation.
- Added `presentation_audio_test.dart` and extended asset validation in CI.
- Validation: **85 Rust**, **59 Flutter (2 skipped)**, **15 boundary** tests; `flutter analyze` clean; debug APK `0.4.0` built and verified (`8606c0c3...`).
- CI and Android runtime acceptance remain pending; no release has been published for Phase 5.

### 2026-12-20 — Phase 4 sections, waves, shops and progression

- Added the six-section chain, gate costs/transitions, wave spawners, hall shops and four run-persistent upgrades.
- Added reproducible `sections.json`, gate/shop assets and Flutter gate, wave and shop presentation.
- Corrected off-floor hall spawns and gates, preserved shops after gate payment, and added gate-enemy spawning near the intro gate.
- Added Rust, Dart, widget and real boundary coverage; suites are now **83 Rust**, **54 Flutter (2 skipped)** and **15 boundary** tests.
- GitHub Actions CI run `50568628764` is green; signed release `v0.3.0` was published by run `50569435929`.
- Bumped the local build to `0.3.0+3000`; Android runtime acceptance remains pending.

### 2026-12-19 — Phase 3 enemies and hazards

- Added the seeded RNG, Mumford spawn/idle/walk/attack/death AI, beam telegraphs, three vertical spears, spear damage and landing variants.
- Added fall damage and the original `awaken` animation.
- Added two Mumford test targets on original floor tiles for multi-enemy testing.
- Added Mumford/beam/spear asset extraction and Flutter rendering plus the `SPEARS INCOMING` HUD warning.
- Added 14 Rust tests and 1 Dart test; the suites were then 70 Rust, 64 Flutter and 13 boundary tests.
- Regenerated FRB bindings; repaired the release workflow with tag/release preflight and a prerelease input.
- Built and verified a Phase 3 debug APK locally.

### 2026-12-19 — Phase 2 sword, combat and cleansing

- Added the Rust sword state machine, real slash collision, stationary Mumford damage, shrine cleansing, coins, health/damage and camera shake.
- Added the Phase 2 asset extraction, `combat_manifest.json` and extended `intro_room.json`.
- Added sword/slash/Mumford/shrine/coin rendering, the health/dash/currency HUD, contextual controls, game over and restart.
- Added 25 Rust tests, 10 Dart tests and 3 real boundary tests, bringing the suites to 56 Rust, 63 Dart and 11 boundary tests.
- Built and verified debug and release APKs locally; CI and Android runtime validation remain pending.

### 2026-12-19 — Phase 1B first playable build

- Extracted the original intro room and player animation frames without modifying `original-godot/`.
- Added Rust player, camera and room simulation with 31 unit tests.
- Added the FRB gameplay boundary and 8 real boundary tests.
- Added the Flutter game page, custom Canvas renderer, input layer, pause overlay and asset pipeline.
- Added Dart input/asset/game-page tests; the full Flutter suite is 53 passing tests.
- Built and verified a debug APK containing the gameplay assets and Rust library.
- Android runtime acceptance and performance measurement remain pending.

### 2026-12-19 — Release CI repair and v0.1.0

- Fixed manual dispatch: the workflow now requires a `tag` input, checks out that tag and validates it against `pubspec.yaml`.
- Enforced PKCS12 signing, verified the keystore and key password with `keytool`, and compared the APK signer certificate with the keystore certificate.
- Added deterministic release version codes from the semantic tag and passed them to Flutter.
- Published `Monolith-v0.1.0-release.apk` and its SHA-256 checksum as GitHub Release assets.
- Preserved the debug CI workflow and its APK artifact.

### 2026-12-19 — Phase 1A

- Added the Flutter application shell in `app/`.
- Added the Rust `monolith_core` workspace with fixed-step clock, errors, self-test and opaque `GameCore`.
- Integrated FRB 2.13.0 and committed generated bindings.
- Added real Dart, widget, host boundary and Android integration tests.
- Added `tool/test_integration.sh` and `tool/verify_apk.sh`.
- Added debug/release APK verification and signed-release workflow.
- Added CI jobs for Rust, Flutter, bindings, boundary and Android debug, plus a manual emulator job.
- Updated `AGENTS.md`, `rulestofollow.md`, `HANDOFF.md`, `PROGRESS.md`, `ROADMAP.md`, `ARCHITECTURE.md`, `docs/TESTING.md`, `docs/CI_CD.md` and `README.md`.
- Pinned Flutter 3.50.3 (`.flutter-version`), Rust 1.100.1 (`rust-toolchain.toml`) and FRB 2.13.0.
