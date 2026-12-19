# HANDOFF — Monolith Phase 1A and signed release

Date: 2026-12-19
Phase: 1A — Core foundation and Android build
Status: Complete; required CI checks pass and signed release `v0.1.0` is published. Android emulator runtime verification is manual and pending. Phase 1B has not started.

## 1. What was done

- Reviewed the repository documentation, Phase 0 audit, architecture, roadmap, testing and CI design.
- Installed and pinned the toolchain:
  - Flutter 3.50.3 / Dart 3.14.3.
  - Rust / Cargo 1.100.1.
  - Java 21.
  - Android SDK build-tools 36.0.0, platforms 34/35/36.
  - Android NDK 28.2.13676358.
  - `flutter_rust_bridge` / codegen 2.13.0.
- Created the Flutter application in `app/` with:
  - Startup gate, native-load failure screen, retry and copy-details.
  - Responsive home page with real Rust core status.
  - Diagnostics page with a real 600-tick self-test, boundary echo and fixed-step probe.
  - Settings page with theme, text scale and reduce motion, persisted through `shared_preferences`.
- Created the Rust workspace in `rust/` with `monolith_core`:
  - Fixed 60 Hz clock with clamped frame deltas, tick accounting and snapshots.
  - Stable `CoreError` codes and actionable messages.
  - Opaque `GameCore` with `advance`, `health`, `snapshot` and `reset`.
  - Free functions `core_info`, `echo` and `self_test`.
  - 19 unit tests.
- Integrated FRB 2.13.0, committed generated bindings and added a Dart-side API contract.
- Added real tests:
  - Dart settings, contract, bootstrap and widget tests.
  - Host Rust boundary test (`test/rust_boundary_test.dart`).
  - Android native-core integration test (`integration_test/android_boundary_test.dart`).
- Added tooling:
  - `tool/test_integration.sh` builds the host Rust library and runs the real boundary test.
  - `tool/verify_apk.sh` checks ABIs, native libraries, package, label and version.
- Built and verified debug and release APKs locally.
- Added CI and release workflows with pinned versions and signing-secret handling.
- Repaired the release workflow:
  - Manual dispatch now requires a `tag` input and checks out that tag.
  - Tag and `pubspec.yaml` versions are checked, and release `versionCode` is derived from the semantic tag.
  - PKCS12 signing is enforced; the keystore, alias and key password are validated with `keytool`.
  - The APK signer certificate is compared with the keystore certificate.
  - The APK and SHA-256 checksum are published as named GitHub Release assets.
- Published signed release `v0.1.0` from commit `12b5cb3b4189f7d624f37e244af9796fcdd7ab85`.
- Updated the six required documents and the testing/CI docs.

## 2. What exists now

```
app/                                  Flutter application shell
  lib/main.dart                       startup gate and global error handling
  lib/src/app/                        theme, routes, MaterialApp, bootstrap
  lib/src/core/settings/              settings model, persistence, controller
  lib/src/features/home/              real core status and navigation
  lib/src/features/diagnostics/       self-test, echo, fixed-step probe
  lib/src/features/settings/          theme, text scale, reduce motion
  lib/src/game/                       GameCoreService boundary and contract
  lib/src/rust/                       FRB-generated bindings (do not edit)
  test/                               Dart unit, widget and real boundary tests
  integration_test/                   Android native-core integration test
rust/
  Cargo.toml                          workspace
  monolith_core/src/api/core.rs       CoreInfo, GameCore, self_test, echo
  monolith_core/src/error.rs          stable CoreError codes
  monolith_core/src/sim/clock.rs      fixed-step clock and snapshots
  monolith_core/src/frb_generated.rs  generated bridge (do not edit)
tool/
  test_integration.sh                 host Rust library + Dart boundary test
  verify_apk.sh                       APK ABI, package, label and version checks
.github/workflows/ci.yml              CI
.github/workflows/release.yml         signed release
.flutter-version                      Flutter 3.50.3
rust-toolchain.toml                   Rust 1.100.1
```

## 3. What does not exist

- No player, sword, enemies, waves, sections, shops, renderer, audio or touch controls.
- No game page, title screen or pause overlay.
- No asset atlas/manifest or section JSON.
- No passing Android emulator run. The hosted runner has no KVM; software emulation booted but `adb install` failed with `Broken pipe`.
- The required Phase 1A CI run passed (run 50541213815). The emulator job is now manual and advisory; an earlier diagnostic run booted under software emulation but failed at `adb install`.
- Release signing is configured in GitHub Actions, and signed release `v0.1.0` is published. The keystore and passwords are not in the repository.
- No custom launcher icon; the Flutter default remains.

