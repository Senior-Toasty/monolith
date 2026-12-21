# HANDOFF — Monolith Phase 9

Date: 2026-12-20
Phase: 9 — QA and gameplay regression
Status: Automated acceptance complete. Signed `v0.8.3` QA release is published and verified; `v0.8.2` is the previous QA release. `v0.8.1` and `v0.8.0` remain earlier QA releases. Phase 9 is not fully accepted: clean-device, profile-mode performance and device side-by-side comparison need a physical device or KVM runner, and art/music/SFX licensing needs an owner decision. Phase 9 is the final phase; do not create Phase 10.

## Phase 9 record

### 1. What was done

- Added `app/test/qa_replay_test.dart` with five scripted real-core replays:
  - intro: sword and dash pickup, dash, cleanse, coin;
  - combat: three-hit combo plus follow-up, death event and no enemy entity;
  - two-section loop: ten transitions, exact index sequence, transient-entity cleanup and finite state;
  - six-section chain twice: twelve transitions, exact `[1,2,3,4,5,0,...]` sequence and cleanup;
  - death: exactly one `GameOver` event and no re-emission.
- Added `rust/monolith_core/src/qa_soak.rs`:
  - 108,000 ticks (30 simulated minutes) with movement, attacks, an active wave and a section reload every simulated minute;
  - bounded enemies, telegraphs, spears, slashes, coins and pickups;
  - finite state and a surviving player;
  - measured average tick and resident memory in debug and release;
  - six-section chain traversed twice with no leaks.
- Added `tool/qa_regression.sh` and included the replay suite in `tool/test_integration.sh`.
- Extended `tool/verify_apk.sh` with a `release-split` mode that checks one ABI, its native libraries and Flutter's ABI version-code offset.
- Extended the release workflow to build, verify and publish per-ABI APKs and a combined checksum file alongside the universal APK.
- Added `docs/QA_REPORT.md` with findings, the device/manual checklist, performance plan and acceptance tracking.
- Corrected the Phase 9 test target: the original combo deals 4.5 damage against 5 HP, so a fourth hit is required.
- Bumped the build to `0.8.0+8000` for the Phase 9 QA release.

- Fixed three presentation regressions found by a Linux Flutter render harness:
  - the background `ui.ImageShader` suppressed the section `canvas.saveLayer` colour filter; replaced with a full-image `drawImageRect` plus clamped edge/corner strips;
  - the background sprite is now centered at its original Godot design position `(123, 186)` instead of anchored top-left;
  - tiles keep the manifest scene order.
- Added `app/test/game_view_test.dart` for the centered background and clamped strip geometry.
- Bumped the build to `0.8.1+8001` for the visual-fidelity release.
- Corrected tile z bands to the original global order: all walls, all pillars, all tops. The previous per-tile order could draw a front wall over a back top. Added a regression test.
- Bumped the build to `0.8.3+8003` for the background-modulation release.

### 2. Validation performed

