# Monolith — Phase 9 QA Report

Status: **In progress**. Automated regression is green. Device, performance and side-by-side fidelity acceptance remain open.

Date: 2026-12-20
Build under test: `0.7.0+7000`, commit `dd22ce1` (signed release `v0.7.0`)
Reference: `docs/ORIGINAL_GAME_AUDIT.md`

## 1. Scope

Phase 9 validates the complete port against the original Godot project. It does not add gameplay. The work is split into:

1. Automated regression on the host and in CI.
2. Android clean-device install, upgrade and runtime checks.
3. Performance, memory and thermal measurement.
4. Side-by-side visual and audio comparison with the original.
5. Defect triage and a final release candidate.

## 2. Automated regression

### 2.1 Layers

| Layer | Command | Result |
|---|---|---|
| Original project and documentation | `python3 tools/validate_original_project.py` | `VALIDATION OK` |
| Asset regeneration and drift | `python3 tools/extract_game_assets.py` + `git diff --exit-code -- app/assets/game` | no drift |
| Rust formatting | `cargo fmt --all -- --check` | clean |
| Rust lint | `cargo clippy --workspace --all-targets -- -D warnings` | clean |
| Rust tests | `cargo test --workspace` | 85 passed |
| Dart formatting | `dart format --output=none --set-exit-if-changed lib test integration_test` | clean |
| Dart analysis | `flutter analyze` | no issues |
| Flutter tests without host library | `flutter test` | 77 passed, 3 skipped |
| Flutter tests with host library | `MONOLITH_CORE_LIB=... flutter test` | 96 passed |
| Dart–Rust boundary and replay | `tool/test_integration.sh` | 19 passed |
| CI on commit `8367296` | run `50647094761` | all required jobs passed; replay tests confirmed in the integration log |

`tool/qa_regression.sh` runs the same local sequence. `tool/qa_regression.sh full` also builds the host Rust library and runs the real boundary and replay tests.

### 2.2 Scripted replay suite

`app/test/qa_replay_test.dart` drives the real Rust `GameCore` through fixed 60 Hz timelines and fixed seeds. It does not mock gameplay.

Covered replays:

- **Intro:** sword pickup, dash pickup, dash, return to shrine, cleanse start, cleanse completion, coin spawn and collection.
- **Combat:** repeated attack input resolves the three-hit combo plus a follow-up, emits at least four `SwordHit` events, emits one `EnemyDefeated` event and leaves no enemy entity.
- **Section loop:** ten transitions across two sections. Every transition clears enemies, coins, spears, telegraphs and slashes; all positions and velocities remain finite.
- **Death:** a lethal hit emits exactly one `GameOver` event, remains dead, and does not re-emit on later ticks.

Existing boundary tests already cover movement, pause, gate payment, shop purchase, Mumford telegraphs, three spears, invulnerability, fall damage, shrine cleansing and reset.

### 2.3 Determinism and bounds

The replay suite uses fixed seeds and asserts:

- finite player and camera positions;
- finite enemy positions and health;
- one `EnemyDefeated` and one `GameOver` event per event;
- transient arrays bounded or empty after transitions;
- section index sequence exactly `[1, 0, 1, 0, 1, 0, 1, 0, 1, 0]` for the two-section loop.

## 3. Findings

### QA-F1 — Three-hit combo does not kill a full-health Mumford

The original damage values are `1.0`, `1.5 × damage_power` and `2.0`. With the starting `damage_power = 1.0`, a full combo deals `4.5` damage. Mumford has `5` health. A full-health Mumford therefore survives with `0.5` health and needs a fourth hit.

This matches the original arithmetic. The Phase 9 plan text that said “three-hit combo kills a Mumford” was inaccurate and has been corrected in `docs/TESTING.md`. The replay asserts four hits and one death. No gameplay change is proposed.

### QA-F2 — Health upgrade raises the cap only

The original `GlobalStats._increase_max_health()` raises `max_health` and updates the HUD, but does not raise `GlobalStats.health`. The port preserves this. A health purchase can therefore leave current health below the new maximum. This is recorded as preserved behavior, not a regression.

### QA-F3 — Original coin pickup leak

The original coin has no audio stream assigned, so `yield(sound, "finished")` never resumes and the coin node stays alive. The port uses an explicit fade/active lifetime and the replay collects the coin without an entity leak. This is an intentional fix, already recorded in the audit.

### QA-F4 — Cleanse rate normalization

The original adds cleanse progress per rendered frame. The port normalizes progress to 60 Hz, so the duration is stable across frame rates. This is a documented deviation, not a defect.

### QA-F5 — Device acceptance has not run

No physical Android device or KVM runner is available in this environment. The clean-device install, upgrade-over-`v0.6.0`, audio focus, haptics, safe-area, thermal and 30-minute soak checks remain open. They are release blockers for Phase 9 acceptance, not evidence of a failure.

