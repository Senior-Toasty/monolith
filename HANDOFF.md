# HANDOFF — Monolith Phase 5

Date: 2026-12-20
Phase: 5 — Presentation and audio
Status: Implemented and CI-verified. Rust, Dart, widget and real Dart–Rust boundary tests pass. A debug APK builds and verifies. Android runtime acceptance is pending.

## 1. What was done in this handoff

- Re-read the original `test_level.tscn`, section scenes, lighting nodes, level particles, slash light, audio buses, stream players and font nodes.
- Extended `tools/extract_game_assets.py` to emit `audio.json`, `presentation.json`, the seven music stems, the four original SFX, four lighting textures, Bebas Neue and its OFL licence, without modifying `original-godot/`.
- Added `flutter_soloud` 5.6.1 behind a `GameAudio` interface with a silent test implementation and a real SoLoud implementation.
- Loaded the seven stems once, started them together with looping enabled, and applied the original per-section mute patterns and default mute states.
- Added `GameEvent` consumption for the four original SFX: `unsheath`, `woosh`, `sword_hit_3` and `monolith done`. No coin, dash, damage, gate, shop or UI sounds were invented.
- Added music/effects volume sliders and a mute switch to settings, persisted with the existing `shared_preferences` store.
- Added the original sky light, section lights, slash light, section particles, screen-space background gradient and a 0.35 s section fade.
- Applied Bebas Neue to the title, app bar and game title and bundled its OFL licence.
- Fixed the Dart core contract to accept API version 2 and corrected the stale boundary expectation.
- Added `presentation_audio_test.dart`; extended CI foundation validation for audio, presentation, lighting, font and licence files.
- Updated `AGENTS.md`, `rulestofollow.md`, `HANDOFF.md`, `PROGRESS.md`, `ROADMAP.md`, `ARCHITECTURE.md`, `docs/TESTING.md` and `docs/CI_CD.md`.

## 2. What exists now

```
app/
  assets/game/audio.json              seven stems, four SFX, volume/pitch/loop data, provenance
  assets/game/audio/stems/            seven original music stems
  assets/game/audio/sfx/              four original SFX
  assets/game/presentation.json       sky light, slash light, section lights, particles, background
  assets/game/lighting/               sky_light, lantern_light, room_light, light_ray
  assets/game/fonts/BebasNeue-Regular.ttf
  assets/licenses/BebasNeue-OFL.txt
  lib/src/audio/game_audio.dart       GameAudio, SilentGameAudio, MonolithAudio
  lib/src/game/audio_assets.dart      audio stem/SFX manifest model
  lib/src/game/presentation_assets.dart presentation manifest model and image loading
  lib/src/game/game_view.dart         background, lights, particles, slash light, fade
  lib/src/features/game/game_page.dart audio lifecycle, event-to-SFX, pause/resume
  lib/src/features/settings/settings_page.dart music/effects sliders and mute
  lib/src/app/app_theme.dart          Bebas Neue title style
  lib/src/rust/                       regenerated FRB bindings (do not edit)
rust/
  monolith_core/src/api/core.rs       GameEventKind/GameEvent, API version 2
tools/
  extract_game_assets.py              audio/presentation/font/licence extraction
```

The Rust core remains authoritative. Audio is driven by snapshot events and section mute data; Dart never decides damage, cleansing, purchases or section flow.

## 3. What does not exist yet

- Android runtime evidence for audio, lighting, particles or performance.
- Haptics, controller support, immersive-mode polish and audio-focus handling (Phase 6).
- A master volume control. The original has no master bus; music and effects are independent.
- A published Phase 5 release. The local version is `0.4.0+4000`.
- Public distribution clearance for the music/SFX. Only Bebas Neue has a bundled licence.
- A side-by-side visual/audio comparison with the original Godot build.
- Run saves or meta-progression. The original has none and none were added.

## 4. Validation performed

### Original project and assets

```bash
python3 tools/validate_original_project.py
python3 tools/extract_game_assets.py
git diff --exit-code -- app/assets/game
```

- Original ZIP and extraction: pass, 619 files verified.
- Asset extraction: pass; `original-godot/` was not modified.
- The extractor now regenerates `sections.json` with per-section light data, plus `audio.json` and `presentation.json`.
- `audio.json`: 7 stems, 4 SFX; every referenced file exists. Section mutes come from `sections.json`.
- `presentation.json`: sky light, slash light, 6 sections, every section has particles.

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
- `flutter test`: **59 passed, 0 failed, 2 skipped** (the two skips require `MONOLITH_CORE_LIB`).
- New coverage: audio manifest stems/cues/files, decibel conversion, section mute mapping, stem pause/resume, music/effects volume and mute persistence, presentation lights/particles/slash, background placement data and the settings audio controls.

