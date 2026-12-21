# Monolith — Testing Strategy

Status: Phase 9 automated acceptance is complete; signed `v0.8.3` background-modulation QA release is published and verified (run `50703362238`). Automated regression is green: 88 Rust tests, 103 Flutter tests and 20 Dart–Rust boundary/replay tests pass locally. The 30-minute host soak passes with a 4.279 µs release tick and +20 KB resident memory. Clean-device, performance and side-by-side acceptance are pending because this sandbox has no KVM or physical device. Art/music/SFX licensing is an owner blocker. CI is the authority: a test that only runs on a developer machine is not a gate.

## 1. Principles

- Test real code paths. Do not mock the Rust simulation, the renderer's math, or the audio event mapping.
- Mock only external boundaries that cannot run in the test environment (for example, a platform channel that needs a physical device), and document why.
- Every gameplay rule has a Rust test. Every screen has a widget test. Every boundary assumption has an integration test.
- Tests must be deterministic: fixed seeds, fixed timestep, scripted input, no wall-clock dependence.
- A failing test blocks the phase. Do not "fix" a test by weakening the assertion unless the original behaviour genuinely changed and the deviation is documented.
- Test the original intent, not the original bugs. Where the original is broken (coin leak, health mismatch), write a regression test for the chosen behaviour and document the deviation.

## 2. Test layers

| Layer | Tool | What it proves | Speed |
|---|---|---|---|
| Rust unit | `cargo test` | Gameplay rules, math, state machines | Fast |
| Rust integration | `cargo test --test ...` | Systems together, scripted scenarios | Medium |
| Dart unit | `flutter test` / `dart test` | Input mapping, render math, codecs | Fast |
| Flutter widget | `flutter test` | Menus, HUD, shop, settings, touch layout | Fast |
| Boundary | `tool/test_integration.sh` + `flutter test` | Real host Rust library, FRB API, opaque handle, errors | Medium |
| Android integration | `integration_test` on emulator/device | Native library load, app startup, FRB calls, lifecycle | Slow |
| Android build | `flutter build apk` | NDK, Rust targets, packaging | Slow |
| Gameplay regression | Rust replay tests + golden snapshots | Full-run behaviour | Medium |
| Performance | Rust benchmarks + Flutter profile mode | Tick/frame/memory budgets | Slow/manual |
| Asset validation | Python/Dart validation tools | Manifest, atlas, frame order, licensing | Fast |
| Release verification | `apksigner`, `aapt`, install smoke test | Signed, installable APK | Slow |

## 3. Rust tests

### 3.1 Unit tests

Place tests next to the modules (`#[cfg(test)]`) and use small, explicit scenarios.

Player:
- Acceleration reaches speed 85 within expected time; friction stops the player.
- Vertical input is halved before normalisation.
- Dash requires non-zero input, a charge, and not swinging/falling/dashing.
- Dash speed starts at 318.75 and decays at 552.5/s.
- Spending a dash interrupts charging on all charges.
- Dash grants invulnerability for its duration.
- Fall respawn returns to the last safe position, applies 1 damage, adds camera shake and hit-stop, plays `awaken`, then restores control.
- Fall damage bypasses invulnerability, matching the original `_fall_damage` path.

Sword:
- Combo advances 0 → 1 → 2 → 0.
- Attack durations 0.30/0.40/0.60 s.
- Lunge speeds 50/60/100 and decay 500/s.
- Damage 1.0/1.5×/2.0; `damage_power` applies to hit 2 but not hit 3 (preserve original; add a test documenting it).
- Holding attack queues the next hit; a single tap does not.
- Attack is blocked while shop is showing, dashing, or falling.
- Slash spawns at `pivot_end` and inherits the pivot rotation.
- Cleanse state requires `can_cleanse`; progress advances at 91 units/s base (90 + the shrine timer) and 181 upgraded; completion at 2000.
- Return sword resets the shrine's `cleansing` flag.

