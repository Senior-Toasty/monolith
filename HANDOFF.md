# HANDOFF — Monolith Phase 0

Date: 2026-12-19
Phase: 0 — Audit and foundation
Status: Complete, pending user review. Phase 1 has not started.

## 1. What was done

- Located the original Godot project inside `recovered-project.zip` (the repository had no other project path).
- Verified the ZIP:
  - SHA-256 `3dd32ff55579aa0d9c38ed6842ef7a320e9be920926dd0c3206dea79bea785d5`
  - 619 entries
  - GDRE Tools v2.7.4 recovery report: Godot 3.5.0, 673 files verified/extracted, 54 scripts decompiled, 0 failures.
- Extracted a byte-for-byte reference copy to `original-godot/` and left the ZIP untouched.
- Read `project.godot`, all 54 GDScript files, all 38 scenes, the audio bus layout, the input map, the physics layers and the asset inventory.
- Imported the project in Godot 3.5.3 headless. Editor runs generated the missing `.import` cache; once present, a run was clean.
- Ran the main scene headless for 15 s with no script/runtime errors.
- Ran temporary runtime probes:
  - Sword slash: Mumford health 5 → 4 (damage works).
  - Vertical spear: player health 3 → 2, invulnerability applied (damage works).
  - Currency pickup: currency 0 → 1; coin node still alive after 180 frames (leak confirmed).
  - Beam-start effect: freed by frame 60 (no leak).