- Rust: **88 tests** pass; `cargo fmt` and Clippy clean.
- Flutter with the host library: **102 tests** pass.
- Dart–Rust boundary and replay: **20 tests** pass (6 core + 9 gameplay + 5 replay).
- `flutter analyze`: no issues. `dart format --set-exit-if-changed`: clean.
- `python3 tools/validate_original_project.py`: `VALIDATION OK`.
- Asset extraction and `git diff --exit-code -- app/assets/game`: no drift.
- 30-minute soak, release profile: **108,000 ticks in 0.462 s, 4.279 µs average, resident memory +20,480 bytes**.
- 30-minute soak, debug profile: 108,000 ticks in 2.06 s, 19.0 µs average, +20,480 bytes.
- Release APK sizes (`0.8.3`): universal **68,740,254 bytes**; `arm64-v8a` **26,055,660**; `armeabi-v7a` **22,770,252**; `x86_64` **27,860,344**.
- Android App Bundle (`0.8.3`): **65,118,140 bytes** upload; per-device download **13,385,336–13,406,597 bytes** for a Pixel-class `arm64-v8a` device (`bundletool get-size total --dimensions=ABI`).
- Visual fidelity harness: **passed** for background canvas modulation, background anchor and tile order. A limited Godot 3.5.3 side-by-side under Xvfb confirmed the background modulation fix; device side-by-side and audio comparison are **not run**.
- Device, performance and audio comparison: **not run**. No KVM or physical device is available.
- Phase 9 background-modulation release `v0.8.3`:
  - Release: https://github.com/Senior-Toasty/monolith/releases/tag/v0.8.3
  - Run: https://github.com/Senior-Toasty/monolith/actions/runs/50703362238 (success)
  - Commit: `fb9a42a17ce007de4940f0d06c10cb1de9cdc126`
  - Universal APK: 68,740,254 bytes, SHA-256 `85c1dd200e0729023c33365b3e78a05f1bc0b9f67d98b391d5694b780ca26536`
  - `arm64-v8a` SHA-256: `80872742e803bfc729d62e02eb2405e3e4934b8b0ffd8ee2eaddcc81a8ab95fb`
  - `armeabi-v7a` SHA-256: `68832f8be12d331ae4f2c033ec20730012feab2b77f97dcae218b67bb5d11b4d`
  - `x86_64` SHA-256: `323ccf30c03c21d7eaadae59470b3cfaba4afd04d6901048638504f4d96d2c4c`
  - Certificate SHA-256: `66e69358486bfae8a395be864d29b48a5f1081ab8bb0c34f013aeae110ecd109`
  - Both `.sha256` files pass `sha256sum -c`; `apksigner` reports v2 for all four APKs.
- Phase 9 tile-order release CI and signed `v0.8.2` evidence:
  - Release: https://github.com/Senior-Toasty/monolith/releases/tag/v0.8.2
  - Run: https://github.com/Senior-Toasty/monolith/actions/runs/50691173751 (success)
  - Commit: `3b9e52224777e5e7fb569fc518fc1596866e916f`
  - Universal APK: 68,740,254 bytes, SHA-256 `c6c9af7ef10f4afd00078efa9bbc020b18e188541d115f4a8dd07983a2f99902`
  - `arm64-v8a` SHA-256: `00f5dfecd8705fb67be6d012bc9edf237bb4d82e0a1c3c73f9dee19f01362251`
  - `armeabi-v7a` SHA-256: `ecd55462a7406b3598b2c5baa67cd3eeceb4ffedc2510d71c43b0b80f02500c6`
  - `x86_64` SHA-256: `c0a5f6512a451c0429758eea88e6b2563b2d08b4bf045038fd4806fbf2398eac`
  - Certificate SHA-256: `66e69358486bfae8a395be864d29b48a5f1081ab8bb0c34f013aeae110ecd109`
  - Both `.sha256` files pass `sha256sum -c`; `apksigner` reports v2 for all four APKs.
- Previous visual-fidelity release `v0.8.1`: run `50686804770`, commit `ccd1808335ed49b558d6219183b53b00d8514e36`, universal APK SHA-256 `e4c8465db87931e1e4a8b4e9aa14cc908fbff0ea9841e5476d7c64cb2999cef1`.
- Earlier release `v0.8.0`: run `50675010838`, commit `b0049bec1b3e89f90bb62587c2ded439b3b16c7c`, universal APK SHA-256 `2646f86516a5e785b800ebc6d1b0f7d812be1ead41276db46a97dea05547e463`.

### 3. Known limits

- No physical device or KVM runner is available, so clean-device install, upgrade-over-`v0.6.0`, audio focus, haptics, safe-area, thermal and device soak checks remain open.
- Profile-mode 60 fps, process memory and side-by-side visual comparison remain open.
- Licensing still blocks public distribution of the art, music and SFX.
- The universal APK is 68.7 MB; the per-device APKs are 22.8–27.9 MB and the AAB per-device download is 13.4 MB. The old 60 MB universal target was replaced by per-device budgets (see `docs/QA_REPORT.md` section 4).

