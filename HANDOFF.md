# HANDOFF — Monolith Phase 6

Date: 2026-12-20
Phase: 6 — Android UX and platform
Status: Implemented and CI-verified. Rust, Dart, widget, real boundary and Android debug builds pass; CI run `50624372003` is green on commit `5da134a`. Android runtime acceptance is pending.

## 1. What was done in this handoff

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
- A Phase 5 or Phase 6 release. `v0.3.0` remains the latest published release.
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

## 8. Published release

`v0.3.0` remains the latest published release (Phase 4):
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
