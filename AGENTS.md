# AGENTS.md — Monolith repository memory

This file is the first thing a coding agent should read. It records the project's current state, the rules that must not be broken, and where the source of truth lives.

## 1. What this project is

Monolith is a preservation port of an isometric 2D action game originally built in Godot 3.5. The Android application is built with Flutter (Dart) for application/UI/presentation and Rust for gameplay simulation.

The original game:
- Isometric diamond tiles, 640 × 360 base resolution.
- One player, one sword, three-hit combo, dash, cleansing shrines.
- One enemy type (Mumford), three vertical spears per attack.
- Coins from cleansing shrines; shops with damage/cleanse/health/dash upgrades.
- Seven synchronized music stems with per-section mutes.
- Looping section chain; no save, no boss, no ending, no title screen.

The full evidence is in `docs/ORIGINAL_GAME_AUDIT.md`. Do not rely on memory or assumptions when the audit has the answer.

## 2. Current status

- Phase 0 (audit and foundation) is complete.
- Phase 1A (core foundation and Android build) is complete.
- Signed release `v0.8.3` is the latest published release and contains the Phase 9 background-modulation QA build: https://github.com/Senior-Toasty/monolith/releases/tag/v0.8.3. `v0.8.2` is the previous tile-order QA release; `v0.8.1` is the visual-fidelity QA release; `v0.8.0` remains the earlier QA release.
- Signed release `v0.7.0` contains the Phase 8 release-engineering build. `v0.6.0` contains Phase 7, `v0.3.0` contains the Phase 4 gameplay slice, `v0.2.0` contains Phase 3 and `v0.1.0` predates gameplay.
- Phase 2 (sword, combat and cleansing) is complete.
- Phase 3 (enemies and hazards) is complete: Mumford idle/walk/attack AI, beam telegraphs, three vertical spears, fall damage/awaken, and two Mumford test targets in the original intro room.
- Phase 4 (sections, waves, shops and progression) is complete: six-section chain, wave spawners, shops with four upgrades, gates and run-persistent progression.
- Phase 5 (presentation and audio) is complete and CI-verified: seven-stem music, four original SFX, per-section mutes, music/effects volume controls, lighting, section particles, slash light, background placement, section fade and Bebas Neue. Device acceptance is pending.
- Phase 9 (QA and gameplay regression) automated acceptance is complete: five scripted real-core replays, `rust/monolith_core/src/qa_soak.rs` (108,000 ticks, 4.279 µs release tick, +20 KB resident), `tool/qa_regression.sh`, per-ABI release artifacts and `docs/QA_REPORT.md`. Phase 9 is **not fully accepted**: clean-device install/update, profile-mode performance, the device side-by-side comparison and art/music/SFX licensing remain open. Phase 9 is the final phase; do not create Phase 10.
- Phase 8 is complete and release-verified as `v0.7.0`. Phase 7 is published as `v0.6.0`: master/music/effects volume, mute, theme, text scale, reduce motion, high contrast, haptics and touch-control opacity, with schema-versioned JSON persistence, legacy migration and corrupt-data recovery. Android runtime acceptance is pending.
- Phase 6 (Android UX and platform) is implemented and CI-verified: immersive fullscreen, keep-awake, native Android audio focus, back-gesture pause/exit confirmation and dash/hit/hurt haptics behind a persisted setting. Android runtime acceptance is pending.
- Android runtime acceptance and profile-mode performance measurement are still pending because this sandbox has no KVM or physical device.
- `app/` contains the Flutter shell plus the game page, custom Canvas renderer, input layer, real asset pipeline and the SoLoud audio service.
- `rust/` contains a real `monolith_core` workspace: fixed-step clock, stable errors, self-test, echo, opaque `GameCore`, player/camera/room simulation, sword combo, cleansing, coins, Mumford AI, vertical spears, player health/damage/fall, one-shot presentation events and the Phase 9 soak tests.
- `flutter_rust_bridge` 2.13.0 bindings are generated and committed.
- `tool/test_integration.sh`, `tool/qa_regression.sh` and `tool/verify_apk.sh` exist and are used by CI or local QA. `verify_apk.sh` supports `debug`, `release` and `release-split <apk> <abi>`.
- Debug and release APKs build locally. Release signing was validated locally with a temporary PKCS12 keystore; `v0.2.0`, `v0.3.0`, `v0.6.0`, `v0.7.0`, `v0.8.0`, `v0.8.1`, `v0.8.2` and `v0.8.3` were built, signed, verified and published by CI. Phase 4 CI run 50568628764, Phase 5 CI run 50618996428, Phase 6 CI run 50624372003, Phase 7 CI run 50635721664 and Phase 8 CI run 50640359798 are green. Release runs 50569435929, 50637540717, 50641943949, 50675010838, 50686804770, 50691173751 and 50703362238 published `v0.3.0`, `v0.6.0`, `v0.7.0`, `v0.8.0`, `v0.8.1`, `v0.8.2` and `v0.8.3`.
- CI is configured for Rust, Dart, widget, real boundary, binding-drift and Android debug APK jobs. The emulator job is manual and advisory because GitHub-hosted Linux runners have no KVM.
- The release workflow runs on `v*` tags and manual dispatch with a `tag` input and an optional `prerelease` flag. It refuses to run when the tag does not exist or a release already exists. It publishes a universal APK, three per-ABI APKs and combined checksums.
- The playable slice has movement, dash, dash pickups, camera follow, pause, sword pickup, a three-hit combo, Mumford AI, beam telegraphs, three vertical spears, fall damage/awaken, cleansing, coins, health/damage, HUD, game over, the six-section chain, wave spawners, shops, gates, layered music, four original SFX, lighting, particles and a section fade. It has dash/hit/hurt haptics, Android audio focus, immersive mode and back-gesture pause. It has persistent presentation/accessibility settings but no controller support, right-stick aim, golden HUD snapshots or run persistence. Do not describe it as a complete game.