Enemy (Phase 3, implemented):
- Mumford health 5, speed 20, damage 1.
- Idle timeout chooses walk-to-player with probability 1/3 and wander with probability 2/3 (use a seeded RNG and assert the branch, not the exact float).
- Walk timer returns to idle and re-enables attack collision.
- Attack timer spawns three spears at offsets within ±45 x and ±40 y.
- Spear travel lasts 1 s; damage window opens on landing and closes after the landing animation.
- Enemy death frees the entity and drops nothing.
- Stun state is not reachable and is omitted; no transition enters it.

Wave:
- Immediate spawn on start.
- Spawn count = 2 + iterations, capped by max_enemies.
- Iterations cap at 6 and do not increment when at the cap.
- Spawn positions cycle through the shuffled list.
- Difficulty resets per section instance.

Shop/currency:
- Prices start at 1 and increase by 1.
- Purchases require sufficient currency.
- Damage +0.2, cleanse +1.5, health +1 max, dash +1 max and refill.
- Health upgrade keeps `health` and `max_health` consistent (chosen fix; document if preserving the bug).
- Coin attraction speed 120 px/s.
- Coin pickup increments currency and frees the coin (chosen fix).
- No coin drop from enemies.

Section:
- Chain matches the audit.
- Costs match the audit.
- Next-level button heals to full and spends the correct currency.
- Transition frees old objects and does not leave duplicate actors.
- Mood/camera/audio settings apply on entry.
- Loop continues; no forced ending.

Snapshot/events:
- Snapshot version is present.
- All floats are finite.
- Entity IDs are stable across ticks.
- Events are drained exactly once.
- Pause stops simulation time but keeps the snapshot readable.

### 3.2 Integration tests

Create `rust/monolith_core/tests/`:

- `scripted_movement.rs`: run 10 s of movement/dash input; assert final position and no panics.
- `combat.rs`: player attacks a Mumford; assert health 5 → 4 → ... → death; assert hit flash timing and no double damage in one slash.
- `hazards.rs`: Mumford attacks; assert three spears, player damage once per invulnerability window. Implemented as API-level tests in `api/core.rs`.
- `cleanse_economy.rs`: cleanse a shrine; assert coin spawn, pickup, currency, shop purchase.
- `section_flow.rs`: force transitions through the chain; assert section IDs, mood/audio settings, no duplicate actors.
- `determinism.rs`: same seed + same input sequence → identical snapshot hashes across two runs on the same platform.
- `soak.rs`: 30 minutes of simulated time (108,000 ticks) with repeated sections; assert bounded entity counts and no panics. Implemented in `rust/monolith_core/src/qa_soak.rs` as a `#[cfg(test)]` module because the crate is `cdylib`/`staticlib` only and cannot link a separate integration-test binary. It also covers the six-section chain traversed twice.

The API-level tests in `api/core.rs` already cover combat, hazards, cleanse economy, gates and shops; `qa_soak.rs` adds the long-session and full-chain cases.

Use a fixed seed and a scripted input timeline. Do not use wall-clock sleeps.

### 3.3 Golden snapshots

- Serialize a canonical snapshot (stable field order) at selected ticks.
- Compare with committed golden files.
- Float tolerance: exact for integers/enums; `1e-4` for positions/velocities unless a tighter tolerance is justified.
- Regenerate goldens only with a documented behaviour change.
- Keep goldens small (selected ticks, not every frame).

## 4. Dart tests

### 4.1 Unit tests

- Input mapping:
  - Touch joystick vector → `move_x/move_y`.
  - Dead zone and clamping.
  - Attack tap vs hold; pressed/released edge latching across zero/multiple ticks.
  - Keyboard/mouse bindings match the original.
  - Controller mapping (if implemented).
  - Aim: mouse world conversion; right-stick dead zone 0.8; touch policy.
- Render math:
  - World ↔ screen transform for camera centre/zoom/shake.
  - Y-sort key ordering.
  - Snapshot interpolation (new/removed entities, alpha 0/1).
  - Pixel snapping.
- Animation:
  - Frame selection for loop/one-shot.
  - Exact frame order from the manifest.
  - AnimId mapping.
- Audio:
  - Event → SFX mapping.
  - Stem mute state per section.
  - Decibel → linear volume conversion.
  - Pause/resume calls.
  - Volume/mute settings persistence.
- Presentation:
  - Sky/section/slash light data.
  - Particle emitter data and budget.
  - Background placement data.
