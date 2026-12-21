# Monolith — CI/CD

Status: Phase 9 automated acceptance is complete; signed `v0.8.3` background-modulation QA release is published and verified; `v0.8.2` is the previous QA release. Clean-device and licensing acceptance remain blocked. GitHub Actions is the project's compilation and CI/CD system. Local builds are optional; CI is authoritative. Phase 4 CI run `50568628764` passed every required job, and release run `50569435929` published `v0.3.0`. Phase 5 CI run `50618996428`, Phase 6 CI run `50624372003`, Phase 7 CI run `50635721664` and Phase 8 CI run `50640359798` passed every required job. Release run `50637540717` published `v0.6.0`; release run `50641943949` published `v0.7.0`. The Phase 9 release runs and the `v0.8.3`, `v0.8.2` and `v0.8.1` assets are recorded below.

Workflows:
- `.github/workflows/ci.yml` — validation, Rust, Flutter, binding drift, real boundary integration, Android debug APK and Android emulator integration.
- `.github/workflows/release.yml` — signed universal and per-ABI release APKs, signature verification, checksums and GitHub Release.

The Phase 1A CI run (50541213815) passed every required job, and the release runs (50541221348, 50542335940) published `v0.1.0`. Phase 2 and Phase 3 add asset validation, combat and enemy/hazard boundary tests. Phase 4 adds section/gate/shop asset validation, section/wave/shop Rust tests, Flutter section/shop tests and real boundary coverage for a section transition and a shop purchase. Phase 5 adds audio/presentation asset validation, audio/presentation Dart tests and a host clang install for `flutter_soloud`. Phase 6 adds the Kotlin `MainActivity` platform channel, compiled by the existing Android debug job; no new permissions, dependencies or secrets are required. Phase 6 CI run `50624372003` passed every required job on commit `5da134a`. Phase 7 adds settings persistence and accessibility tests; the same jobs cover them. Release run `50637540717` published `v0.6.0` with a verified signature and checksum. The manual emulator job is skipped on push and is advisory.

## 1. CI workflow (`ci.yml`)

### Triggers
- `push` to `main`
- `pull_request` targeting `main`
- `workflow_dispatch`

### Permissions
- `contents: read` (least privilege)

### Concurrency
- Group per workflow/ref; cancel in-progress runs for the same ref.

### Pinned environment

| Item | Value |
|---|---|
| Flutter | 3.50.3 stable |
| Dart | 3.14.3 (bundled) |
| Rust | 1.100.1 |
| FRB / codegen | 2.13.0 |
| Java | Temurin 21 |
| Android SDK | platforms 36; build-tools 36.0.0 |
| Android NDK | 28.2.13676358 |
| Rust Android targets | `aarch64-linux-android`, `armv7-linux-androideabi`, `x86_64-linux-android`, `i686-linux-android` |

The pins live in `.flutter-version`, `rust-toolchain.toml`, `app/pubspec.yaml`, `rust/monolith_core/Cargo.toml` and the workflow `env` block. The `foundation` job fails if `.flutter-version` or `rust-toolchain.toml` disagrees with the workflow pins.

### Jobs

#### `foundation`
Runs on every push/PR.
1. Checkout.
2. Set up Python 3.12.
3. Verify the six required documents plus `docs/ORIGINAL_GAME_AUDIT.md`, `docs/TESTING.md` and `docs/CI_CD.md` exist and are non-empty.
4. Verify `.flutter-version` and `rust-toolchain.toml` match the workflow pins.
5. Run `python3 tools/validate_original_project.py`:
   - ZIP SHA-256 and entry count.
   - `original-godot/` byte-for-byte extraction check.
   - `project.godot` main scene/autoload/global class paths.
   - Every `res://` reference in scenes, resources and scripts.
   - Required documentation.
6. Rerun `python3 tools/extract_game_assets.py` and fail on `git diff --exit-code -- app/assets/game` drift. Verify the Phase 2 combat manifests, the Phase 3 Mumford/beam/spear assets and the Phase 4 section/gate/shop assets.
7. Validate `sections.json`: six-section order, non-empty tiles, seven audio mutes, valid next indices, intro gate cost 1, intro sword and two dash pickups, hall wave/shop data and the Mumford template health.
8. Validate Phase 5 assets: `audio.json` has seven stems and four SFX whose files exist; `presentation.json` has a sky light, slash light, six sections and particles for every section; the lighting textures, Bebas Neue and its OFL licence exist.
9. Fail if signing material is tracked (`key.properties`, `*.jks`, `*.keystore`, `*.p12`, `*.pem`, `*.key`).