### Dart–Rust boundary

```bash
bash tool/test_integration.sh
```

- **15 passed** (6 core + 9 gameplay).
- Includes the real section load/transition, shop purchase, Mumford telegraphs/spears, fall damage and death.
- The core contract now accepts API version 2; the stale expectation that failed locally was fixed.

### Android debug build

```bash
cd app
flutter build apk --debug
cd ..
bash tool/verify_apk.sh debug
```

- Pass.
- Package `com.seniortoasty.monolith`, label `Monolith`, version `0.4.0` / `4000`.
- Size: about 205 MB.
- SHA-256: `8606c0c36aefae51ae2cf681e4e7e213998dcf5e2d5bb54405842377ad96d3cb`.
- Contains `libmonolith_core.so` for `arm64-v8a`, `armeabi-v7a` and `x86_64`.
- Contains the audio, presentation, lighting, font and licence assets.

A local release build was not rebuilt in this phase; CI signing and release publication remain Phase 8 work.

## 5. Deliberate deviations and risks

- Lighting uses additive Flutter drawing over the world, not Godot `Light2D` blend modes. This is an approximation and needs a side-by-side check.
- Particles are deterministic points derived from the original emission box, direction, speed, lifetime and gradient. They are not a GPU particle system; `hall_section_2` has 2000.
- The background gradient is drawn in screen space with the original position and scale, mapped to a centred 640 × 360 design box. Ultra-wide aspect handling needs a device check.
- The section fade is a 0.35 s dark overlay derived from the Rust transition timer. The original mood colour tween is not reproduced; colours apply on section entry.
- SoLoud applies stem volume changes without an explicit 10–20 ms ramp. Clicks have not been observed or ruled out on a device.
- Stem synchronization is implemented by starting all stems together. It has not been verified over a full loop on Android.
- The four bundled SFX are the only ones with evidence in the original. Silent events remain silent.
- Audio focus and headphone changes rely on SoLoud defaults; explicit focus handling is Phase 6.
- Music/SFX licensing is unresolved. Do not publish a public build until provenance is cleared.
- Android runtime acceptance remains manual because this sandbox has no KVM or physical device.

## 6. Exact objectives for Phase 6

Phase 6 is Android UX and platform. Do not add new gameplay systems or content.

1. Implement immersive fullscreen, screen-awake behaviour and a back-gesture pause path.
2. Add haptics for damage, spear landing, gate payment, purchases and sword hits, behind a setting.
3. Implement explicit Android audio focus, duck/pause on loss and resume policy.
4. Verify and, if needed, fix stem sync, loop gaps and section mute transitions on a device.
5. Add a physical-device or KVM acceptance run for audio, lighting and 2000-particle sections.
6. Measure profile-mode frame time, memory and APK size; optimise only with evidence.
7. Keep Rust authoritative and all Phase 1A–5 tests green.
8. Update `PROGRESS.md`, `HANDOFF.md`, `ROADMAP.md`, `ARCHITECTURE.md`, `docs/TESTING.md` and `docs/CI_CD.md`.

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

`v0.2.0` is the Phase 3 slice; `v0.1.0` predates gameplay. No Phase 5 release exists.

## 9. Handoff checklist

- [x] Original lighting, particle, background, audio and font data inspected.
- [x] Audio and presentation manifests and assets extracted reproducibly.
- [x] Seven stems, four SFX, per-section mutes and volume controls implemented.
- [x] Lighting, particles, slash light, background and section fade implemented.
- [x] Bebas Neue applied and its licence bundled.
- [x] Core API contract updated to version 2.
- [x] Rust, Dart, widget and real boundary tests pass.
- [x] Debug APK builds and verifies.
- [x] Documentation updated.
- [x] CI run `50618996428` is green for the Phase 5 commit.
- [ ] Android runtime audio/visual test observed on a physical device or KVM runner.
- [ ] Stem sync, audio focus and background/resume verified on a device.
- [ ] Profile-mode performance measured on a mid-range device.
- [ ] Phase 5 reviewed and accepted.
- [x] Phase 5 committed and pushed to `main` as `3b61dca`.