### 4. Next steps (require the owner)

1. Install `v0.8.3` on a clean device and upgrade from `v0.6.0`/`v0.7.0`/`v0.8.0`/`v0.8.1`/`v0.8.2`; record settings survival.
2. Play two full loops on the device; record audio focus, stem sync, haptics and safe-area behaviour.
3. Run `flutter run --profile` and record frame time, process memory and thermals over 30 minutes.
4. Compare side by side with the original Godot build.
5. Confirm ownership/licensing for the art, music and SFX, or replace them with cleared assets.
6. Decide whether Play Store distribution (AAB) is approved; the AAB already builds and measures correctly.

## Phase 8 record

### 1. What was done

- Hardened the release workflow so it revalidates the release candidate, not just builds it:
  - required documentation exists;
  - the original Godot project validates and extracted assets do not drift;
  - no signing material is tracked;
  - generated FRB bindings are current;
  - Rust fmt, Clippy and tests pass;
  - the real Dart–Rust boundary passes;
  - Dart format, analysis and Flutter tests pass.
- Added a monotonic version gate: a release is rejected when its computed Android versionCode is not greater than the latest published release.
- Added a branch gate: the tagged commit must be an ancestor of `main`.
- Added a post-staging `sha256sum -c` check, so the published checksum is verified against the exact APK before upload.
- Extended `tool/verify_apk.sh` to require `libapp.so` for every packaged ABI in release mode, not only `arm64-v8a`.
- Added "Changes since the previous release" to generated release notes.
- Bumped the build to `0.7.0+7000`.
- Documented keystore backup, rotation, compromise response, rollback and the Play/AAB boundary.

### 2. Release pipeline

The pipeline is `.github/workflows/release.yml`, triggered by a `v*` tag or manual dispatch with a tag input.

1. Validate a stable semantic tag and compute `versionCode`.
2. Reject a tag that does not exist or already has a release.
3. Reject a versionCode that is not newer than the latest published release.
4. Check out the tag with full history and require the commit to be on `main`.
5. Require the tag version to equal `app/pubspec.yaml`.
6. Validate documentation, the original project and extracted assets; reject tracked signing material.
7. Set up Java 21, Android SDK 36, NDK, Rust with Android targets, Gradle cache and Flutter.
8. Verify generated FRB bindings are current.
9. Run Rust fmt, Clippy and tests; the real boundary; Dart format, analysis and tests.
10. Load the four signing secrets, validate the PKCS12 keystore and read its certificate fingerprint. No secret is printed.
11. Build the release APK, verify package/label/version/ABIs, verify the signature and compare the certificate fingerprint.
12. Copy the APK, write and verify the SHA-256, generate notes, upload artifacts and publish the GitHub Release.
13. Remove the temporary keystore, CSR and `key.properties` in an `if: always()` step.

### 3. Repository configuration required

Four GitHub Actions secrets are required: `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS` and `ANDROID_KEY_PASSWORD`. They are already configured for the existing release key. Do not create or commit a new key without the owner's decision.

Recommended: protect `main`, require the CI jobs, restrict force pushes and deletions, and optionally put the signing secrets in a protected `release` environment.

### 4. Validation performed

