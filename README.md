# Monolith

Monolith: a 2D action roguelite for Android, built with Flutter (Dart) and Rust.

This repository is a preservation port of the original Godot 3.5 game recovered in `recovered-project.zip`. The original is an isometric sword-and-cleansing action game: three-hit combo, dash, cleansing shrines, one enemy type, shops with four upgrades, layered music, and a looping section flow. It has no save system, no boss, and no ending.

## Status

**Phase 0 — audit and foundation — complete. Phase 1A — core foundation and Android build — complete. Phase 1B — player vertical slice — complete. Phase 2 — sword, combat and cleansing — complete. Phase 3 — enemies and hazards — complete and CI-verified. Phase 4 — sections, waves, shops and progression — complete, CI-verified and published as signed release `v0.3.0`. Phase 5 — presentation and audio — complete and CI-verified. Phase 6 — Android UX and platform — implemented and CI-verified; device acceptance pending. Phase 7 — settings, accessibility and persistence — complete, CI-verified and published as signed release `v0.6.0`. Phase 8 — release engineering — complete, CI-verified and published as signed release `v0.7.0`. Phase 9 — QA and gameplay regression — automated acceptance complete; signed `v0.8.3` QA release is pending release CI (`v0.8.2` is the previous QA release; `v0.8.1` and `v0.8.0` are earlier QA releases). Clean-device, profile-mode performance and side-by-side acceptance remain blocked by the absence of a physical device or KVM runner, and art/music/SFX licensing remains an owner decision. Phase 9 is the final phase. `v0.2.0` contains the Phase 3 slice; `v0.1.0` predates gameplay.**

The repository now contains a real Flutter application, a real Rust `monolith_core`, generated `flutter_rust_bridge` bindings, a playable intro-chamber slice, real tests, debug/release APK build paths, and GitHub Actions CI/release workflows. The slice has original player movement, dash, dash pickups, camera follow, pause, sword pickup, a three-hit combo, Mumford AI, beam telegraphs, three vertical spears, fall damage and awaken, cleansing shrines, coins, health/damage, the health/dash/currency HUD, game over and touch/keyboard controls. Phase 4 adds the six original sections, wave spawners, shops with four upgrades, next-level gates, section transitions and run-persistent progression. Phase 5 adds seven-stem music, four original SFX, per-section mutes, music/effects volume settings, lighting, section particles, slash light, background placement, a section fade and Bebas Neue. Phase 6 adds immersive fullscreen, keep-awake, back-gesture pause/exit confirmation, Android audio focus and dash/hit/hurt haptics behind a setting. Phase 7 adds master/music/effects volume, mute, theme, text scale, reduce motion, high contrast, haptics and touch-control opacity, with schema-versioned JSON persistence, legacy migration and corrupt-data recovery. Phase 8 hardens the release pipeline with preflight validation, monotonic version and main-ancestry gates, checksum verification and per-ABI AOT checks. Phase 9 adds five scripted real-core replays, a 30-minute host soak with memory and tick-cost measurements, per-ABI release artifacts, and visual-fidelity fixes for background modulation, background anchoring and tile draw order. Controller support, run saves and Android runtime acceptance remain.

## Documentation

Read in this order:

1. [`AGENTS.md`](AGENTS.md) — repository memory and instructions for future coding agents.
2. [`rulestofollow.md`](rulestofollow.md) — non-negotiable engineering rules.
3. [`ARCHITECTURE.md`](ARCHITECTURE.md) — target Flutter + Rust architecture and Dart–Rust boundary.
4. [`ROADMAP.md`](ROADMAP.md) — phases, scope, tests and acceptance criteria.
5. [`PROGRESS.md`](PROGRESS.md) — current status and validation results.
6. [`HANDOFF.md`](HANDOFF.md) — what exists, what does not, and what to do next.
7. [`docs/ORIGINAL_GAME_AUDIT.md`](docs/ORIGINAL_GAME_AUDIT.md) — complete original-game inventory and evidence.
8. [`docs/TESTING.md`](docs/TESTING.md) — test layers and requirements.
9. [`docs/CI_CD.md`](docs/CI_CD.md) — workflows, signing secrets and repository configuration.
10. [`docs/QA_REPORT.md`](docs/QA_REPORT.md) — Phase 9 findings, device checklist and acceptance tracking.

## Repository layout

```
recovered-project.zip   canonical original Godot project (read-only)
original-godot/         extracted, byte-for-byte reference copy (read-only)
app/                    Flutter application and playable intro chamber
rust/                   Rust workspace with monolith_core
tool/                   boundary integration and APK verification scripts
docs/                   audit, testing, CI/CD
tools/                  validation and migration tooling
.github/workflows/      GitHub Actions CI/CD
```

## Original project

- Godot 3.5.0, recovered with GDRE Tools v2.7.4.
- 619 files: 54 scripts, 38 scenes, 246 PNGs, 14 MP3s, 3 fonts.
- Canonical ZIP SHA-256: `3dd32ff55579aa0d9c38ed6842ef7a320e9be920926dd0c3206dea79bea785d5`.