## 3. Read order

1. `AGENTS.md` (this file)
2. `rulestofollow.md` — hard rules
3. `ARCHITECTURE.md` — target architecture and boundary
4. `ROADMAP.md` — phases and acceptance criteria
5. `PROGRESS.md` — what is actually done
6. `HANDOFF.md` — current handoff and next steps
7. `docs/ORIGINAL_GAME_AUDIT.md` — original-game inventory
8. `docs/TESTING.md` — test requirements
9. `docs/CI_CD.md` — workflows and secrets

If these disagree, the order of precedence is: `rulestofollow.md` > `ARCHITECTURE.md` > `ROADMAP.md` > `docs/ORIGINAL_GAME_AUDIT.md` > `PROGRESS.md`/`HANDOFF.md` > this file. Fix the inconsistency in the same change.

## 4. Canonical original — do not edit

- `recovered-project.zip` is the canonical original archive.
  - SHA-256: `3dd32ff55579aa0d9c38ed6842ef7a320e9be920926dd0c3206dea79bea785d5`
  - 619 entries.
- `original-godot/` is the byte-for-byte extracted reference. It is read-only.
- Do not delete, rename, edit, reformat or "clean up" any file in `original-godot/`.
- Do not replace the ZIP. If it must change, stop and ask the user; the validation script will fail on a hash change.
- Extract assets by copying, never by modifying the source.
- Godot 3.5.0 is the original engine. Godot 3.5.3 is only a validation tool.

Validate the original at any time:

```bash
python3 tools/validate_original_project.py
```

## 5. Non-negotiable rules (summary)

The full list is in `rulestofollow.md`. The short version:

- Do not invent gameplay, content, bosses, characters, elements, meta-progression or save systems.
- Do not add placeholders, mock implementations or fake buttons.
- Do not remove existing functionality.
- Do not put gameplay rules in Dart. Rust owns the simulation.
- Do not port Godot node architecture one-to-one. Port behaviour.
- Do not ship unused fonts or unlicensed assets.
- Do not commit signing keys, passwords, tokens or keystores.
- Do not claim a build/test passed unless it actually ran.
- Phase 7 is implemented; settings are presentation-only and must remain schema-versioned and recoverable. Do not add controller support, right-stick aim, run saves, new content or new sounds without a documented plan. Haptics stay limited to dash, sword hit and player hurt behind the persisted setting.
- Use the `main` branch unless the user explicitly asks for another branch.
- Update `PROGRESS.md` and `HANDOFF.md` when work changes.
- Do not present the first playable slice as complete combat or a complete game.

## 6. Target architecture at a glance

- Flutter app shell: menus, settings, HUD, pause, game over, shop UI.
- Dart input layer: touch, keyboard/mouse, gamepad → `InputFrame`.
- Rust core: fixed 60 Hz simulation, player, sword, cleansing, Mumford, waves, sections, shops, collision, RNG, snapshots, events.
- `flutter_rust_bridge` v2: generated bindings; `GameCore.tick(InputFrame, deltaSeconds) -> GameSnapshot`.
- Custom Flutter Canvas renderer: isometric camera, Y-sort, sprite atlases, lighting blend modes, particles in Dart.
- Audio: SoLoud behind `GameAudio`, seven stems + four original SFX, section mutes, volume controls.
- Persistence: settings only. No run save.
- Android: landscape, immersive, NDK, CargoKit, split ABIs for release.
- CI: GitHub Actions is authoritative. See `docs/CI_CD.md`.

Key boundary rule: if a change can alter gameplay outcomes, it belongs in Rust and needs a Rust test. If it only changes presentation, it belongs in Dart.

## 7. Repository layout (current and target)

Current:
```
app/                              Flutter application and playable intro chamber
  assets/game/                    original player/tile/background/audio/lighting/font assets + manifests
  lib/src/app/                    theme, routes, bootstrap, startup gate
  lib/src/audio/                  GameAudio, silent test audio and SoLoud implementation
  lib/src/core/settings/          settings model, persistence, controller
  lib/src/features/home/          real core status, Play entry point
  lib/src/features/diagnostics/   self-test, echo, fixed-step probe
  lib/src/features/settings/      theme, text scale, reduce motion, audio volumes
  lib/src/features/game/          game page, HUD, pause overlay, load failure, audio lifecycle
  lib/src/game/                   boundary, assets, audio/presentation manifests, input, renderer, controls
  lib/src/rust/                   FRB-generated bindings (do not edit)
  test/                           Dart unit, widget, asset and real boundary tests
  integration_test/               Android native-core and game integration test
rust/
  Cargo.toml                      workspace
  monolith_core/src/api/core.rs   public API, snapshots and gameplay tests
  monolith_core/src/error.rs      stable CoreError codes
  monolith_core/src/sim/clock.rs  fixed-step clock and per-step callback
  monolith_core/src/sim/player.rs player movement, dash, pickups, fall, health
  monolith_core/src/sim/room.rs   analytic diamond floor test
  monolith_core/src/sim/camera.rs follow, zoom and lean
  monolith_core/src/sim/sword.rs  sword pickup, combo, slash, cleanse
  monolith_core/src/sim/shrine.rs shrine interaction, progress, reward
  monolith_core/src/sim/enemy.rs  Mumford spawn/idle/walk/attack/death AI
  monolith_core/src/sim/hazard.rs beam telegraph, vertical spear, landing and fade
  monolith_core/src/sim/rng.rs    deterministic seeded RNG
  monolith_core/src/sim/coin.rs   coin attraction, pickup and fade
  monolith_core/src/sim/collision.rs slash polygon/circle overlap
  monolith_core/src/sim/math.rs   Vec2 math
  monolith_core/src/qa_soak.rs    30-minute soak and six-section two-loop tests
  monolith_core/src/frb_generated.rs  generated bridge (do not edit)
tools/
  extract_game_assets.py          reproducible original-asset extraction
  validate_original_project.py    original ZIP/reference validation
tool/
  test_integration.sh             host Rust library + Dart boundary tests
  verify_apk.sh                   APK ABI, package, label and version checks
docs/                             audit, testing, CI/CD
original-godot/                   read-only recovered original
recovered-project.zip             canonical original archive
.github/workflows/                CI and release
```