- YAML parse: pass for `ci.yml` and `release.yml`.
- `bash -n tool/verify_apk.sh`: pass.
- `tool/verify_apk.sh release` on the existing `0.6.0` APK: pass with the new all-ABI `libapp.so` check.
- Monotonic arithmetic check with latest `v0.6.0` (code `6000`) and current `0.7.0` (code `7000`): pass.
- `python3 tools/validate_original_project.py`: pass.
- Asset extraction and `git diff --exit-code -- app/assets/game`: no drift.
- Rust: **85 tests** pass; fmt and Clippy pass.
- Flutter: **92 tests** pass with the host boundary; analysis and format clean.
- Boundary: **15 tests** pass.
- Android debug APK: `0.7.0` / `7000`, SHA-256 `ea8650d8deb64b3771433d8c5563b8fca6387d7ac7646cac0aa059d8bf2d4b93`.
- Android release APK: `0.7.0` / `7000`, locally debug-signed, SHA-256 `c6df8922b59263259f91f4ac64f39f12d9a7a74daa1119a61ca358d5e7ff3a73`.
- CI run `50640359798`: pass on commit `dd22ce1`.
- Hardened release run `50641943949`: pass. Published `v0.7.0`, APK SHA-256 `e3152a7b7e86c9d5d4e887a2c3338ce4b2e7dea9631f53bba7a741056e273781`, version `0.7.0` / `7000`, certificate `66e69358486bfae8a395be864d29b48a5f1081ab8bb0c34f013aeae110ecd109`.
- Downloaded `v0.7.0` APK: `sha256sum -c` pass, `apksigner` v2 pass, `aapt` package/label/version and three ABIs pass, three `libapp.so` entries present.
- The release workflow's new documentation, original-project, asset-drift, signing-material, binding-drift, monotonic-version, main-ancestry, checksum and per-ABI gates all passed in CI.

### 5. Known limits

- No physical device or KVM runner is available, so clean-device install, upgrade-over-previous and 30-minute stability tests remain manual.
- The release workflow publishes a universal APK, not an Android App Bundle. Play Store work is out of scope until distribution is approved.
- Asset licensing still blocks public distribution; the repository owner must resolve it.
- The release keystore is owned externally. Losing it prevents in-place updates for sideloaded builds.

## Phase 7 record

### 1. What was done

- Centralised every presentation preference in `AppSettings`: theme, text scale, reduce motion, high contrast, master/music/SFX volume, mute, haptics and touch-control opacity.
- Added a master gain that scales both music and effects. The original Godot project had no volume UI or persistence; this is an additive Android requirement, documented as a new feature rather than original behaviour.
- Added a high-contrast theme option using `ColorScheme.fromSeed(contrastLevel: 1.0)`.
- Added a control-opacity preference for the touch controls, from 45% to 100%; it changes the actual rendered controls, not a decorative label.
- Combined the Android system text scale with the app text scale, and respected the system `disableAnimations` flag in addition to the app reduce-motion preference.
- Added semantic labels and percentage formatters to every settings slider; added live-region labels for HUD warnings (spears, waves, gates) and labels for health, currency, dash charges and cleansing progress.
- Replaced the per-key settings writes with a schema-versioned JSON record in `shared_preferences`:
  - `schema` is stored with every write;
  - legacy per-key values are migrated on first load;
  - corrupt JSON and unsupported schemas throw a typed `FormatException`, which the bootstrap converts into defaults plus a user-visible warning;
  - invalid individual fields fall back to defaults and are clamped;
  - writes are serialised through a queue so rapid slider changes cannot reorder the final value.
- Kept the existing Haptics setting and its dash/hit/hurt mapping.
- Bumped the build to `0.6.0+6000`.
- Updated the home screen copy and all Phase 7 documentation.

### 2. Persistence scope

The original Godot project has no `ConfigFile`, `user://` write, `OS.save`, run save, checkpoint or meta-progression. Phase 7 therefore persists presentation/configuration settings only. There is still no run save, no permanent progression and no saved gameplay state. The settings schema is versioned so a future migration can be explicit.

### 3. Files

```
app/lib/src/core/settings/app_settings.dart          typed model, JSON, clamps
app/lib/src/core/settings/app_settings_controller.dart setters, serialised saves
app/lib/src/core/settings/settings_store.dart        JSON schema, legacy migration, recovery
app/lib/src/features/settings/settings_page.dart     master volume, high contrast, control opacity, semantics
app/lib/src/features/game/game_page.dart             immediate settings listener, control opacity, HUD semantics
app/lib/src/audio/game_audio.dart                    master gain
app/lib/src/app/app_theme.dart                       high-contrast themes
app/lib/src/app/monolith_app.dart                    system text scale, disable-animations, contrast
app/lib/src/features/home/home_page.dart             Phase 7 copy
app/test/app_settings_test.dart                      defaults, JSON, migration, corruption, restart, ordering
app/test/settings_page_test.dart                     new controls, semantics, narrow/wide layouts
app/test/presentation_audio_test.dart                immediate audio/motion/control application
app/test/home_page_test.dart                         app-wide text/motion/contrast application
app/test/game_page_test.dart                         touch-target and dash semantics
```