#### `rust`
Runs after `foundation`.
1. Checkout.
2. Install Rust 1.100.1 with `rustfmt` and `clippy`.
3. Cache Cargo with `Swatinem/rust-cache` (`workspaces: rust`).
4. `cargo fmt --all -- --check`
5. `cargo clippy --workspace --all-targets --all-features -- -D warnings`
6. `cargo test --workspace --all-features`

#### `flutter`
Runs after `foundation`.
1. Checkout.
2. Set up Rust 1.100.1 and cache Cargo.
3. Set up Flutter 3.50.3 with cache.
4. Build the host Rust library in release mode.
5. Install `clang`; `flutter_soloud` builds a native host library for tests.
6. `flutter pub get`
7. `dart format --output=none --set-exit-if-changed lib test integration_test`
8. `flutter analyze`
9. `flutter test --coverage` with `MONOLITH_CORE_LIB` pointing at the host library, so the real boundary test runs.
10. Upload `app/coverage/lcov.info` as `coverage-<sha>` (14-day retention).

#### `bindings`
Runs after `rust` and `flutter`.
1. Checkout.
2. Set up Rust and Flutter.
3. Cache `~/.cargo/bin/flutter_rust_bridge_codegen` keyed by FRB version and OS.
4. Install `flutter_rust_bridge_codegen 2.13.0` if the cache missed.
5. `flutter pub get`
6. `flutter_rust_bridge_codegen generate`
7. `git diff --exit-code -- app/lib/src/rust rust/monolith_core/src/frb_generated.rs`
8. Fail if generated code drifted.

#### `integration`
Runs after `rust` and `flutter`.
1. Checkout.
2. Set up Rust and Flutter.
3. Run `bash tool/test_integration.sh`:
   - Builds the host Rust library.
   - Sets `MONOLITH_CORE_LIB`.
   - Runs `test/rust_boundary_test.dart` and `test/gameplay_boundary_test.dart` against the real generated API.
4. Fails if the library cannot be loaded, the contract mismatches or a boundary test fails.

#### `android-debug`
Runs after `flutter`.
1. Checkout.
2. Set up Java 21 (Temurin).
3. Set up the Android SDK.
4. Install `platforms;android-36`, `build-tools;36.0.0` and `ndk;28.2.13676358`.
5. Set up Rust 1.100.1 with all four Android targets.
6. Cache Cargo and Gradle.
7. Set up Flutter 3.50.3.
8. `flutter pub get`
9. `flutter build apk --debug`
10. Run `bash tool/verify_apk.sh debug`:
    - `libmonolith_core.so` and `libflutter.so` for `arm64-v8a`, `armeabi-v7a` and `x86_64`.
    - Package `com.seniortoasty.monolith`.
    - Label `Monolith`.
    - Version matches `app/pubspec.yaml`.
11. Upload `app/build/app/outputs/flutter-apk/app-debug.apk` as `monolith-debug-apk-<sha>` (14-day retention, fail if missing).

The Android build is the proof that the Rust/NDK/Cargokit/FRB integration works.

#### `android-runtime` (manual, advisory)
Runs only on `workflow_dispatch`, after `android-debug`, with `continue-on-error: true`.
1. Set up Java 21, Android SDK/NDK, Rust Android targets, Gradle cache and Flutter.
2. Start a Pixel 6 API 30 x86_64 emulator with `ReactiveCircus/android-emulator-runner@v2`.
3. Force `ANDROID_I_WANT_MY_TCG=yes` and `-accel off`, because GitHub-hosted Linux runners do not expose `/dev/kvm`.
4. Run `flutter test integration_test/android_boundary_test.dart`.
5. The test loads the packaged `libmonolith_core.so`, initializes the app, verifies the home page shows real Rust core status and fails on the startup error screen.

Observed: software emulation boots in about 6.6 minutes, but `adb install` failed with `Broken pipe (32)` before the test started. The job is therefore advisory. Run it on a KVM-enabled runner or use a physical device. A physical-device smoke test is required before Phase 2 is accepted.