- Wrote the six required documents plus the detailed audit, testing strategy and CI/CD documentation.
- Added a static validation tool and initial GitHub Actions CI/release workflows.
- Did not start any gameplay implementation.
- Pushed the Phase 0 content commit (`44a4627`) to `main`. CI run [50525304202](https://github.com/Senior-Toasty/monolith/actions/runs/50525304202) passed the foundation job; the code jobs skipped by design because `app/` and `rust/` do not exist yet.

## 2. What exists now

```
recovered-project.zip            canonical original (read-only)
original-godot/                  extracted reference (read-only)
AGENTS.md                        repository memory
rulestofollow.md                 mandatory rules
HANDOFF.md                       this file
PROGRESS.md                      status and validation results
ROADMAP.md                       phases 0–9
ARCHITECTURE.md                  target Flutter + Rust architecture
docs/ORIGINAL_GAME_AUDIT.md      full original-game inventory
docs/TESTING.md                  test strategy
docs/CI_CD.md                    workflows, secrets, release process
tools/validate_original_project.py
.github/workflows/ci.yml
.github/workflows/release.yml
.gitignore, .gitattributes
README.md
```

## 3. What does not exist

- No `app/` Flutter project.
- No `rust/` crate.
- No FRB-generated bindings.
- No `tool/test_integration.sh`.
- No APK, signed or unsigned.
- No release keystore or GitHub Actions secrets.
- No title screen, settings, touch controls, renderer or game code.
- No application ID/display name/icon decision.
- No asset atlas/manifest or section JSON yet.

Do not describe any of these as working.

## 4. Key findings

Original game:
- Godot 3.5.0, 640 × 360, isometric diamond tiles on a 32 × 16 grid.
- One main scene (`levels/test_level.tscn`), two autoloads (`GlobalStats`, `PlayerHud`).
- One player, one sword, three-hit combo, dash, cleanse, return sword.
- One enemy (Mumford), three vertical spears per attack; no boss.
- Coins from cleansing shrines; four shop upgrades with escalating prices.
- Seven synchronized music stems with per-section mutes.
- Looping section chain; no save, no ending, no title screen, no mobile input.
- 246 PNGs, 14 MP3s, 3 TTFs; only Bebas Neue is used.
- No plugins or external dependencies.

Defects/decisions:
- Coin pickup leaks because its audio player has no stream (runtime confirmed).
- Health upgrade changes max health/HUD but not current health (static).
- Intro area has an off-map gate with an empty next-level path.
- The triggering level block is not faded during a transition.
- Cleanse progress and some camera smoothing are frame-rate dependent.
- `GlobalStats._ready()` assumes a player exists; isolated test scenes error.
- `intro_combat` mood defaults to transparent black.
- Mumford's stun state is unreachable.
- No restart after death; no ending.
- Unused content: horizontal spear, checkpoint, two fonts, three audio files, stub scripts.

See `docs/ORIGINAL_GAME_AUDIT.md` §8–§9 for evidence.

## 5. Decisions made in Phase 0

- Rust owns the authoritative simulation; Dart owns application/UI/presentation.
- Fixed 60 Hz simulation with render interpolation.
- `flutter_rust_bridge` v2; typed snapshots first, binary only if measured.
- `rapier2d` for collision.
- Plain structs, no ECS initially.
- Custom Flutter Canvas renderer; no Flame initially.
- SoLoud for audio, behind an `AudioService`; validate stem sync.
- Settings persistence only; no run save or meta-progression.
- Touch controls are a new input layer, not a gameplay rules change.
- No Godot embedding, no second engine.
- No unused fonts/audio in the app bundle.

Full rationale and alternatives: `ARCHITECTURE.md` §15 (ADR table).

## 6. Open questions / blockers

Blocking a public release:
- Asset/music/SFX licensing. The repository has no license. Bebas Neue is OFL; Pixeled is non-commercial; Retro Gaming is all rights reserved (both unused). Confirm rights for the art, music and SFX.

Need user decisions before Phase 2/3:
- Fix or preserve the coin leak, health-upgrade mismatch, unreachable intro gate, lingering old block, forced-dash material bug.
- Add a restart button to game over, or preserve "restart the app".
- Touch aim policy: right stick vs movement/auto-aim.
- Controller support priority.
- Audio engine confirmation (SoLoud vs audioplayers) and whether to add a coin SFX.
- Keep 640 × 360 letterbox or adapt HUD to modern aspect ratios.
- Settings scope and accessibility options.
- Application ID, display name, icon, versioning, signing ownership.
- Distribution: Google Play or sideload.

## 7. Exact objectives for Phase 1

Do not start until Phase 0 is reviewed.

1. Create `app/` from a Flutter stable template:
   - Landscape, immersive, Android host.
   - Title screen with real Play and Settings entry points.
   - Game page, pause overlay.
   - Pin Flutter version in `.flutter-version`.
2. Create `rust/` workspace with `monolith_core`:
   - `GameHandle`, fixed 60 Hz accumulator, seeded RNG.
   - Player movement/dash, camera follow, snapshot.
   - `data/tuning.rs` with the audit values.
   - Pin Rust in `rust-toolchain.toml`.
3. Integrate `flutter_rust_bridge` v2:
   - Generate bindings; commit generated files; do not hand-edit.
   - `tick(InputFrame) -> RenderSnapshot`.
4. Build the asset pipeline:
   - Extract player animations from `main_player.tscn` preserving frame order.
   - Extract one real room into JSON.
   - Load original tile/player art.
5. Implement the custom Canvas renderer:
   - Isometric camera, Y-sort, sprite animation, pixel filtering.
   - Snapshot interpolation.
6. Implement input:
   - Touch joystick + dash button.
   - Keyboard/mouse for dev.
   - Same `InputFrame` for both.
7. Implement `tool/test_integration.sh`:
   - Build host Rust lib, load it from Dart, run 600 ticks, assert movement/dash.
8. Activate CI:
   - Rust, Flutter, integration and Android debug jobs.
   - Debug APK uploaded as an artifact.
9. Validate on Android:
   - Install debug APK on a physical device and an emulator.
   - Move, dash, pause, resume.
   - Profile mode: 60 fps on a mid-range device.
10. Update `PROGRESS.md`, `HANDOFF.md`, `ARCHITECTURE.md` with actual commands and measurements.

Acceptance criteria for Phase 1 are in `ROADMAP.md`.

## 8. Environment notes

Phase 0 sandbox:
- Python 3 available.
- Godot 3.5.3 headless downloaded to `/tmp` for validation only.
- Flutter, Dart, Rust, Cargo, Java and the Android SDK are **not** installed.
- Therefore no Flutter/Rust/Android build was run locally. CI is the build authority.

To reproduce Phase 0 validation:
```bash
python3 tools/validate_original_project.py
```
Godot runtime probes (optional, requires Godot 3.5.3):
1. Copy `original-godot/` to `/tmp`.
2. Run the headless editor until the `.import` cache is generated (it may take more than one run); then confirm a clean run.
3. Use temporary probe scenes for sword damage, spear damage, currency/beam lifetime.
4. Do not modify the repository copy.

## 9. Validation status

- `python3 tools/validate_original_project.py`: see `PROGRESS.md` for the recorded result.
- Godot import: clean after cache generation.
- Main scene headless: 15 s, no errors.
- Runtime probes: sword damage works; spear damage works; coin leak confirmed; beam freed.
- No APK built; no Flutter/Rust tests run; no release.

## 10. Handoff checklist

- [x] Original located, hashed and extracted.
- [x] Full audit documented.
- [x] Architecture documented.
- [x] Six required documents exist.
- [x] Roadmap and testing strategy documented.
- [x] CI/CD design and initial workflows added.
- [x] Phase 0 validation run.
- [x] Phase 0 committed to `main`.
- [ ] User review of Phase 0.
- [ ] User decisions on licensing, bug policy, touch controls and release identity.
- [ ] Phase 1 started.