- Settings:
  - Defaults, serialization, migration, corrupt data fallback.
- Snapshot codec (if binary optimization is added):
  - Round-trip, version mismatch, truncated buffer, unknown enum.

### 4.2 Widget tests

- Title screen: Play navigates; Settings opens; no fake buttons.
- Settings: master/music/effects volume, mute, theme, text scale, reduce motion, high contrast, haptics and control opacity; changes apply and persist.
- Pause: back gesture/button opens; Resume returns; Exit confirms.
- Game over: overlay appears; restart (if approved) resets the run.
- HUD: health hearts, dash charges, currency, cleanse prompt, shop prompt.
- Shop: four cards, prices, affordability, disabled state, purchase updates.
- Touch controls: visible, inside safe area, correct hit targets, contextual disable.
- Golden widget tests at 640 × 360 and common phone aspect ratios.

Do not mock the Rust core for widget tests; use a deterministic test `GameHandle` fixture that returns real snapshots from a scripted Rust scenario, or a generated snapshot fixture. The fixture must be produced by real Rust code, not hand-written Dart objects.

## 5. Boundary tests

### 5.1 Phase 1A (implemented)

`tool/test_integration.sh`:
1. Builds the Rust workspace for the host in release mode.
2. Sets `MONOLITH_CORE_LIB` to the host library.
3. Runs `test/rust_boundary_test.dart`, which loads the real library and exercises:
   - `coreInfo`: name, version, API version and fixed step.
   - `echo`: Unicode round-trip and empty input.
   - `selfTest`: 600 iterations, deterministic checksum and pass flag.
   - Opaque `GameCore`: create, `advance`, `health`, `snapshot`, `reset`.
   - Error propagation: invalid delta and oversized self-test return typed `CoreError`.
4. Fails if the library cannot be loaded or the generated API is missing.

The Dart contract test also disposes a core whose reported API version or fixed step does not match. `flutter test` uses the same real library when `MONOLITH_CORE_LIB` is set; otherwise the boundary test is skipped with an explicit reason and CI runs `tool/test_integration.sh` separately.

### 5.2 Gameplay boundary (Phase 1B, implemented)

`tool/test_integration.sh` now runs `test/gameplay_boundary_test.dart` against the real host library:
- Create a `GameCore` with a fixed seed and load a real `RoomDefinition`.
- Run 60 ticks with a scripted rightward `InputFrame`; assert the player moved, the camera followed and the tick count advanced.
- Collect a dash pickup; assert `maxDashes` and charges.
- Send a dash edge; assert the dash started and consumed a charge.
- Pause; assert tick and position freeze. Resume; assert the next tick advances.
- Reset; assert the player returns to spawn and pickups reset.
- The existing six Phase 1A boundary tests still run.

Result: 13 boundary tests passed locally (6 core + 7 gameplay). This test is the canary for FRB/ABI/codegen problems and must run in CI on every push.

### 5.3 Asset validation (Phase 2, implemented)

`test/game_assets_test.dart` loads the real bundled assets:
- `player_manifest.json` has idle 16 frames, walk 10, dash 10, fallen 5 and awaken 5, with the original fps/loop flags and first-frame path.
- `combat_manifest.json` has sword idle/cleanse, three slash variants, the cleanse effect, Mumford idle/walk/attack/stun, beam start, spear travel/shadow/landing and four landed variants.
- `intro_room.json` has 75 tiles, spawn `(-607, 391)`, 2 dash pickups, the ground sword at `(-222, 44)`, 3 shrines, 2 Mumford test targets and the shrine interaction radius.
- `GameAssets.load()` decodes the PNGs and builds the player, sword, slash, Mumford and cleanse clips.
- A widget test paints a real snapshot containing the sword, a slash, Mumford, a shrine, a coin, a beam telegraph and a spear.

CI reruns `tools/extract_game_assets.py`, fails if `app/assets/game/` drifts, and verifies the Phase 2 manifests and representative assets exist.

### 5.4 Combat boundary (Phase 2, implemented)