Phase 1B added the game page, renderer, input, player simulation and asset pipeline. Phase 2 added sword, combat, cleansing, coins, health/damage, HUD and game over. Phase 3 added Mumford AI, beam telegraphs, vertical spears and fall damage. Phase 4 added the section chain, wave spawner, shops, upgrades, gates and progression. Phase 5 added the audio service, seven stems, four SFX, section mutes, volume settings, lighting, particles, slash light, background placement, section fade and Bebas Neue. The boundary must not change: gameplay rules live in Rust, presentation lives in Dart.

## 8. Commands

Available now:
```bash
# Original project
python3 tools/validate_original_project.py

# Rust
cd rust
cargo fmt --all -- --check
cargo clippy --workspace --all-targets --all-features -- -D warnings
cargo test --workspace --all-features

# Flutter
cd app
flutter pub get
dart format --output=none --set-exit-if-changed lib test integration_test
flutter analyze
flutter test

# Dart-Rust boundary (builds the host Rust library)
bash tool/test_integration.sh

# Android debug and release
cd app && flutter build apk --debug
cd app && flutter build apk --release
cd .. && bash tool/verify_apk.sh debug
cd .. && bash tool/verify_apk.sh release
```

`flutter test` uses the real host Rust library when `MONOLITH_CORE_LIB` is set; otherwise the real boundary test is skipped with an explicit reason. CI and `tool/test_integration.sh` set it. Do not add commands here that do not exist.

## 9. Testing requirements

- Every gameplay rule has a Rust unit test.
- Every screen has a Flutter widget test.
- Every boundary assumption has a real integration test; do not mock the Rust simulation.
- The real boundary test loads `libmonolith_core` and calls the generated API. Test doubles are allowed only in `test/support` for UI failure injection and must never ship.
- Use fixed seeds and fixed timestep. No wall-clock sleeps in gameplay tests.
- Add a regression test for every bug fix.
- Native changes require the Android emulator integration job or a documented manual device run.
- CI must pass before a phase is complete.
- See `docs/TESTING.md` for the full matrix.

## 10. Coding standards

Dart:
- `dart format` clean.
- `flutter analyze` clean; do not silence lints without a reason.
- Prefer small widgets and pure functions for input/render math.
- Do not hand-edit FRB-generated files (`app/lib/src/rust/`).
- Do not put gameplay constants in Dart; read them from the snapshot or shared enums.

Rust:
- `cargo fmt` clean.
- `cargo clippy -- -D warnings` clean.
- No `unsafe` unless there is no safe alternative and it is documented and tested.
- No gameplay logic in the FRB `api.rs` beyond validation and snapshot mapping.
- Use explicit units in names (`_seconds`, `_px`, `_px_per_second`).
- Keep tuning constants in `data/tuning.rs`, not scattered.
- Comments only for non-obvious invariants, workarounds, or deliberate deviations.

Assets:
- Preserve original frame order. Do not sort by filename.
- Preserve pixel-art filtering (`FilterQuality.none`).
- Do not edit source PNGs/MP3s; generate derivatives.
- Include the Bebas Neue OFL license. Do not bundle Pixeled or Retro Gaming.

## 11. Documentation maintenance

Update in the same change:
- `PROGRESS.md`: phase status, completed items, validation results, known issues.
- `HANDOFF.md`: current state, next steps, blockers, commands.
- `ARCHITECTURE.md`: any architectural decision or deviation (add an ADR row).
- `ROADMAP.md`: scope/acceptance changes.
- `docs/ORIGINAL_GAME_AUDIT.md`: new evidence or corrected findings.
- `docs/TESTING.md` / `docs/CI_CD.md`: new test layers, workflows or secrets.