Do not describe any of these as working.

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
- `cargo test`: 19 passed, 0 failed.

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
- `flutter test`: 40 passed, 0 failed, including the real host Rust boundary.

### Boundary

```bash
bash tool/test_integration.sh
```

- 6 boundary tests passed against the real host Rust library.

### Android

```bash
cd app && flutter build apk --debug
cd .. && bash tool/verify_apk.sh debug
cd app && flutter build apk --release
cd .. && bash tool/verify_apk.sh release
```

- Debug APK: built, verified; about 162 MB; SHA-256 `a192c8f22f9248cfe3bea021ba7aa956d32babb13068a50ad20d8bc7aa1bfa25`.
- Local release APK: built with a temporary PKCS12 test keystore at versionCode `1000`; APK Signature Scheme v2; about 52.5 MB. This validated the signing configuration but is not the published artifact.
- Published release APK: signed by CI with the repository release keystore; APK Signature Scheme v2; about 52.5 MB; SHA-256 `a60c2b9e3ceffc50369f4880bb81ecab0e0cd1e06b83e69afcc8747fd15b551f`; certificate SHA-256 `66e69358486bfae8a395be864d29b48a5f1081ab8bb0c34f013aeae110ecd109`.

### Bindings

`flutter_rust_bridge_codegen generate` produced byte-identical files on a second run. CI regenerates and fails on drift.

## 5. Open questions / blockers

Blocking a public release:
- Asset/music/SFX licensing. The repository has no license. Bebas Neue is OFL; Pixeled is non-commercial; Retro Gaming is all rights reserved (both unused). Confirm rights for the art, music and SFX.

Before distribution:
- Back up the release keystore and passwords outside the repository; losing them prevents Play Store updates.
- Decide the launcher icon and whether distribution is Google Play or sideload. The current release asset is a universal APK, not an AAB.
- Confirm the art, music and SFX rights before a public release.
- Run the manual emulator job on a KVM runner or run the integration test on a physical device.

Before Phase 1B:
- Accept Phase 1A.
- Decide touch aim policy, controller priority and whether to fix or preserve the original defects listed in `docs/ORIGINAL_GAME_AUDIT.md` §8.
- Confirm the asset extraction approach preserves frame order and does not modify source assets.

## 6. Exact objectives for Phase 1B

Phase 1B is the player vertical slice. It starts only after Phase 1A acceptance.

1. Create the game page and pause overlay in the Flutter shell.
2. Implement the Rust player simulation: position, velocity, facing, dash state, movement acceleration/friction and halved vertical input.
3. Implement the Rust camera state: follow, zoom and shake offset.
4. Add the real `GameHandle.tick(InputFrame) -> RenderSnapshot` boundary, replacing the Phase 1A diagnostic-only surface as the gameplay entry point.
5. Build the asset pipeline:
   - Extract player animations from `main_player.tscn` preserving frame order.
   - Extract one real room into JSON.
   - Copy original tile and player art without modifying sources.
6. Implement the custom Canvas renderer: isometric transform, Y-sort, sprite animation and pixel filtering.
7. Implement input:
   - Touch joystick and dash button.
   - Keyboard/mouse for development.
   - One `InputFrame` for both.
8. Extend `tool/test_integration.sh` to run 600 scripted ticks and assert movement and dash.
9. Add Android smoke coverage: launch, move, dash, pause and resume on an emulator and a physical device.
10. Measure profile-mode performance and update `PROGRESS.md` / `HANDOFF.md` with actual numbers.

## 7. Environment notes

Phase 1A sandbox:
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
bash tool/test_integration.sh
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

- [x] Repository docs reviewed.
- [x] Flutter shell created.
- [x] Rust core created.
- [x] FRB integrated and bindings committed.
- [x] Real boundary test added and passed.
- [x] Dart/widget tests added and passed.
- [x] Debug APK built and verified.
- [x] Release APK built and verified locally with a temporary PKCS12 test keystore.
- [x] CI and release workflows updated.
- [x] Release signing secrets configured in GitHub Actions.
- [x] Signed `v0.1.0` release published with APK and SHA-256 checksum.
- [x] Six required documents and testing/CI docs updated.
- [x] First Phase 1A CI run observed; required jobs pass.
- [ ] Android emulator integration observed (manual, needs KVM or a physical device).
- [ ] Phase 1A accepted by the user.
- [ ] Phase 1B started.