`test/gameplay_boundary_test.dart` now runs against the real host library:
- Load a room with the ground sword and a stationary Mumford.
- Tick once to pick up the sword.
- Send an attack edge/held input; assert the sword enters the first attack, a slash is emitted, the Mumford loses exactly 1 health and the camera shakes.
- Load a room with a shrine; start cleansing; run past the flight and the normalized progress; assert the shrine is cleansed, one coin is spawned, the coin is collected and currency becomes 1.
- Apply scripted damage; assert health drops, invulnerability blocks a second hit, hit-stop is reported, and a later hit kills the player.

### 5.5 Enemy, hazard and fall boundary (Phase 3, implemented)

`test/gameplay_boundary_test.dart` also runs against the real host library:
- Load a room with one Mumford; tick through spawn, idle and walk; assert the state and animation.
- Tick until the attack telegraph; assert three beam telegraphs and then three spears.
- Assert the spear travel state, landing window, player damage and hit-stop.
- Walk off the floor; assert fall damage, `awaken`, camera shake and a later return to idle.
- Kill the Mumford with real sword hits; assert health 5 → 0 and the death state.

### 5.6 Section, wave, shop and gate boundary (Phase 4, implemented)

`test/gameplay_boundary_test.dart` also runs against the real host library:
- Load a two-section `SectionsDefinition`; assert the first section, its gate cost and camera/mood data.
- Tick once at the free gate/exit; assert the next section loads, the player moves to its spawn and the transition timer starts.
- Load a hall section with a shrine, sword and shop; cleanse the shrine, collect the coin, walk to the shop and buy Health.
- Assert max health rises from 3 to 4, current health stays 3, currency is deducted and the next purchase is rejected.

`test/game_assets_test.dart` validates the generated six-section chain, gate costs, wave caps, shop count, camera zoom, audio-mute count and enemy template.

### 5.7 Audio and presentation (Phase 5, implemented)

`test/presentation_audio_test.dart` validates:
- `audio.json` has seven stems in stable order and four SFX, and every referenced file exists.
- Section mute arrays have seven entries and map to the correct stems.
- `linearVolume` converts dB correctly and treats -60 dB as silence.
- Pause/resume calls reach every stem handle.
- Music/effects volume and mute persist through the settings store.
- `presentation.json` has a sky light, a slash light, six sections and particles for every section.
- The renderer paints lighting, particles, slash light and background without throwing.

### 5.8 Platform and haptics (Phase 6, implemented)

- `test/platform_test.dart`: only dash, sword hit and player damage map to haptic cues; silent implementations are safe; the Android platform is a no-op off Android.
- `test/app_settings_test.dart` and `test/settings_page_test.dart`: the haptics preference defaults to on, persists, resets and survives corrupt storage.
- `test/game_page_test.dart`: audio-focus loss pauses the simulation and clears keep-awake; the first back gesture pauses and the second opens the leave confirmation.
- The Kotlin platform channel is compiled by the Android debug APK job. Its runtime behaviour still needs a device or KVM runner.

### 5.9 Settings, accessibility and persistence (Phase 7, implemented)

- `test/app_settings_test.dart`:
  - defaults and clamps for text scale, master/music/effects volume and control opacity;
  - JSON round-trip for every preference;
  - legacy per-key migration;
  - corrupt JSON and unsupported schema rejection;
  - restart restoration through a new store instance;
  - save-failure surfacing and serialised write ordering.
- `test/settings_page_test.dart`: theme, text size, reduce motion, high contrast, master/music/effects volume, mute, haptics and control opacity update the controller and store; accessible slider labels; narrow 320 × 640 and wide 1200 × 800 layouts.
- `test/presentation_audio_test.dart`: settings changes reach the real `GameAudio` interface immediately; reduce motion reaches `GameView`; control opacity reaches the rendered touch controls.
- `test/home_page_test.dart`: app-wide text scale, disable-animations and high-contrast theme application.
- `test/game_page_test.dart`: dash touch target is at least 48 px; HUD health, currency and dash semantics are present.

At Phase 7 close the result was **15 boundary tests** (6 core + 9 gameplay), **77 passed, 0 failed, 2 skipped** without the host library and **92 passed, 0 failed** with it. Phase 9 adds the replay suite and the soak: **20 boundary/replay tests** (6 core + 9 gameplay + 5 replay) and **103 Flutter tests** with the host library; the three skips without it are the boundary files when `MONOLITH_CORE_LIB` is unset. Rust reports **88 passed**.