## 2. Release workflow (`release.yml`)

### Triggers
- `push` of tags matching `v*`
- `workflow_dispatch` with a required `tag` input naming an existing tag, such as `v0.2.0`, and an optional `prerelease` boolean

### Permissions
- `contents: write` (needed to create the GitHub Release)

### Jobs

#### `release`
1. Validate the tag as a stable `vMAJOR.MINOR.PATCH`; compute `versionName` and `versionCode`.
2. Verify the tag exists and no GitHub Release exists for it. Fail rather than overwrite.
3. Reject a `versionCode` that is not greater than the latest published release. This prevents accidental downgrades.
4. Checkout the tag with full history. For manual dispatch, the required `tag` input selects the revision; for a tag push, `github.ref` is the tag.
5. Verify the tag points at the checked-out commit, matches `app/pubspec.yaml`, and is an ancestor of `main`.
6. Verify required documentation exists.
7. Validate the original Godot project and regenerate assets; fail on `git diff` drift.
8. Reject tracked `key.properties`, `*.jks`, `*.keystore`, `*.p12`, `*.pem` and `*.key` files.
9. Set up Java 21, Android SDK/NDK, Rust Android targets, Gradle cache and Flutter.
10. Verify generated FRB bindings are current (`flutter_rust_bridge_codegen generate` + `git diff --exit-code`).
11. Preflight Rust:
    - `cargo fmt --all -- --check`
    - `cargo clippy --workspace --all-targets --all-features -- -D warnings`
    - `cargo test --workspace --all-features`
12. Preflight Dart–Rust: `bash tool/test_integration.sh`.
13. Preflight Flutter with `MONOLITH_CORE_LIB`:
    - `dart format --output=none --set-exit-if-changed lib test integration_test`
    - `flutter analyze`
    - `flutter test`
14. Require all four signing secrets; fail with a clear message if any is missing. Do not print values.
15. Reject a PKCS12 keystore whose key password differs from the store password.
16. Decode `ANDROID_KEYSTORE_BASE64` into `$RUNNER_TEMP/monolith-release.jks` with `umask 077`.
17. Validate the keystore with `keytool` and read the certificate SHA-256 fingerprint. Do not print secrets.
18. Write `app/android/key.properties` with the store path, passwords, alias and `storeType=PKCS12`, then `chmod 600`.
19. `flutter build apk --release --build-name="$VERSION" --build-number="$VERSION_CODE"`.
20. Verify the universal APK:
    - `bash tool/verify_apk.sh release` checks package, label, version name/code, `libmonolith_core.so` and `libflutter.so` for `arm64-v8a`, `armeabi-v7a` and `x86_64`, and `libapp.so` for every packaged ABI.
    - `apksigner verify --verbose --print-certs app-release.apk`.
    - Compare the APK signer certificate SHA-256 with the keystore certificate. A debug-signed or wrong-key APK fails.
    - Stage `Monolith-<tag>-release.apk`, write the `.sha256`, then run `sha256sum -c` on the staged file.
21. `flutter build apk --release --split-per-abi --build-name="$VERSION" --build-number="$VERSION_CODE"`.
22. Verify each split APK:
    - `bash tool/verify_apk.sh release-split <apk> <abi>` checks the package, label, version name, the Flutter ABI version-code offset (`armeabi-v7a` +1000, `arm64-v8a` +2000, `x86_64` +4000), the required native libraries and the release version.
    - `apksigner verify --verbose --print-certs <apk>` and compare the signer certificate SHA-256 with the keystore certificate.
    - Stage `Monolith-<tag>-arm64-v8a.apk`, `Monolith-<tag>-armeabi-v7a.apk` and `Monolith-<tag>-x86_64.apk`.
    - Write `Monolith-<tag>-checksums.sha256` covering all four APKs and run `sha256sum -c`.
23. Upload the APKs and checksums as `monolith-release-<tag>` (30-day retention).
24. Publish a GitHub Release with `softprops/action-gh-release@v2`. The body contains version, code, tag, commit, build time, signing certificate fingerprint, universal APK SHA-256 and changes since the previous release. A prerelease flag is honoured.
25. Cleanup in an `if: always()` step: delete the keystore, CSR and `key.properties`.