### 4. Validation performed

```bash
cd rust
cargo fmt --all -- --check
cargo clippy --workspace --all-targets --all-features -- -D warnings
cargo test --workspace --all-features

cd ../app
dart format --output=none --set-exit-if-changed lib test integration_test
flutter analyze
MONOLITH_CORE_LIB="$PWD/../rust/target/release/libmonolith_core.so" flutter test

cd .. && bash tool/test_integration.sh
python3 tools/validate_original_project.py
python3 tools/extract_game_assets.py
git diff --exit-code -- app/assets/game
```

- Rust: `cargo fmt`, Clippy with warnings denied and **85 tests** pass.
- Dart: format and analysis pass; **92 Flutter tests** pass with the real host boundary; 77 pass with 2 skipped without the host library.
- Dart–Rust boundary: **15 tests** pass.
- Original-project validation: `VALIDATION OK`; extracted-asset drift: none.
- Android debug APK: version `0.6.0` / `6000`, SHA-256 `0cc9b26cbb9496470a393939e06532b91e7065b518d9fb8a6b08e5163fdf9fb3`.
- Android release APK: version `0.6.0` / `6000`, locally debug-signed, SHA-256 `e49618ff68683aadd5032c1dd60daa9a59d46a7a6b1250b65d80900220034ac2`. This local APK was a build check only.
- Published `v0.6.0`: release run `50637540717`, commit `82a11a1261c6a2d0a60e47d4c1d1dda96d4e23ec`, APK SHA-256 `3547d491f81c5233e55b2e29936a9ca637f56f08d6c0158767c13ff700f2653a`, signing certificate SHA-256 `66e69358486bfae8a395be864d29b48a5f1081ab8bb0c34f013aeae110ecd109`. Downloaded APK passed `sha256sum -c`, `apksigner` v2 and `aapt` metadata checks; ABIs are `arm64-v8a`, `armeabi-v7a` and `x86_64`.
- CI run `50635721664` passed foundation, Rust, Flutter, bindings, boundary and Android debug jobs on commit `82a11a1`.

### 5. Remaining limitations

- Signed release `v0.6.0` is published: https://github.com/Senior-Toasty/monolith/releases/tag/v0.6.0
- Android runtime acceptance still needs a physical device or KVM runner: audio focus, haptics, immersive mode, back navigation, touch-only play, profile frame time, memory and 30-minute stability.
- Control remapping and gamepad support remain out of scope. The only configurable control preference is opacity.
- Asset licensing still blocks public distribution of the art, music and SFX. Bebas Neue is the only cleared font.
- The original game has no save system and none was added.

## Phase 6 record

Date: 2026-12-20
Phase: 6 — Android UX and platform
Status: Implemented and CI-verified. Rust, Dart, widget, real boundary and Android debug builds pass; CI run `50624372003` is green on commit `5da134a`. Android runtime acceptance is pending.

### 1. What was done in this handoff

- Added `GamePlatform`, a small Dart abstraction for Android game mode, keep-awake and audio-focus events, with `SilentGamePlatform` for tests.
- Added `MainActivity` platform channel `monolith/platform`:
  - requests `AUDIOFOCUS_GAIN` with `USAGE_GAME` and `CONTENT_TYPE_MUSIC`;
  - abandons focus on exit;
  - maps gain, loss, transient loss and duck to Dart events;
  - sets and clears `FLAG_KEEP_SCREEN_ON`.