## 6. Android builds and integration tests

### 6.1 Debug builds

- CI builds `flutter build apk --debug`.
- `tool/verify_apk.sh debug` checks:
  - `libmonolith_core.so` and `libflutter.so` for `arm64-v8a`, `armeabi-v7a` and `x86_64`.
  - Package `com.seniortoasty.monolith`.
  - Label `Monolith`.
  - Version matches `app/pubspec.yaml`.
- The APK is uploaded as an artifact with 14-day retention.
- The manual emulator job runs `integration_test/android_boundary_test.dart` on a Pixel 6 API 30 x86_64 emulator:
  - Launch the app and wait for the startup gate.
  - Verify the home page shows the real Rust core status.
  - Verify the native library loaded and the contract passed.
  - Tap **Play**, wait for the intro chamber, and assert the game renderer and dash control appear.
  - Fail if the app shows the startup failure screen or the game load-failure screen.

The emulator job runs only on manual `workflow_dispatch` and is advisory. GitHub-hosted Linux runners have no KVM; software emulation booted in about 6.6 minutes but `adb install` failed with `Broken pipe (32)`. Run it on a KVM runner or use a physical device. A physical-device smoke test is required before Phase 6 is accepted. The integration test now covers entering the game, not only the home page.

### 6.2 Release builds

- CI builds a signed universal release APK from a tag.
- CI also builds per-ABI release APKs with `flutter build apk --release --split-per-abi`.
- `apksigner verify --verbose --print-certs` must pass for the universal APK and every split APK.
- `aapt dump badging` must show the expected package, version, min/target SDK and ABIs.
- `tool/verify_apk.sh release` checks the universal APK; `tool/verify_apk.sh release-split <apk> <abi>` checks one split. Flutter offsets split version codes by ABI (`armeabi-v7a` +1000, `arm64-v8a` +2000, `x86_64` +4000); the script accounts for that.
- Install on a clean device/emulator; smoke test. **Not performed in this sandbox: no KVM or physical device.**
- Verify update-over-previous-version if a previous release exists. **Not performed.**
- Verify the SHA-256 file and the combined checksums file match the uploaded APKs.

## 7. Gameplay regression tests

### 7.1 Scripted replays

Define input timelines in a test data format (tick, move, aim, buttons). Run them against fixed seeds. Assert:
- Player position/velocity within tolerance.
- Health/dashes/currency/upgrades.
- Enemy count/positions/health.
- Section ID and transition state.
- Event sequence (e.g., sword swing → hit → death).
- No panics, no NaN, no unbounded entity growth.

Cover:
- Intro: pick up sword, dash, cleanse first shrine, collect coin, enter first gate.
- Combat: the three-hit combo deals 4.5 damage; a fourth hit kills a full-health Mumford.
- Hazard: Mumford attack, spear hit, invulnerability, no double hit.
- Fall: walk off an edge, respawn, take 1 damage.
- Shop: buy each upgrade, verify price/effect.
- Section loop: two full loops, verify cleanup and currency.
- Death: health to 0, game-over state, restart behavior.

### 7.2 Manual playthrough

A human must play the full loop on a device and compare with the original Godot build:
- Movement/dash feel.
- Combo timing and hit feedback.
- Enemy telegraph readability.
- Cleanse duration and reward.
- Shop economy.
- Section pacing and mood/audio transitions.
- Death/fall behavior.
- Touch controls.

Record observations and deviations in `PROGRESS.md`.

## 8. Performance and memory testing

### 8.1 Rust benchmarks

Use `criterion` (dev-dependency) or a simple `#[bench]`/timed loop:
- 10,000 ticks with 25 enemies + 75 projectiles.
- Snapshot serialization.
- Section transition.
- Pathfinding-free AI update.

Targets:
- Tick < 2 ms average on CI hardware. **Measured: 4.279 µs release, 19.0 µs debug, over 108,000 ticks.**
- Serialization < 0.5 ms. **Not separately measured.**
- No allocation growth per tick in steady state. **Measured: +20 KB resident over 30 simulated minutes, within the 64 MB assertion.**