### Versioning
- `app/pubspec.yaml` currently declares `version: 0.8.3+8003` for the Phase 9 background-modulation release.
- The release tag must be `vMAJOR.MINOR.PATCH` and its version name must match `app/pubspec.yaml` exactly. For example, tag `v0.2.0` requires pubspec `0.2.0`.
- Release `versionCode` is derived deterministically from the tag:
  `MAJOR * 1_000_000 + MINOR * 1_000 + PATCH`.
  - `v0.1.0` → `1000`
  - `v0.1.1` → `1001`
  - `v0.6.0` → `6000`
  - `v0.7.0` → `7000`
  - `v0.8.3` → `8003`
  - `v0.8.2` → `8002`
  - `v0.8.1` → `8001`
  - `v0.8.0` → `8000`
- This is monotonic for stable semantic versions and avoids duplicate codes. Each component is range-checked (`MAJOR ≤ 2100`, `MINOR ≤ 999`, `PATCH ≤ 999`).
- The workflow passes `--build-name` and `--build-number` to Flutter, so the APK metadata matches the tag even though the debug build keeps the pubspec build number.
- Do not reuse or move a published tag. Bump at least the patch version for every release. Pre-release tags such as `v0.1.0-rc1` are rejected by the current stable-release workflow.
- Debug builds keep the pubspec version and are never published as release assets.
- A tag can only be released once. To rebuild after a failed publication, delete the failed release and rerun the workflow on the same tag; to change code, bump the version and create a new tag.

### Current published release

`v0.8.3` was published from commit `fb9a42a17ce007de4940f0d06c10cb1de9cdc126`:

- Release: https://github.com/Senior-Toasty/monolith/releases/tag/v0.8.3
- Tag-triggered run: `50703362238` (success).
- Preflight: `cargo fmt` clean, Clippy with `-D warnings` clean, **88 Rust tests**, **103 Flutter tests** with the host library, **20 boundary/replay tests**, `VALIDATION OK` and no asset drift.
- Universal APK: `Monolith-v0.8.3-release.apk`, version name `0.8.3`, version code `8003`, 68,740,254 bytes.
- Universal APK SHA-256: `85c1dd200e0729023c33365b3e78a05f1bc0b9f67d98b391d5694b780ca26536`.
- Certificate SHA-256: `66e69358486bfae8a395be864d29b48a5f1081ab8bb0c34f013aeae110ecd109`.
- Per-ABI APKs: `arm64-v8a` 26,055,660 bytes (`80872742e803bfc729d62e02eb2405e3e4934b8b0ffd8ee2eaddcc81a8ab95fb`); `armeabi-v7a` 22,770,252 bytes (`68832f8be12d331ae4f2c033ec20730012feab2b77f97dcae218b67bb5d11b4d`); `x86_64` 27,860,344 bytes (`323ccf30c03c21d7eaadae59470b3cfaba4afd04d6901048638504f4d96d2c4c`).
- Split version codes: `9003` (`armeabi-v7a`), `10003` (`arm64-v8a`) and `12003` (`x86_64`).
- Downloaded assets pass both `sha256sum -c` files; `apksigner` reports APK Signature Scheme v2 and the expected certificate for all four APKs; `aapt` reports package `com.seniortoasty.monolith`, label `Monolith`, version `0.8.3`, min SDK 24 and target SDK 36.
- Contents: `libapp.so` and `libmonolith_core.so` for all three ABIs, 207 game assets, 11 MP3 files and the Bebas Neue OFL licence.

### Previous release

`v0.8.2` was published from commit `3b9e52224777e5e7fb569fc518fc1596866e916f`:

- Release: https://github.com/Senior-Toasty/monolith/releases/tag/v0.8.2
- Tag-triggered run: `50691173751` (success).
- Preflight: `cargo fmt` clean, Clippy with `-D warnings` clean, **88 Rust tests**, **102 Flutter tests** with the host library, **20 boundary/replay tests**, `VALIDATION OK` and no asset drift.
- Universal APK: `Monolith-v0.8.2-release.apk`, version name `0.8.2`, version code `8002`, 68,740,254 bytes.
- Universal APK SHA-256: `c6c9af7ef10f4afd00078efa9bbc020b18e188541d115f4a8dd07983a2f99902`.
- Certificate SHA-256: `66e69358486bfae8a395be864d29b48a5f1081ab8bb0c34f013aeae110ecd109`.
- Per-ABI APKs: `arm64-v8a` 26,055,660 bytes (`00f5dfecd8705fb67be6d012bc9edf237bb4d82e0a1c3c73f9dee19f01362251`); `armeabi-v7a` 22,770,252 bytes (`ecd55462a7406b3598b2c5baa67cd3eeceb4ffedc2510d71c43b0b80f02500c6`); `x86_64` 27,860,344 bytes (`c0a5f6512a451c0429758eea88e6b2563b2d08b4bf045038fd4806fbf2398eac`).
- Split version codes: `9002` (`armeabi-v7a`), `10002` (`arm64-v8a`) and `12002` (`x86_64`).
- Downloaded assets pass both `sha256sum -c` files; `apksigner` reports APK Signature Scheme v2 and the expected certificate for all four APKs; `aapt` reports package `com.seniortoasty.monolith`, label `Monolith`, version `0.8.2`, min SDK 24 and target SDK 36.
- Contents: `libapp.so` and `libmonolith_core.so` for all three ABIs, 207 game assets, 11 MP3 files and the Bebas Neue OFL licence.

### Earlier release

`v0.8.1` was published from commit `ccd1808335ed49b558d6219183b53b00d8514e36`:

- Release: https://github.com/Senior-Toasty/monolith/releases/tag/v0.8.1
- Tag-triggered run: `50686804770` (success).
- Preflight: `cargo fmt` clean, Clippy with `-D warnings` clean, **88 Rust tests**, **101 Flutter tests** with the host library, **20 boundary/replay tests**, `VALIDATION OK` and no asset drift.
- Universal APK: `Monolith-v0.8.1-release.apk`, version name `0.8.1`, version code `8001`, 68,740,250 bytes.
- Universal APK SHA-256: `e4c8465db87931e1e4a8b4e9aa14cc908fbff0ea9841e5476d7c64cb2999cef1`.
- Certificate SHA-256: `66e69358486bfae8a395be864d29b48a5f1081ab8bb0c34f013aeae110ecd109`.
- Per-ABI APKs: `arm64-v8a` 26,055,660 bytes (`68ac7ba94ef7272060b0f972b87242f66b8d91ff5cf6a615d0a14fdc7784bba4`); `armeabi-v7a` 22,770,252 bytes (`441597440b019854f0f6a2222503e668e51c667ad72d9d858ade9df43ae9007a`); `x86_64` 27,860,340 bytes (`9c47def85800e166ef97cd72f96a9c337d706ef0b6a31a9e4a5487cd9a21bebc`).
- Split version codes: `9001` (`armeabi-v7a`), `10001` (`arm64-v8a`) and `12001` (`x86_64`).
- Downloaded assets pass both `sha256sum -c` files; `apksigner` reports APK Signature Scheme v2 and the expected certificate for all four APKs; `aapt` reports package `com.seniortoasty.monolith`, label `Monolith`, version `0.8.1`, min SDK 24 and target SDK 36.
- Contents: `libapp.so` and `libmonolith_core.so` for all three ABIs, 207 game assets, 11 MP3 files and the Bebas Neue OFL licence.

### Earlier release (v0.8.0)

`v0.8.0` was published from commit `b0049bec1b3e89f90bb62587c2ded439b3b16c7c`:

- Release: https://github.com/Senior-Toasty/monolith/releases/tag/v0.8.0
- Tag-triggered run: `50675010838` (success).
- Preflight: `cargo fmt` clean, Clippy with `-D warnings` clean, **88 Rust tests**, **97 Flutter tests** with the host library, **20 boundary/replay tests**, `VALIDATION OK` and no asset drift.
- Universal APK: `Monolith-v0.8.0-release.apk`, version name `0.8.0`, version code `8000`, 68,740,254 bytes.
- Universal APK SHA-256: `2646f86516a5e785b800ebc6d1b0f7d812be1ead41276db46a97dea05547e463`.
- Certificate SHA-256: `66e69358486bfae8a395be864d29b48a5f1081ab8bb0c34f013aeae110ecd109`.
- Per-ABI APKs: `arm64-v8a` 26,055,656 bytes (`dc22906616b76d6fe5040691908bb4f4c2b16405534f218d7e882ff7e517508a`); `armeabi-v7a` 22,770,252 bytes (`3c39a9b5b4b1e037c6fd2f6e16bb9dd3bce0cd65f84a14b7e6a6b7c93c14ba8e`); `x86_64` 27,860,344 bytes (`050f84300a4820c09a854e5cd081e2209955fe37ee0dda534d87d9a4aa4f6508`).
- Split version codes: `9000` (`armeabi-v7a`), `10000` (`arm64-v8a`) and `12000` (`x86_64`).
- Downloaded assets pass both `sha256sum -c` files; `apksigner` reports APK Signature Scheme v2 and the expected certificate for all four APKs; `aapt` reports package `com.senior...monolith`, label `Monolith`, version `0.8.0`, min SDK 24 and target SDK 36.