- Added immersive-sticky system UI on game entry and edge-to-edge restore on exit.
- Added `PopScope` back handling: the first back pauses; a back while paused opens a leave confirmation. The pause overlay also has an explicit Exit game action.
- Added a persisted Haptics setting, enabled by default.
- Added `GameHaptics` using Flutter `HapticFeedback` for dash, sword hit and player hurt only.
- Paused the simulation on audio-focus loss; focus gain deliberately does not auto-resume.
- Added tests for settings persistence, haptic mapping, silent platform safety, audio-focus pause and back-gesture pause/confirmation.
- Bumped the local build to `0.5.0+5000`, built and verified the debug APK.
- Updated `AGENTS.md`, `rulestofollow.md`, `HANDOFF.md`, `PROGRESS.md`, `ROADMAP.md`, `ARCHITECTURE.md`, `README.md`, `docs/TESTING.md` and `docs/CI_CD.md`.

## 2. What exists now

```
app/
  lib/src/platform/game_platform.dart  audio focus, keep-awake and silent test double
  lib/src/platform/game_haptics.dart   haptic cue mapping and silent test double
  lib/src/features/game/game_page.dart immersive UI, back handling, focus pause, haptics
  lib/src/features/settings/settings_page.dart Haptics switch
  lib/src/core/settings/                persisted haptics preference
  android/app/src/main/kotlin/.../MainActivity.kt  Android audio focus and keep-awake
  test/platform_test.dart              haptic mapping and silent platform tests
```

Rust remains authoritative. Phase 6 does not change gameplay rules, `GameSnapshot`, `GameEvent` or the FRB boundary.

## 3. What does not exist yet

- Android runtime evidence for audio focus, immersive mode, haptics, touch-only play or back navigation.
- Controller support and a right-stick aim control. Aim follows movement direction.
- Profile-mode frame time, memory, 30-minute stability and the device matrix.
- Golden HUD snapshots and configurable control scale/opacity.
- Public distribution clearance for the music/SFX. Only Bebas Neue has a bundled licence.
- Run saves or meta-progression. The original has none and none were added.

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
- `cargo test`: **85 passed, 0 failed**.

### Dart and Flutter

```bash
cd app
dart format --output=none --set-exit-if-changed lib test integration_test
flutter analyze
flutter test
```

- `dart format`: pass.
- `flutter analyze`: no issues.
- `flutter test`: **65 passed, 0 failed, 2 skipped** without the host library.
- `flutter test` with `MONOLITH_CORE_LIB`: **80 passed, 0 failed**.
- New coverage: haptic cue mapping, silent platform safety, haptics persistence, audio-focus pause, back-gesture pause/confirmation and keep-awake state.

### Dart–Rust boundary

```bash
bash tool/test_integration.sh
```

- **15 passed** (6 core + 9 gameplay).
- No Rust API change was made in Phase 6.

### Android debug build

```bash
cd app
flutter build apk --debug
cd ..
bash tool/verify_apk.sh debug
```

- Pass.
- Package `com.seniortoasty.monolith`, label `Monolith`, version `0.5.0` / `5000`.
- Size: about 177 MB.
- SHA-256: `c0a8834f2920add8e5f60da7bc98830a88785237788270f47714097fea1d3fb5`.
- Contains `libmonolith_core.so` for `arm64-v8a`, `armeabi-v7a` and `x86_64`.
- The Kotlin platform channel compiles into the APK. This is the native compile check; runtime behaviour is not verified without a device or KVM runner.

### CI

- Phase 5 CI run `50618996428` is green on commit `3b61dca`.
- Phase 6 CI run `50624372003` is green on commit `5da134a`. The existing Android debug job is the native compile gate; no new CI job, permission or secret was required.

## 5. Deliberate decisions and risks