### 8.2 Flutter performance

- `flutter run --profile` on a physical mid-range device.
- Flutter DevTools performance overlay: frame build/raster times.
- 60 fps sustained; no jank spikes during section transitions.
- Particle count and lighting layers within budget.
- Memory: < 200 MB peak; stable over 30 minutes.
- APK size budgets:
  - per-device APK ≤ 30 MB (measured: 22.8–27.9 MB);
  - universal convenience APK ≤ 70 MB (measured: 68.7 MB);
  - AAB per-device download ≤ 15 MB (measured: 13.4 MB on a Pixel-class arm64 device).
- Device frame rate, process memory and thermals are **not measured**; see `docs/QA_REPORT.md` section 6.

### 8.3 Soak tests

- 30-minute automated run with repeated section loops. **Implemented in `qa_soak.rs`; passes in debug and release.**
- Check entity counts, memory, audio voices, and snapshot size. Entity counts and host memory are checked; audio voices and snapshot size need a device.
- Verify no node/entity leaks (coin, beam, spear, slash, dust, breath). Entity arrays are bounded every simulated minute; the coin path is covered by the intro replay.

## 9. Asset and resource validation

Add `tool/validate_assets.py` or a Dart equivalent to CI:
- Every manifest entry points to an existing atlas and in-bounds rect.
- Frame counts match the audit for every animation.
- Frame order matches the extracted Godot metadata.
- Audio files exist and are listed in `audio.json` with the correct stem/SFX role.
- Fonts: only Bebas Neue is bundled; its OFL licence is present under `app/assets/licenses/`.
- No unused fonts/audio in the app bundle.
- Section JSON matches the original tile positions/flags (spot-check plus full count).
- The six-section order, gate costs, wave caps, hall shops, camera zoom and audio mutes match the original scenes.
- Gate/shop, lighting, audio and presentation assets exist and are regenerated deterministically.
- No original asset is modified (hash comparison for source assets).

## 10. CI mapping

| Check | Workflow/job | Required |
|---|---|---|
| Documentation and original-project validation | `ci.yml` / `foundation` | Yes |
| Rust format, clippy, tests | `ci.yml` / `rust` | Yes |
| Dart format, analyze, tests | `ci.yml` / `flutter` | Yes |
| FRB generated bindings are current | `ci.yml` / `bindings` | Yes |
| Boundary integration | `ci.yml` / `integration` | Yes |
| Android debug APK and verification | `ci.yml` / `android-debug` | Yes |
| Android emulator native-core test | `ci.yml` / `android-runtime` | Manual only; advisory |
| Release build/sign/verify/publish | `release.yml` | Yes for tags and manual dispatch with a tag input |
| Asset validation | `ci.yml` / `foundation` | Yes |
| Performance benchmarks | manual/device | Required before release |

## 11. Manual QA checklist

Before a release:
- [ ] Install on a clean device.
- [ ] Title → Play → move → dash → attack → cleanse.
- [ ] Take damage, observe invulnerability and hit-stop.
- [ ] Fall off an edge, respawn, take 1 damage.
- [ ] Kill a Mumford; observe hit flash and death.
- [ ] Complete a shrine; collect the coin; buy an upgrade.
- [ ] Transition through every section; verify mood/camera/audio.
- [ ] Loop twice; verify no duplicate geometry/enemies.
- [ ] Die; verify game-over overlay and restart policy.
- [ ] Pause/resume; background/foreground; audio focus.
- [ ] Music stems stay synchronized for a full loop; section mutes match the original.
- [ ] Music/effects volume and mute persist across restart.
- [ ] Lighting and particles do not drop frames on the 2000-particle hall.
- [ ] Reduced motion removes camera shake.
- [ ] Rotate/notch/safe-area check (landscape only).
- [ ] 30-minute session: memory, thermals, frame pacing.
- [ ] Touch-only playthrough.
- [ ] Controller playthrough (if supported).
- [ ] Release APK signature and version.

## 12. What not to test with mocks