`v0.7.0` was published from commit `dd22ce122b1978bf67141d48deaacff99ef96a66`:

- Release: https://github.com/Senior-Toasty/monolith/releases/tag/v0.7.0
- Tag-triggered run: `50641943949` (success); CI run `50640359798` is green.
- APK: `Monolith-v0.7.0-release.apk`, version name `0.7.0`, version code `7000`, 68,740,254 bytes.
- APK SHA-256: `e3152a7b7e86c9d5d4e887a2c3338ce4b2e7dea9631f53bba7a741056e273781`.
- Certificate SHA-256: `66e69358486bfae8a395be864d29b48a5f1081ab8bb0c34f013aeae110ecd109`.
- Downloaded asset passes `sha256sum -c`; `apksigner` reports APK Signature Scheme v2; `aapt` reports package, label, version and the three ABIs; three `libapp.so` entries are present.

`v0.6.0` was published from commit `82a11a1261c6a2d0a60e47d4c1d1dda96d4e23ec`:

- Release: https://github.com/Senior-Toasty/monolith/releases/tag/v0.6.0
- Tag-triggered run: `50637540717` (success); CI run `50635721664` is green.
- APK: `Monolith-v0.6.0-release.apk`, version name `0.6.0`, version code `6000`, 68,740,254 bytes.
- APK SHA-256: `3547d491f81c5233e55b2e29936a9ca637f56f08d6c0158767c13ff700f2653a`.
- Certificate SHA-256: `66e69358486bfae8a395be864d29b48a5f1081ab8bb0c34f013aeae110ecd109`.
- Downloaded asset passes `sha256sum -c`; `apksigner` reports APK Signature Scheme v2; `aapt` reports package, label, version and the three ABIs.

`v0.3.0` was published from commit `3deb360b93a6782b8ae01712df214ffa447321cc`:

- Release: https://github.com/Senior-Toasty/monolith/releases/tag/v0.3.0
- Tag-triggered run: `50569435929` (success).
- APK: `Monolith-v0.3.0-release.apk`, version name `0.3.0`, version code `3000`.
- APK SHA-256: `8a95086175360d378ec4e9b261b1781dfd8992dc8b366afb010039c452d1d35e`.
- Certificate SHA-256: `66e69358486bfae8a395be864d29b48a5f1081ab8bb0c34f013aeae110ecd109`.
- Downloaded asset passes `sha256sum -c`; the workflow passed `apksigner verify` (APK Signature Scheme v2).

`v0.2.0` was published from commit `904deb4018c1426ceb153f59160d73bc1426fedf`:

- Release: https://github.com/Senior-Toasty/monolith/releases/tag/v0.2.0
- Tag-triggered run: `50564149439` (success).
- APK: `Monolith-v0.2.0-release.apk`, version name `0.2.0`, version code `2000`.
- APK SHA-256: `bd18a5aa4ffc16a956f8da53ca0e7c6c4c43b32ce086173dd068ca2d8507fddb`.
- Certificate SHA-256: `66e69358486bfae8a395be864d29b48a5f1081ab8bb0c34f013aeae110ecd109`.
- Downloaded asset passes `sha256sum -c` and `apksigner verify` (APK Signature Scheme v2).

`v0.1.0` remains published from commit `12b5cb3b4189f7d624f37e244af9796fcdd7ab85` (tag run `50541221348`, manual run `50542335940`). It predates gameplay.