Do not leave stale claims. If a build was not run, say so.

## 12. Known decisions already made

- Rust owns simulation; Dart owns presentation.
- Fixed 60 Hz step with render interpolation.
- FRB 2.13.0; typed snapshots first, binary only if measured.
- No physics engine yet. Phase 1B uses analytic floor and pickup tests in Rust; add Rapier2D only when collision needs it.
- Plain structs, no ECS initially.
- Custom Flutter Canvas renderer, not Flame (revisit with evidence).
- SoLoud (`flutter_soloud` 5.6.1) for audio; stem sync still needs a device check.
- Settings persistence only; no run save.
- Touch controls are a new input layer, not a gameplay change.
- No Godot embedding.
- No unused fonts/audio in the app bundle.
- Flutter 3.50 uses `package:material_ui/material_ui.dart`; do not reintroduce `package:flutter/material.dart`.
- `shared_preferences` stores theme, text scale, reduce motion, high contrast, master/music/effects volume, mute, haptics and control opacity as schema-versioned JSON.
- The release workflow revalidates docs, assets, bindings and tests; it rejects non-monotonic versions, commits not on `main`, existing tags/releases and tracked signing material.
- Application ID `com.seniortoasty.monolith`, display name `Monolith`, pubspec version `0.8.3+8003`; the published `v0.8.3` release uses versionCode `8003`, `v0.8.2` uses `8002`, `v0.8.0` uses `8000`, `v0.7.0` uses `7000`, `v0.6.0` uses `6000` and `v0.3.0` used `3000`. The icon is still the Flutter default.
- Release distribution publishes a universal APK (68.7 MB), per-ABI APKs (22.8–27.9 MB) and combined checksums. The size budgets are per-device APK ≤ 30 MB, universal ≤ 70 MB and AAB per-device download ≤ 15 MB. An AAB builds and measures at 13.4 MB per-device download but is not published because GitHub Releases is a sideload channel. See `docs/QA_REPORT.md` section 4.
- The gameplay boundary is `GameCore.load_room`, `tick`, `game_snapshot`, `set_paused` and `is_paused`; `advance` remains the diagnostics clock probe.
- `GameCore.tick` returns `GameSnapshot` (player, camera, pickups, sword, enemies, hazards, shrines, coins, HUD, section, one-shot events). Dart never advances gameplay rules itself.
- Game assets are copied byte-for-byte from `original-godot/` by `tools/extract_game_assets.py`; the original remains untouched.

Open decisions (see `docs/ORIGINAL_GAME_AUDIT.md` §12 and `ARCHITECTURE.md` §16):
- Asset/music/SFX licensing.
- Fix or preserve original defects.
- Restart/game-over policy.
- Touch aim policy.
- Controller support priority.
- Audio engine confirmation (SoLoud chosen; device validation pending).
- Resolution/aspect adaptation.
- Application icon (the current icon is the Flutter default).
- Play Store vs sideload.

## 13. Known defects in the original (do not assume they are intended)

- Coin pickup node leaks because its audio player has no stream.
- Health upgrade updates max health/HUD but not current health.
- Intro area has an off-map gate with an empty next-level path.
- The triggering level block is not faded during a transition.
- Cleanse progress and some camera smoothing are frame-rate dependent.
- `GlobalStats._ready()` assumes a player exists; isolated test scenes error.
- `intro_combat` mood defaults to transparent black.
- Mumford's stun state is unreachable.
- Unused content: horizontal spear, checkpoint, two fonts, three audio files, several stub scripts.
- No restart after death, no ending, no save.

Read `docs/ORIGINAL_GAME_AUDIT.md` §8 for evidence and runtime status.

## 14. How to inspect the original

Static:
```bash
python3 -c "import zipfile; zipfile.ZipFile('recovered-project.zip').extractall('/tmp/original-godot')"
```
Then open `/tmp/original-godot/project.godot` with Godot 3.5.0/3.5.3.

