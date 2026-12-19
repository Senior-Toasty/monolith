# PROGRESS — Monolith

Last updated: 2026-12-19
Current phase: Phase 1A complete; signed v0.1.0 GitHub Release published. Phase 1B not started.
Phase 0 content commit: `44a4627ac1f0f47ec3c01a71baf999b12454d2f4`.
Phase 1A content commit: see `git log --oneline` (recorded after the content commit).
Release tag: `v0.1.0` -> `12b5cb3b4189f7d624f37e244af9796fcdd7ab85`.

## Phase status

| Phase | Name | Status |
|---|---|---|
| 0 | Audit and foundation | Complete |
| 1A | Core foundation and Android build | Complete; required CI green; emulator manual |
| 1B | Player vertical slice | Not started |
| 2 | Sword, cleansing and core HUD | Not started |
| 3 | Enemies and hazards | Not started |
| 4 | Sections, waves, shops and progression | Not started |
| 5 | Presentation and audio | Not started |
| 6 | Android UX and platform | Not started |
| 7 | Settings, accessibility and persistence | Not started |
| 8 | Release engineering | In progress — signed GitHub Release v0.1.0 published; Play/AAB and release QA pending |
| 9 | QA and gameplay regression | Not started |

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
- `cargo test`: **19 passed, 0 failed**.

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
- `flutter test`: **40 passed, 0 failed**, including the real host Rust boundary test.

The test suite covers settings serialization and persistence, the core API contract, bootstrap failure handling, startup loading/error/retry, home navigation and responsive layouts, diagnostics self-test/echo/probe, settings UI and persistence failures, and the real generated Rust API.

### Dart–Rust boundary

`tool/test_integration.sh` builds the host Rust library, sets `MONOLITH_CORE_LIB`, and runs `test/rust_boundary_test.dart`. It exercises `coreInfo`, `echo`, `selfTest`, opaque `GameCore` creation, `advance`, `health`, `snapshot`, `reset` and error propagation.

Result: **6 boundary tests passed**.

### Android builds

Debug:

```bash
cd app
flutter build apk --debug
cd ..
bash tool/verify_apk.sh debug
```

Result: **pass**. The APK contains `libmonolith_core.so` and `libflutter.so` for `arm64-v8a`, `armeabi-v7a` and `x86_64`. Package `com.seniortoasty.monolith`, label `Monolith`, version `0.1.0`.

- Size: about 162 MB.
- SHA-256: `a192c8f22f9248cfe3bea021ba7aa956d32babb13068a50ad20d8bc7aa1bfa25`.

Release:

```bash
cd app
flutter build apk --release
cd ..
bash tool/verify_apk.sh release
apksigner verify --verbose app/build/app/outputs/flutter-apk/app-release.apk
```

Result: **pass**. The release APK contains `libapp.so` and `libmonolith_core.so` for the packaged ABIs. It verifies with APK Signature Scheme v2. The local signing configuration was validated with a temporary PKCS12 keystore at versionCode `1000`; the published release below is signed by CI with the repository release keystore, not a debug key.

- Size: about 52.5 MB.
- Published release SHA-256: `a60c2b9e3ceffc50369f4880bb81ecab0e0cd1e06b83e69afcc8747fd15b551f`.
- Published release certificate SHA-256: `66e69358486bfae8a395be864d29b48a5f1081ab8bb0c34f013aeae110ecd109`.

### Bindings

`flutter_rust_bridge_codegen generate` was run twice and the generated files were byte-identical. CI regenerates and fails on drift.

### CI

The required CI run (50541213815) passed on `main`:

- Foundation / original audit: pass.
- Rust format, lint and tests: pass.
- Dart format, analyze and tests: pass.
- FRB generated bindings are current: pass.
- Dart-Rust boundary integration: pass.
- Android debug APK build, verification and artifact upload: pass.
- Android emulator integration (manual): skipped on push; an earlier diagnostic run (50534520833) booted under software CPU emulation but failed at `adb install` with `Broken pipe` because the hosted runner has no `/dev/kvm`.

The configured jobs are:

- Foundation / original audit.
- Rust format, lint and tests.
- Dart format, analyze and tests with the real host Rust library.
- FRB generated bindings are current.
- Dart–Rust boundary integration.
- Android debug APK build, verification and artifact upload.
- Android emulator integration on manual runs only; it is advisory because GitHub-hosted Linux runners have no KVM.
- Signed release on tags (`v*`) and manual dispatch with a tag input.

### Signed GitHub Release

Release `v0.1.0` was built and published from commit `12b5cb3b4189f7d624f37e244af9796fcdd7ab85`:

- Tag-triggered run: **50541221348**, success.
- Manual-dispatch run: **50542335940**, success; it rebuilt and updated the same release.
- Release: https://github.com/Senior-Toasty/monolith/releases/tag/v0.1.0
- APK asset: https://github.com/Senior-Toasty/monolith/releases/download/v0.1.0/Monolith-v0.1.0-release.apk
- Checksum asset: https://github.com/Senior-Toasty/monolith/releases/download/v0.1.0/Monolith-v0.1.0-release.apk.sha256
- Version name: `0.1.0`; version code: `1000`.
- APK SHA-256: `a60c2b9e3ceffc50369f4880bb81ecab0e0cd1e06b83e69afcc8747fd15b551f`.
- Signing certificate SHA-256: `66e69358486bfae8a395be864d29b48a5f1081ab8bb0c34f013aeae110ecd109`.
- The downloaded release asset passes `sha256sum -c`, `apksigner verify --verbose --print-certs`, and reports APK Signature Scheme v2.
- The workflow deletes the temporary keystore, CSR and `key.properties` in an `if: always()` step.

### Android runtime

Not yet observed passing. The sandbox has no KVM. A software-emulated API 30 run in CI booted in about 6.6 minutes, but `adb install` failed with `Broken pipe (32)` before the test could start. The emulator job is therefore manual and advisory. A physical-device run is required before Phase 1B is accepted.

## Known issues / deviations

Original defects and open decisions are tracked in `docs/ORIGINAL_GAME_AUDIT.md` §8 and `ARCHITECTURE.md` §16. Phase 1A-specific items:

1. No gameplay exists. The app is a real foundation shell with diagnostics and settings, not a playable game.
2. Android emulator runtime validation is manual and has not passed; a physical-device run is required before Phase 1B.
3. The launcher icon is still the Flutter default.
4. Asset/music/SFX licensing remains unresolved and blocks a public distribution decision.
5. The debug APK is large because it contains four-ABI debug artifacts; use release builds for distribution.
6. `shared_preferences` stores presentation settings only; there is no run save.
7. The release workflow currently publishes a universal APK, not an Android App Bundle. Play Store work remains.

## Next actions

1. Keep the required CI checks green; run the manual emulator job on a KVM runner or use a physical device.
2. Back up the release keystore and passwords outside the repository; losing them prevents updates.
3. Review Phase 1A and accept it.
4. Start Phase 1B only after acceptance: real player movement and dash in a real original room, with the asset pipeline, renderer and input layer.
5. For the next release, bump the semantic version and push a new `vX.Y.Z` tag; do not move `v0.1.0`.

## Changelog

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