### Release rules
- Never commit a keystore, `key.properties`, password or alias.
- Never echo secrets. GitHub masks registered secrets, but do not rely on it; do not print them.
- Release only from a tag that matches `pubspec.yaml`'s version.
- The keystore must be PKCS12. `ANDROID_KEYSTORE_PASSWORD` and `ANDROID_KEY_PASSWORD` must contain the same value, because PKCS12 uses one password for the store and private key.
- If the keystore is lost, Play Store updates are impossible. Back it up outside the repository.
- Release notes must state what changed and whether any gameplay deviations were introduced. The workflow now adds the commit list since the previous release.
- Mark a testing build as a prerelease when it is not a full-game release.
- Every phase must end with a successful release workflow and a verified published checksum. An ordinary CI run or debug build is not a release gate.

### Keystore backup and rotation
- Back up the `.jks`, store password, key password and alias outside the repository and outside GitHub, for example in an offline password manager plus an encrypted offline copy. Losing the key prevents in-place updates for sideloaded builds.
- Record the certificate SHA-256 in this document and compare it after every release. The current certificate is `66e69358486bfae8a395be864d29b48a5f1081ab8bb0c34f013aeae110ecd109`.
- To rotate intentionally: generate a new PKCS12 key, update all four secrets, publish a new version, and tell users that an in-place update may fail because the signing identity changed. Play App Signing, if adopted later, has its own upload-key and app-signing-key rotation process.
- If the key is compromised: stop releases, rotate the key, publish a security notice, and treat the old APK as untrusted. Do not reuse the compromised alias.
- Rollback means publishing a new, higher versionCode with the previous known-good code. Never move or delete a published tag or overwrite a release asset.

## 3. Required GitHub configuration

### Phase 8 release gate

Phase 8 adds no new secret. It hardens the release workflow with documentation, original-project, asset-drift, signing-material and binding-drift preflight; monotonic versionCode and `main` ancestry gates; post-staging checksum verification; and per-ABI AOT checks. A phase is complete only after the release workflow builds, signs, verifies and publishes the APK and the published checksum is checked.

### Repository secrets

| Secret | Required | Purpose |
|---|---|---|
| `ANDROID_KEYSTORE_BASE64` | Release only | Base64-encoded PKCS12 release keystore (`.jks`/`.p12`) |
| `ANDROID_KEYSTORE_PASSWORD` | Release only | PKCS12 store password |
| `ANDROID_KEY_ALIAS` | Release only | Key alias |
| `ANDROID_KEY_PASSWORD` | Release only | PKCS12 key password; must equal the store password |

`GITHUB_TOKEN` is provided automatically by Actions; do not create it manually. The release workflow requests `contents: write`; the CI workflow requests `contents: read`.

### Creating the keystore (outside the repository)

```bash
keytool -genkeypair \
  -v \
  -storetype PKCS12 \
  -keystore monolith-release.jks \
  -alias monolith \
  -keyalg RSA \
  -keysize 4096 \
  -validity 10000 \
  -storepass '<password>' \
  -keypass '<same-password>' \
  -dname 'CN=Monolith, OU=Mobile, O=YourOrg, L=City, ST=State, C=US'
base64 -w0 monolith-release.jks > monolith-release.jks.b64
```

Store the `.jks` and passwords in a password manager. Add the base64 text and passwords as GitHub Actions secrets. Delete the local base64 file after uploading. Never commit any of these files. The repository `.gitignore` rejects `key.properties`, `*.jks`, `*.keystore`, `*.p12`, `*.pem` and `*.key`.

### Branch protection (recommended)
- Protect `main`.
- Require the `foundation`, `rust`, `flutter`, `bindings`, `integration` and `android-debug` checks.
- Require a pull request before merging. The Phase 0/1A instructions explicitly allow direct commits to `main`; from Phase 1B onward, use PRs unless the user says otherwise.
- Require branches to be up to date before merging.
- Restrict force pushes and deletions.

### Actions settings
- Workflow permissions: read by default; the release workflow requests write.
- Artifact retention: 14 days for debug APKs and coverage; 30 days for release artifacts; release assets are kept by GitHub Releases.

### Environments
- Optionally create a `release` environment with required reviewers and move the four signing secrets into it. The release job can target that environment to require manual approval before publishing.

## 4. Toolchain pinning