### QA-F6 — Distribution and licensing remain open

The release pipeline publishes a universal APK. There is no AAB/Play Store path. Music and SFX licensing is unresolved, so public distribution is blocked until the owner resolves it. These are project decisions, not code defects.

## 4. Device and manual checklist

Record each result with device model, Android version, build number and observation. Do not mark an item passed without a device run.

### Install and lifecycle

- [ ] Install `v0.7.0` on a clean device.
- [ ] Upgrade from `v0.6.0` without uninstalling; confirm settings survive.
- [ ] Cold start, background, foreground and process death.
- [ ] Back gesture opens pause; resume returns to play.
- [ ] Immersive mode hides system bars and restores them on exit.

### Gameplay

- [ ] Intro: move, dash pickup, sword pickup, dash, cleanse, coin, first gate.
- [ ] Combat: three-hit combo plus follow-up kills a Mumford.
- [ ] Damage: hit flash, hit-stop, 2 s invulnerability, no double hit.
- [ ] Fall: respawn at the last safe position, lose 1 health, `awaken`.
- [ ] Death: game-over overlay, restart policy.
- [ ] Shop: buy each upgrade; verify price, effect and currency.
- [ ] Full six-section loop, twice; verify no duplicate geometry or enemies.
- [ ] Gate payment, full heal and forced dash.
- [ ] Pause/resume during combat and cleansing.

### Input and presentation

- [ ] Touch-only play across a full loop.
- [ ] Keyboard/mouse play (if supported by the target device).
- [ ] Controller play (if supported).
- [ ] Aim behavior with mouse and right stick.
- [ ] Landscape, notch and safe-area layout.
- [ ] Text scale and high contrast.
- [ ] Reduced motion removes camera shake.
- [ ] Control opacity persists.

### Audio

- [ ] Seven stems stay synchronized for one full loop.
- [ ] Section mutes match the original.
- [ ] Music/effects volume and mute persist across restart.
- [ ] Audio focus loss pauses; focus gain behavior is recorded.
- [ ] Headphone connect/disconnect.
- [ ] No clipping or delayed SFX.

### Visual and performance

- [ ] Side-by-side comparison with the original Godot build.
- [ ] Lighting, slash light, particles and background gradient.
- [ ] 60 fps sustained on the reference device.
- [ ] No jank during section transitions.
- [ ] `hall_section_2` with 2000 particles stays within budget.
- [ ] Memory below 200 MB peak and stable over 30 minutes.
- [ ] Thermal throttling recorded.
- [ ] Entity, audio voice and snapshot sizes stable over the soak.
- [ ] Release APK signature, version and checksum rechecked.

## 5. Performance plan

Use `flutter run --profile` on a mid-range physical device.

Record:

- frame build and raster time;
- worst frame during a section transition;
- memory at start, after 5 minutes, after 15 minutes and after 30 minutes;
- battery and thermal state;
- particle count and active audio voices;
- snapshot entity counts.

Targets from `docs/TESTING.md`:

- gameplay tick under 2 ms average on CI hardware;
- snapshot serialization under 0.5 ms;
- 60 fps sustained on the reference device;
- memory below 200 MB peak and stable over 30 minutes;
- universal APK below 60 MB (current `v0.7.0` is about 68.7 MB, so this target is not met).

The APK-size target needs an explicit decision: split APKs, an AAB, or an adjusted budget. It is not silently waived.

## 6. Acceptance tracking

| Criterion | Status |
|---|---|
| All automated tests pass | Pass on host; CI must confirm the Phase 9 commit |
| No P0/P1 defects | No P0/P1 found in automated coverage; device triage pending |
| 60 fps on reference device | Not measured |
| Memory stable over 30 minutes | Not measured |
| Gameplay matches within documented tolerances | Automated rules pass; manual comparison pending |
| Release APK installs and runs on a clean device | Not run |
| Documentation reflects final state | In progress |

## 7. How to reproduce

```bash
cd /workspace/project/monolith
source /workspace/toolchains/env.sh
tool/qa_regression.sh full
```

For the Android debug artifact, use the `CI / android-debug` workflow artifact. For the signed release, use the `Release` workflow and verify:

```bash
sha256sum -c Monolith-v0.7.0-release.apk.sha256
apksigner verify --verbose --print-certs Monolith-v0.7.0-release.apk
aapt dump badging Monolith-v0.7.0-release.apk
```

## 8. Exit criteria

Phase 9 can close only when:

- automated tests are green in CI;
- a clean-device install and `v0.6.0` upgrade have passed;
- the full loop has been played twice on a device;
- no P0/P1 defects remain;
- performance and memory targets are met or explicitly re-baselined;
- the release candidate is signed, verified and installable;
- licensing and the APK/AAB distribution decision are resolved;
- `PROGRESS.md`, `HANDOFF.md`, `ROADMAP.md` and this report reflect the result.