- Do not mock the Rust simulation to test gameplay rules; test the Rust code.
- Do not mock the renderer to test camera math; test the math directly.
- Do not mock audio to test event mapping; test the mapping function and use a fake audio backend only for playback calls.
- Do not hand-write snapshot fixtures that Rust cannot produce; generate them from real Rust scenarios.
- Do not assert on internal private fields when a public snapshot/event assertion is possible.

## 13. Validation already performed

### 13.1 Phase 0

- `python3 tools/validate_original_project.py` (static archive/extraction/reference/doc checks).
- Godot 3.5.3 headless import: no errors after the import cache was generated.
- Main scene headless run: 15 s, no errors.
- Runtime probes: sword damage 5 → 4; spear damage 3 → 2; currency 0 → 1; coin leak confirmed; beam freed by frame 60.

These are recorded in `PROGRESS.md` and `docs/ORIGINAL_GAME_AUDIT.md`.

### 13.2 Phase 1A

- `cargo fmt --all -- --check`: pass.
- `cargo clippy --workspace --all-targets --all-features -- -D warnings`: pass.
- `cargo test --workspace --all-features`: 19 passed, 0 failed at the end of Phase 1A.
- `dart format --output=none --set-exit-if-changed lib test integration_test`: pass.
- `flutter analyze`: no issues.
- `flutter test` with `MONOLITH_CORE_LIB`: 40 passed, 0 failed at the end of Phase 1A.
- `tool/test_integration.sh`: 6 real boundary tests passed at the end of Phase 1A.
- `flutter_rust_bridge_codegen generate` twice: byte-identical output.
- `flutter build apk --debug`: pass; `tool/verify_apk.sh debug`: pass.
- `flutter build apk --release` with a temporary PKCS12 test keystore: pass; `tool/verify_apk.sh release` with versionCode `1000`: pass; `apksigner` v2 verification: pass.
- Android emulator run: not observed passing. The hosted software-emulated run booted but failed at `adb install`; the job is manual and advisory.

### 13.3 Signed release

- Release workflow run `50541221348` (tag push) and `50542335940` (manual dispatch): success.
- Release `v0.1.0`: published APK and SHA-256 checksum.
- Downloaded APK: `sha256sum -c` passes; `apksigner verify` reports APK Signature Scheme v2.
- Version metadata: `versionName='0.1.0'`, `versionCode='1000'`.
- APK SHA-256: `a60c2b9e3ceffc50369f4880bb81ecab0e0cd1e06b83e69afcc8747fd15b551f`.
- Signing certificate SHA-256: `66e69358486bfae8a395be864d29b48a5f1081ab8bb0c34f013aeae110ecd109`.
- Debug CI remains separate: run `50541213815` passed the Android debug APK job and uploaded its artifact.

### 13.4 Phase 3

- `cargo test --workspace --all-features`: **70 passed, 0 failed**.
- `flutter test` with `MONOLITH_CORE_LIB`: **64 passed, 0 failed**.
- `tool/test_integration.sh`: **13 passed** (6 core + 7 gameplay).
- `flutter analyze`: no issues; `dart format` clean.
- `flutter build apk --debug`: pass; `tool/verify_apk.sh debug`: pass; version `0.3.0`.
- Debug APK SHA-256: `2dbf7c8ad354817e7a2ba40451ab332b123b61d88e90b35ef7795afc51c1db5c`.
- Android runtime test: not run; no KVM or physical device in this sandbox.
- Profile-mode performance: not measured.
- The Phase 3 CI and release runs are recorded in `PROGRESS.md` after they complete.

### 13.7 Phase 7