Pinned now:
- Flutter: `.flutter-version` = `3.50.3`; CI uses the same exact version.
- Rust: `rust-toolchain.toml` = `1.100.1` with `rustfmt` and `clippy`; CI uses the same exact version.
- FRB: `2.13.0` in `app/pubspec.yaml` and `rust/monolith_core/Cargo.toml`; codegen is installed at the same version.
- Android NDK: `28.2.13676358` in the workflow and Flutter's default `ndkVersion`.
- Java: Temurin 21 in CI.
- Gradle/AGP: generated by the Flutter 3.50.3 template and pinned by the Gradle wrapper.

Do not switch to floating `stable`/`latest` versions. Update the pins and the docs together.

## 5. Artifacts

| Artifact | Workflow | Retention |
|---|---|---|
| `monolith-debug-apk-<sha>` | `ci.yml` / `android-debug` | 14 days |
| `coverage-<sha>` | `ci.yml` / `flutter` | 14 days |
| `monolith-release-<tag>` | `release.yml` | 30 days (plus GitHub Release asset) |

## 6. Failure handling

- A red CI run blocks merging and phase completion.
- Read the failing job log before changing code. Do not guess.
- Flaky tests are defects; fix or quarantine with a documented issue, never silently retry forever.
- If the Android build fails in NDK/Cargokit, capture the exact tool versions and the failing command in `HANDOFF.md`.
- If a secret is missing, the release job must fail with a clear message and must not fall back to an unsigned build.
- If the emulator job cannot start, capture the runner image, API level and emulator log; try a different API level or a physical device before disabling the job.

## 7. Local reproduction

```bash
source /workspace/toolchains/env.sh

# Foundation
python3 tools/validate_original_project.py

# Rust
cd rust
cargo fmt --all -- --check
cargo clippy --workspace --all-targets --all-features -- -D warnings
cargo test --workspace --all-features
cd ..

# Flutter
cd app
flutter pub get
dart format --output=none --set-exit-if-changed lib test integration_test
flutter analyze
MONOLITH_CORE_LIB="$PWD/../rust/target/release/libmonolith_core.so" flutter test
cd ..

# Boundary
bash tool/test_integration.sh

# Android
cd app && flutter build apk --debug
cd .. && bash tool/verify_apk.sh debug
cd app && flutter build apk --release
cd .. && bash tool/verify_apk.sh release
```

Local release builds without `app/android/key.properties` use debug signing. That is acceptable for build validation only; never distribute a debug-signed release APK.

## 8. Current status

- `ci.yml` and `release.yml` are committed.
- `foundation`, `rust`, `flutter`, `bindings`, `integration` and `android-debug` are implemented for the Phase 3 code.
- `android-runtime` is configured as manual/advisory. Software emulation booted in CI but `adb install` failed; it is not a required check.
- Signing secrets are configured in GitHub; no signing material is in the repository.
- Debug and release APKs were built and verified locally. The local release APK used the Android debug key; signed releases `v0.1.0`, `v0.2.0`, `v0.3.0` and `v0.6.0` were published by CI.
- The Phase 1A CI run (50541213815) passed every required job, and the release runs (50541221348, 50542335940) published `v0.1.0`. Release run `50564149439` published `v0.2.0`; Phase 4 CI run `50568628764` passed and release run `50569435929` published `v0.3.0`. The manual emulator job is skipped on push and is advisory.
- Phase 3 added Mumford/beam/spear assets, manifests, Rust AI/hazard tests, renderer/HUD widget tests and enemy/hazard/fall boundary tests. Phase 4 adds the section chain, waves, shops and gates; CI run `50568628764` passed every required job and release run `50569435929` published `v0.3.0`.
- Phase 5 adds the audio/presentation manifests, seven stems, four SFX, lighting, particles, slash light, section fade, Bebas Neue and audio settings. CI run `50618996428` passed every required job on commit `3b61dca`.
- Phase 6 adds immersive mode, keep-awake, audio focus, back-gesture pause/exit confirmation and haptics. CI run `50624372003` passed on commit `5da134a`; the Android debug job is the native compile gate.
- Phase 7 adds settings persistence, accessibility and the JSON schema. CI run `50635721664` passed; release run `50637540717` published `v0.6.0`.
- Phase 8 hardens release preflight, monotonic versioning, `main` ancestry, checksum and per-ABI AOT checks. CI run `50640359798` and release run `50641943949` passed; `v0.7.0` is published.