Validate the archive and extraction:

```bash
python3 tools/validate_original_project.py
```

## Build and test

Local toolchain pins: Flutter 3.50.3, Rust 1.100.1, Java 21, Android SDK 36 and NDK 28.2.13676358.

```bash
# Rust
cd rust
cargo fmt --all -- --check
cargo clippy --workspace --all-targets --all-features -- -D warnings
cargo test --workspace --all-features

# Flutter
cd ../app
flutter pub get
dart format --output=none --set-exit-if-changed lib test integration_test
flutter analyze
MONOLITH_CORE_LIB="$PWD/../rust/target/release/libmonolith_core.so" flutter test

# Real Dart-Rust boundary and scripted replays
cd .. && bash tool/test_integration.sh

# Full local QA sequence
bash tool/qa_regression.sh full

# Android
cd app
flutter build apk --debug
flutter build apk --release
flutter build apk --release --split-per-abi
cd ..
bash tool/verify_apk.sh debug
bash tool/verify_apk.sh release
bash tool/verify_apk.sh release-split app/build/app/outputs/flutter-apk/app-arm64-v8a-release.apk arm64-v8a
```

CI runs the same checks, plus binding-drift detection and the Android debug APK artifact. The Android emulator native-core test is manual and advisory because hosted runners lack KVM. Release signing uses four GitHub Actions secrets; see `docs/CI_CD.md`. The keystore and passwords are not in the repository.

Signed release: [`v0.8.3`](https://github.com/Senior-Toasty/monolith/releases/tag/v0.8.3) (Phase 9 background-modulation QA build, pending release CI). [`v0.8.2`](https://github.com/Senior-Toasty/monolith/releases/tag/v0.8.2) is the previous tile-order QA build; [`v0.8.1`](https://github.com/Senior-Toasty/monolith/releases/tag/v0.8.1) is the visual-fidelity QA build; [`v0.8.0`](https://github.com/Senior-Toasty/monolith/releases/tag/v0.8.0) is the earlier QA release. [`v0.7.0`](https://github.com/Senior-Toasty/monolith/releases/tag/v0.7.0) is the Phase 8 build. [`v0.6.0`](https://github.com/Senior-Toasty/monolith/releases/tag/v0.6.0) is the Phase 7 build. [`v0.3.0`](https://github.com/Senior-Toasty/monolith/releases/tag/v0.3.0) is the Phase 4 gameplay slice; [`v0.2.0`](https://github.com/Senior-Toasty/monolith/releases/tag/v0.2.0) is the Phase 3 slice; `v0.1.0` predates gameplay.

## Licensing

The recovered project contains no license or attribution file. The art, music and sound effects must not be redistributed publicly until ownership/licensing is confirmed. The only font cleared for use is Bebas Neue (SIL Open Font License 1.1); `Pixeled.ttf` (non-commercial) and `Retro Gaming.ttf` (all rights reserved) are unused and must not be shipped.

## Current limitations

- The playable slice has movement, dash, pickups, camera, pause, sword pickup, a three-hit combo, Mumford AI, beam telegraphs, three vertical spears, fall damage/awaken, cleansing, coins, health/damage, HUD, game over, the six-section chain, wave spawners, shops, gates, layered music, four original SFX, lighting, particles and a section fade. It has dash/hit/hurt haptics, Android audio focus, immersive mode, back-gesture pause and persistent presentation/accessibility settings. It has no controller support, right-stick aim, golden HUD snapshots or run saves.
- Android runtime validation is manual and has not passed; this sandbox has no KVM or physical device. A physical device or KVM runner is required before device acceptance.
- The launcher icon is still the Flutter default.
- `v0.8.3` is the pending Phase 9 background-modulation QA release; `v0.8.2` is the previous tile-order QA release; `v0.8.1` is the visual-fidelity QA release; `v0.8.0` is the earlier Phase 9 QA release; `v0.7.0` is the Phase 8 build; `v0.6.0` is the Phase 7 build; `v0.3.0` is the Phase 4 gameplay slice; `v0.2.0` is the Phase 3 slice; `v0.1.0` predates gameplay.
- Phase 9 automated regression is green: 88 Rust tests, 103 Flutter tests and 20 boundary/replay tests. The 30-minute host soak passes at 4.279 µs per tick with +20 KB resident memory. Clean-device install/update, device audio/performance and the side-by-side comparison remain open.
- The release publishes a universal APK (68.7 MB) plus per-ABI APKs (22.8–27.9 MB) and combined checksums. The Android App Bundle builds and measures at 13.4 MB per-device download but is not published because GitHub Releases is a sideload channel; see `docs/QA_REPORT.md` section 4.
- The original game has known defects (coin leak, health-upgrade mismatch, unreachable intro gate, no restart, no ending). These are documented in the audit and require decisions before implementation.