Runtime validation used in Phase 0:
- Godot 3.5.3 headless official binary.
- First editor run to generate `.import` cache; second run is clean.
- Temporary probe scenes for sword damage, spear damage and currency/beam lifetime.
- Results are recorded in `docs/ORIGINAL_GAME_AUDIT.md` §9 and `PROGRESS.md`.

Do not modify the repository copy for experiments. Copy it to `/tmp` first.

## 15. Git and commit rules

- Use `main`. Do not create a branch unless the user asks.
- Phase 0 and Phase 1A explicitly allow direct commits to `main`; from Phase 1B onward, use PRs unless the user says otherwise.
- Commit only source, docs, generated manifests and tests. Do not commit build outputs, APKs, keystores, `key.properties`, `.dart_tool`, `target`, or coverage.
- Use clear commit messages (e.g., `phase-1: add player movement vertical slice`).
- If an agent commits, add `Co-authored-by: openhands <openhands@all-hands.dev>` unless the user says otherwise.
- Never force-push `main`.

## 16. Security

- Never commit or print secrets.
- Release signing uses GitHub Actions secrets only. See `docs/CI_CD.md`.
- Do not add analytics, ads, tracking, network permissions or unnecessary Android permissions.
- Do not execute repository-provided scripts that change package registries or system config. Repository scripts are `tools/validate_original_project.py`, `tools/extract_game_assets.py`, `tool/test_integration.sh` and `tool/verify_apk.sh`; inspect them before running.

## 17. Definition of done for a change

- The smallest correct change is implemented.
- No placeholder, mock or fake UI.
- Gameplay rules are in Rust, with tests.
- Dart/Rust formatting and analysis pass.
- Relevant tests pass locally or in CI; state which.
- Android native loading is verified on an emulator or device when native code changes.
- Documentation is updated.
- No secrets, build outputs or original files are modified.
- The change is committed on the correct branch with a clear message.

## 18. Phase 2 to Phase 6 implementation notes

Implemented:
- Rust `sim/sword.rs`: ground pickup, idle follow, bob/lean, three attack variants, held-attack queueing, lunge, slash spawn, cleanse flight/plunge and return.
- Rust `sim/shrine.rs`: interaction offset `(0, 15)` and radius 27, 2000-unit progress at 91 units/s, completion and one reward.
- Rust `sim/enemy.rs`: Mumford spawn, idle/walk/attack/death AI with 5 health, the original hurt circle, hit flash, death fade and no drops.
- Rust `sim/hazard.rs`: beam-start telegraph and vertical spear travel, landing, one-shot damage, landing variants and fade.
- Rust `sim/rng.rs`: deterministic seeded RNG for AI state choice and spear placement.
- Rust `sim/coin.rs`: 120 px/s attraction, pickup, currency and fade without waiting for a missing sound.
- Rust `sim/collision.rs`: point-in-polygon, circle overlap and the real slash polygon test.
- Rust `sim/player.rs`: 3 health, 2 s invulnerability, death and hit-stop support.
- Dart `GameAssets`: loads `combat_manifest.json` and the extended `intro_room.json`.
- Dart `GameView`: sword, slash, Mumford, shrine, coin and cleanse-effect rendering.
- Dart `GamePage`: real health/dash/currency HUD, contextual attack/cleanse/return controls, game-over overlay and restart.
- Asset extraction: `tools/extract_game_assets.py` produces 46 player frames, 7 sword frames, 20 slash frames, 16 Mumford idle, 12 walk, 7 attack and 16 stun frames, 8 beam frames, 6 landing-effect frames, 4 landed spear variants, shrine/HUD art, gate/shop art, `sections.json` and the combat manifest without editing `original-godot/`.
- Rust `sim/wave.rs`: original 16 s spawn timer, 2 + iterations, 6-iteration growth cap, per-section caps and deterministic shuffled positions.
- Rust `api/core.rs`: `load_sections`, section transitions, gate payment/full heal/forced dash, shop proximity, `buy_upgrade`, four original upgrades with +1 price escalation and invalid-next-section protection.
- Dart `GameAssets`: parses the six-section chain, gate costs and shop positions.
- Dart `GameView` / `GamePage`: section tiles, gate button/cost frames, shop floor, section tint, gate/wave HUD and the shop overlay.
- Rust `GameEvent`/`GameEventKind`: one-shot events drained by `GameCore.tick` for sword, cleanse, coin, gate, section, hazard, shop, spawn, damage and game-over facts.
- Dart `GameAudio`: SoLoud stem mixer and SFX player; `SilentGameAudio` for tests.
- Dart `AudioManifest` / `PresentationAssets`: audio, lighting, particle and background manifests.
- Dart `GameView`: screen-space background, additive lights, section particles, slash light, section fade and reduced-motion camera shake.
- Dart `GamePage`: event-to-SFX mapping, section mute sync, pause/resume and lifecycle audio handling.
- Dart settings: theme, text scale, reduce motion, high contrast, master/music/effects volume, mute, haptics and control opacity, persisted as schema-versioned JSON in `shared_preferences`.
- Dart `GamePlatform` / `AndroidGamePlatform`: a small `MethodChannel` for audio focus, keep-awake and lifecycle; `SilentGamePlatform` in tests.
- Kotlin `MainActivity`: requests `USAGE_GAME` audio focus, abandons it on exit, sets `FLAG_KEEP_SCREEN_ON` and sends focus changes to Dart.
- Dart `GameHaptics`: `HapticFeedback` cues for dash, sword hit and player hurt, gated by the Haptics setting.
- Dart `GamePage`: immersive-sticky system UI, back-gesture pause/exit confirmation, audio-focus pause and keep-awake updates.
- Asset extraction: `audio.json`, `presentation.json`, seven stems, four SFX, four lighting textures, Bebas Neue and its OFL licence.