- `cargo fmt --all -- --check`: pass.
- `cargo clippy --workspace --all-targets --all-features -- -D warnings`: pass.
- `cargo test --workspace --all-features`: **85 passed, 0 failed**.
- `dart format --output=none --set-exit-if-changed lib test integration_test`: pass.
- `flutter analyze`: no issues.
- `flutter test` without the host library: **77 passed, 0 failed, 2 skipped**.
- `flutter test` with `MONOLITH_CORE_LIB`: **92 passed, 0 failed**.
- `tool/test_integration.sh`: **15 passed** (6 core + 9 gameplay).
- `python3 tools/validate_original_project.py`: `VALIDATION OK`.
- `python3 tools/extract_game_assets.py` + `git diff --exit-code -- app/assets/game`: no drift.
- `flutter build apk --debug`: pass; `tool/verify_apk.sh debug`: pass; version `0.6.0`, code `6000`; SHA-256 `0cc9b26cbb9496470a393939e06532b91e7065b518d9fb8a6b08e5163fdf9fb3`.
- `flutter build apk --release --build-name=0.6.0 --build-number=6000`: pass; `tool/verify_apk.sh release`: pass; local debug-signed SHA-256 `e49618ff68683aadd5032c1dd60daa9a59d46a7a6b1250b65d80900220034ac2`.
- CI run `50635721664`: pass. Release run `50637540717`: pass; `v0.6.0` APK checksum, signature and ABIs verified. Android runtime acceptance: pending.

### 13.8 Phase 8
- `.github/workflows/ci.yml` and `.github/workflows/release.yml`: parse as YAML.
- `bash -n tool/verify_apk.sh`: pass.
- `tool/verify_apk.sh release` against the existing `0.6.0` APK: pass with the new per-ABI `libapp.so` check.
- Monotonic version arithmetic with latest `v0.6.0` (`6000`) and current `0.7.0` (`7000`): pass.
- `python3 tools/validate_original_project.py`: pass; extracted-asset drift check: pass.
- Rust: **85 tests** pass; Flutter: **92 tests** with the host boundary; boundary: **15 tests**; analysis and format clean.
- Debug APK `0.7.0` / `7000`: pass, SHA-256 `ea8650d8deb64b3771433d8c5563b8fca6387d7ac7646cac0aa059d8bf2d4b93`.
- Local release APK `0.7.0` / `7000`: pass, debug-signed, SHA-256 `c6df8922b59263259f91f4ac64f39f12d9a7a74daa1119a61ca358d5e7ff3a73`.
- CI run `50640359798` and release run `50641943949`: pass. Downloaded `v0.7.0` APK checksum, `apksigner` v2, package, label, version, ABIs and three `libapp.so` entries verified.

### 13.9 Phase 9 (automated acceptance complete; signed `v0.8.3` published)
- Added `app/test/qa_replay_test.dart`: five real-core scripted replays for intro, combat, two-section loop, six-section chain twice and death.
- Added `rust/monolith_core/src/qa_soak.rs`: 30-minute soak, bounded entities, finite state, resident memory and a six-section two-loop case.
- Added `tool/qa_regression.sh` for the local full sequence.
- `tool/test_integration.sh` now includes the replay suite: **20 passed** (6 core + 9 gameplay + 5 replay).
- Rust: **88 tests** pass; Clippy and format clean.
- Flutter with the host library: **101 tests** pass. Without the host library: **81 passed, 3 skipped**.
- `flutter analyze`: no issues. `dart format --set-exit-if-changed`: clean.
- `python3 tools/validate_original_project.py`: `VALIDATION OK`; extracted-asset drift check: no drift.
- Release run `50675010838`: preflight passed and signed `v0.8.0` was published; universal APK SHA-256 `2646f86516a5e785b800ebc6d1b0f7d812be1ead41276db46a97dea05547e463`.
- Release run `50703362238`: preflight passed and signed `v0.8.3` was published; universal APK SHA-256 `85c1dd200e0729023c33365b3e78a05f1bc0b9f67d98b391d5694b780ca26536`. The suite includes the four background tests and the tile-order test: **103 Flutter tests**.
- Previous release run `50691173751`: signed `v0.8.2`, universal APK SHA-256 `c6c9af7ef10f4afd00078efa9bbc020b18e188541d115f4a8dd07983a2f99902`, **102 Flutter tests**.
- Previous release run `50686804770`: signed `v0.8.1`, universal APK SHA-256 `e4c8465db87931e1e4a8b4e9aa14cc908fbff0ea9841e5476d7c64cb2999cef1`, **101 Flutter tests**.
- Phase 9 device, performance, audio and side-by-side checks: not run. See `docs/QA_REPORT.md`.

Do not claim a check passed unless it is listed above with its actual result.