- Native `MethodChannel` was chosen over `audio_session`/`wakelock` dependencies. The native surface is two operations and needs no permission.
- Audio-focus loss, transient loss and duck all pause the simulation. Automatic resume on focus gain was rejected: the project rule is to show pause and require user action.
- Haptics are limited to dash, sword hit and player hurt. Spear landing, gates and purchases do not vibrate; adding them would be invented feedback.
- Keep-awake is cleared on pause, death and exit. Immersive mode is restored to edge-to-edge on exit.
- Back while paused exits the app after confirmation; it does not return to the home route. The game route owns the run, and there is no run save.
- Android runtime acceptance remains manual because this sandbox has no KVM or physical device.
- The Haptics setting is application feedback, not an original Godot setting. It defaults on and persists with the other presentation preferences.

## 6. Exact objectives for Phase 7

Phase 7 is settings, accessibility and persistence. Do not add new gameplay systems or content.

1. Decide and document the final settings scope: master volume, control scale/opacity, input preference and any additional accessibility options.
2. Add schema versioning and corrupt-data recovery to the settings store.
3. Add readable HUD scaling and optional high-contrast prompts without changing Rust rules.
4. Add golden HUD snapshots at 640 × 360 and representative phone sizes.
5. Keep the Haptics, reduce-motion, theme, text-scale, music, effects and mute settings working.
6. Do not add a run save or meta-progression.
7. Keep all Phase 1A–6 tests green and update the documentation set.

Remaining Phase 6 acceptance before Phase 7:
- Run the Android integration test on a physical device or KVM runner.
- Verify audio focus, background/resume, immersive mode, haptics and back navigation.
- Verify touch-only play across aspect ratios and notches.
- Measure profile-mode frame time, memory and 30-minute stability.

## 7. Environment notes

- Flutter 3.50.3 at `/workspace/toolchains/flutter`.
- Rust 1.100.1 at `~/.cargo`.
- FRB codegen at `/workspace/toolchains/frb/flutter_rust_bridge_codegen`.
- Android SDK at `/workspace/toolchains/android-sdk`.
- NDK 28.2.13676358 at `/workspace/toolchains/android-sdk/ndk/28.2.13676358`.
- Java 21 at `/usr/lib/jvm/java-21-openjdk-amd64`.
- Toolchain environment file: `/workspace/toolchains/env.sh`.
- Host C++ toolchain: clang. `flutter_soloud` needs it for host tests and builds.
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

## 8. Published release history

`v0.8.3` is the latest published release (Phase 9 background-modulation QA). Section 2 records its release URL, workflow run, commit, checksums and signature. `v0.8.2` is the previous tile-order QA release, `v0.8.1` is the earlier visual-fidelity QA release and `v0.8.0` is the earlier QA release.

Phase 4 slice, `v0.3.0`:
- Release: https://github.com/Senior-Toasty/monolith/releases/tag/v0.3.0
- Commit: `3deb360b93a6782b8ae01712df214ffa447321cc`
- APK SHA-256: `8a95086175360d378ec4e9b261b1781dfd8992dc8b366afb010039c452d1d35e`.
- Signing certificate SHA-256: `66e69358486bfae8a395be864d29b48a5f1081ab8bb0c34f013aeae110ecd109`.
- CI run `50568628764` is green; release workflow run `50569435929` published the APK.

`v0.2.0` is the Phase 3 slice; `v0.1.0` predates gameplay. No Phase 5 or Phase 6 release exists.

## 9. Handoff checklist

- [x] Android audio focus, keep-awake and focus-change channel implemented.
- [x] Immersive fullscreen and edge-to-edge restore implemented.
- [x] Back gesture pauses; a second back confirms exit.
- [x] Haptics setting persisted; dash/hit/hurt cues implemented.
- [x] Audio-focus loss pauses; focus gain does not auto-resume.
- [x] Rust, Dart, widget and real boundary tests pass.
- [x] Debug APK builds and verifies as `0.5.0` / `5000`.
- [x] Documentation updated.
- [x] CI run `50624372003` is green for commit `5da134a`.
- [ ] Android runtime audio-focus, immersive, haptic and back-navigation checks observed on a device or KVM runner.
- [ ] Touch-only play verified across common aspect ratios and notches.
- [ ] Profile-mode performance and 30-minute stability measured.
- [ ] Phase 6 reviewed and accepted.
