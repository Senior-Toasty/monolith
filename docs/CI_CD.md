# Monolith — CI/CD

Status: Phase 0 design and initial workflows. GitHub Actions is the project's compilation and CI/CD system. Local builds are optional; CI is authoritative.

Workflows:
- `.github/workflows/ci.yml` — validation, Rust, Flutter, boundary integration and Android debug APK.
- `.github/workflows/release.yml` — signed release APK, signature verification, GitHub Release.

The heavy jobs are written to activate when `rust/Cargo.toml` and `app/pubspec.yaml` exist. Until Phase 1 adds them, the foundation job still validates the repository and the original project. Once the code exists, the jobs run automatically; they are not placeholders.

## 1. CI workflow (`ci.yml`)

### Triggers
- `push` to `main`
- `pull_request` targeting `main`
- `workflow_dispatch`

### Permissions
- `contents: read` (least privilege)

### Concurrency
- Group per workflow/ref; cancel in-progress runs for the same ref.

### Jobs

#### `foundation`
Runs on every push/PR.
1. Checkout.
2. Set up Python.
3. Verify the six required documents exist and are non-empty.
4. Run `python3 tools/validate_original_project.py`:
   - ZIP SHA-256 and entry count.
   - `original-godot/` byte-for-byte extraction check.
   - `project.godot` main scene/autoload/global class paths.
   - Every `res://` reference in scenes, resources and scripts.
   - Required documentation.
5. Fail if signing material is tracked (`key.properties`, `*.jks`, `*.keystore`, `*.p12`, `*.pem`, `*.key`).

#### `rust`
Runs after `foundation` when `rust/Cargo.toml` exists.
1. Checkout.
2. Install Rust stable with `rustfmt` and `clippy`.
3. Cache Cargo (`Swatinem/rust-cache`).
4. `cargo fmt --all -- --check`
5. `cargo clippy --workspace --all-targets --all-features -- -D warnings`
6. `cargo test --workspace --all-features`
7. If the crate is absent, the job logs a skip and passes. Phase 1 must remove that condition by adding the crate.

#### `flutter`
Runs after `foundation` when `app/pubspec.yaml` exists.
1. Checkout.
2. Set up Flutter (stable, cached).
3. `flutter pub get`
4. `dart format --output=none --set-exit-if-changed lib test`
5. `flutter analyze`
6. `flutter test --coverage`
7. Upload coverage as an artifact (optional, 14-day retention).

#### `integration`
Runs after `rust` and `flutter` when both exist.
1. Checkout.
2. Set up Rust stable and Flutter.
3. Build the host Rust library.
4. Run `tool/test_integration.sh`, which:
   - checks generated FRB bindings are current,
   - loads the real host Rust library from Dart,
   - runs scripted ticks and asserts snapshot invariants.
5. Fails if the script is missing once the code exists.

#### `android-debug`
Runs after `flutter` when `app/pubspec.yaml` exists.
1. Checkout.
2. Set up Java 17 (Temurin).
3. Set up Android SDK and the pinned NDK.
4. Set up Rust stable with Android targets:
   - `aarch64-linux-android`
   - `armv7-linux-androideabi`
   - `x86_64-linux-android`
5. Set up Gradle cache.
6. `flutter pub get`
7. `flutter build apk --debug`
8. Upload `app/build/app/outputs/flutter-apk/app-debug.apk` as an artifact (`if-no-files-found: error`, 14-day retention).

The Android build is the proof that the Rust/NDK/Cargokit/FRB integration works. It must not be skipped once `app/` exists.

## 2. Release workflow (`release.yml`)

### Triggers
- `push` of tags matching `v*`
- `workflow_dispatch` (manual; use a tag/ref with a version)

### Permissions
- `contents: write` (needed to create the GitHub Release)

### Jobs

#### `release`
1. Checkout.
2. Set up Java 17, Android SDK/NDK, Rust Android targets, Flutter.
3. Preflight:
   - `cargo test --workspace --all-features`
   - `flutter analyze`
   - `flutter test`
   - fail if `app/pubspec.yaml` is missing.
4. Decode the signing keystore from `ANDROID_KEYSTORE_BASE64` into `$RUNNER_TEMP` with `umask 077`.
5. Write `app/android/key.properties` with the store path, passwords and alias. Do not print it.
6. `flutter build apk --release`.
7. Verify:
   - `apksigner verify --verbose --print-certs app-release.apk`
   - `aapt dump badging` shows the expected package/version.
   - `sha256sum` the APK into a `.sha256` file.
8. Upload the APK, SHA-256 and debug symbols (if generated) as workflow artifacts.
9. Create a GitHub Release with `softprops/action-gh-release@v2`, attaching the APK and SHA-256, with generated release notes.
10. Cleanup: delete the keystore and `key.properties` in an `if: always()` step.