Known Phase 5, Phase 6 and Phase 7 limitations:
- Audio, lighting and particles have not been observed on a physical Android device.
- Stem sync, loop gaps, audio focus, headphone changes and background/resume audio are unverified on a device. Audio focus now pauses the simulation; focus gain deliberately does not auto-resume.
- Lighting is additive and approximates Godot `Light2D`; particles are deterministic points, not a GPU system.
- Only four original SFX exist and are played; coin, dash, damage, gate, shop and UI events stay silent.
- Music/SFX licensing is unresolved for public distribution.
- Stun state and the unused horizontal spear are omitted; the original has no reachable transition to stun and the horizontal spear is unused.
- The intro floor has gaps between tile islands. The original movement can dash across them; do not add invisible bridges.
- Profile-mode performance and memory are not measured.
- Settings persistence is presentation-only. Corrupt settings fall back to defaults with a warning; there is no run save.
- Control remapping and controller support are not implemented. Only control opacity is configurable.
- Android settings persistence, text scaling, high contrast and control opacity have not been observed on a device.

Phase 9 still needs (external blockers, not code defects):
- A clean-device install of `v0.8.3` and an upgrade from `v0.6.0`/`v0.7.0`/`v0.8.0`/`v0.8.1`/`v0.8.2` on a physical device or KVM runner.
- Device acceptance for the Phase 6/7 runtime features.
- Profile-mode 60 fps, process memory, audio sync and the side-by-side visual comparison.
- Art/music/SFX licensing. The universal APK/AAB decision is resolved: per-ABI APKs are published, the universal APK is the convenience artifact, and the AAB is the Play path once licensing is cleared.

Phase 6 still needed:
- A physical-device or KVM emulator run of the Android integration test.
- Audio-focus, immersive-mode, haptics and back-gesture verification on a device.
- Touch-only play across common aspect ratios and notches.
- Profile-mode frame-time, memory and 30-minute stability measurements, especially the 2000-particle hall.
- A side-by-side visual/audio comparison with the original Godot build.
- Review and acceptance before Phase 7 (superseded by the Phase 7 record).