### Release rules
- Never commit a keystore, `key.properties`, password or alias.
- Never echo secrets. GitHub masks registered secrets, but do not rely on it; do not print them.
- Release only from a tag that matches `pubspec.yaml`'s version.
- If the keystore is lost, Play Store updates are impossible. Back it up outside the repository.
- Release notes must state what changed and whether any gameplay deviations were introduced.

## 3. Required GitHub configuration

### Repository secrets

| Secret | Required | Purpose |
|---|---|---|
| `ANDROID_KEYSTORE_BASE64` | Release only | Base64-encoded release keystore (`.jks`) |
| `ANDROID_KEYSTORE_PASSWORD` | Release only | Keystore password |
| `ANDROID_KEY_ALIAS` | Release only | Key alias |
| `ANDROID_KEY_PASSWORD` | Release only | Key password |

`GITHUB_TOKEN` is provided automatically by Actions; do not create it manually. The workflow requests `contents: write` only in the release workflow.

### Creating the keystore (outside the repository)

```bash
keytool -genkeypair \
  -v \
  -keystore monolith-release.jks \
  -alias monolith \
  -keyalg RSA \
  -keysize 4096 \
  -validity 10000 \
  -storepass '<store-password>' \
  -keypass '<key-password>' \
  -dname 'CN=Monolith, OU=Mobile, O=YourOrg, L=City, ST=State, C=US'
base64 -w0 monolith-release.jks > monolith-release.jks.b64
```

Store the `.jks` and passwords in a password manager. Add the base64 text and passwords as GitHub Actions secrets. Delete the local base64 file after uploading. Never commit any of these files.

### Branch protection (recommended)
- Protect `main`.
- Require the `foundation`, `rust`, `flutter`, `integration` and `android-debug` checks once they exist.
- Require a pull request before merging (the Phase 0 instruction explicitly allows direct Phase 0 commits to `main`; from Phase 1 onward, use PRs unless the user says otherwise).
- Require branches to be up to date before merging.
- Restrict force pushes and deletions.

### Actions settings
- Allow GitHub Actions to create and approve pull requests: not required.
- Workflow permissions: read by default; the release workflow requests write.
- Artifact retention: 14 days for debug APKs and coverage; release assets are kept by GitHub Releases.

### Environments
- Create a `release` environment with required reviewers if the repository supports it. The release job may target this environment to require manual approval before publishing.
- Store release secrets in the environment if you want an approval gate; otherwise store them at the repository level.

## 4. Toolchain pinning

Phase 1 must pin:
- Flutter version: `.flutter-version` and the CI `flutter-version-file`.
- Rust version and components: `rust-toolchain.toml`.
- FRB version: `app/pubspec.yaml` and `rust/Cargo.toml`.
- Android NDK: Gradle `ndkVersion` and CI `sdkmanager` install.
- Java: Temurin 17 (or the version required by the Flutter/AGP combination).
- Gradle/AGP: whatever the Flutter template generates, pinned by the wrapper.

Do not use `channel: stable` in CI long-term; pin an exact version after Phase 1 proves the build.

## 5. Artifacts

| Artifact | Workflow | Retention |
|---|---|---|
| `monolith-debug-apk` | `ci.yml` | 14 days |
| `monolith-release-apk` | `release.yml` | 30 days (plus GitHub Release asset) |
| `monolith-release-sha256` | `release.yml` | 30 days |
| `coverage` | `ci.yml` | 14 days |

Artifact names should include the commit SHA and, for releases, the version/tag.

## 6. Failure handling

- A red CI run blocks merging and phase completion.
- Read the failing job log before changing code. Do not guess.
- Flaky tests are defects; fix or quarantine with a documented issue, never silently retry forever.
- If the Android build fails in NDK/Cargokit, capture the exact tool versions and the failing command in `HANDOFF.md`.
- If a secret is missing, the release job must fail with a clear message and must not fall back to an unsigned build.

## 7. Local reproduction

Once Phase 1 exists:
```bash
# Rust
cd rust && cargo fmt --all -- --check && cargo clippy --workspace --all-targets --all-features -- -D warnings && cargo test --workspace --all-features

# Flutter
cd app && flutter pub get && dart format --output=none --set-exit-if-changed lib test && flutter analyze && flutter test

# Boundary
./tool/test_integration.sh

# Android debug
cd app && flutter build apk --debug

# Foundation
python3 tools/validate_original_project.py
```

The Phase 0 sandbox does not have Flutter, Rust or the Android SDK installed. The workflows are the build authority until a local toolchain is provisioned.

## 8. Current status

- `ci.yml` and `release.yml` are committed.
- The `foundation` job is active and validates the repository today.
- The Rust, Flutter, integration and Android jobs detect their inputs and activate in Phase 1.
- No signing secrets exist in the repository. The release workflow cannot publish until the user creates the keystore and secrets.
- No APK has been built yet; do not claim a build passed until CI produces one.
