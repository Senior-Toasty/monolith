# PROGRESS — Monolith

Last updated: 2026-12-19
Current phase: Phase 0 complete, pending review. Phase 1 not started.
Phase 0 content commit: `44a4627ac1f0f47ec3c01a71baf999b12454d2f4`.

## Phase status

| Phase | Name | Status |
|---|---|---|
| 0 | Audit and foundation | Complete |
| 1 | Foundation and player vertical slice | Not started |
| 2 | Sword, cleansing and core HUD | Not started |
| 3 | Enemies and hazards | Not started |
| 4 | Sections, waves, shops and progression | Not started |
| 5 | Presentation and audio | Not started |
| 6 | Android UX and platform | Not started |
| 7 | Settings, accessibility and persistence | Not started |
| 8 | Release engineering | Not started |
| 9 | QA and gameplay regression | Not started |

## Phase 0 checklist

- [x] Located the original Godot project inside `recovered-project.zip`.
- [x] Read the repository structure and all existing documentation (only a one-line README existed).
- [x] Verified the ZIP hash and integrity.
- [x] Extracted a byte-for-byte reference copy to `original-godot/`.
- [x] Inspected `project.godot`, all 54 scripts, all 38 scenes, audio buses, input map, physics layers and assets.
- [x] Documented player, controls, combat, abilities, enemies, bosses (none), health/damage/status, waves/progression/difficulty, currency/shops/upgrades, animations/VFX, audio, scenes/flow, assets/fonts/licensing, plugins/dependencies and save data.
- [x] Evaluated the Flutter + Rust architecture and the Dart–Rust boundary.
- [x] Created the six required documents.
- [x] Created the detailed original-game audit.
- [x] Created the testing strategy.
- [x] Created the CI/CD design and initial workflows.
- [x] Added the static validation tool.
- [x] Ran validation checks.
- [x] Committed Phase 0 to `main`.

## Validation results

### Static validation

Command:

```bash
python3 tools/validate_original_project.py
```

Result: **VALIDATION OK** (exit 0).

```
Monolith original-project validation
  canonical ZIP: recovered-project.zip
  SHA-256:       3dd32ff55579aa0d9c38ed6842ef7a320e9be920926dd0c3206dea79bea785d5
  ZIP entries:   619
  extracted:     619 files verified byte-for-byte
  scenes:        38
  scripts:       54
  inventory:     .gd=54, .godot=1, .import=260, .log=1, .mp3=14, .png=246, .tres=2, .tscn=38, .ttf=3
  docs:          all required Phase 0 documents present
VALIDATION OK
```

The tool also reported unreferenced assets (kept, not shipped unless a later phase opts in): `spear_floor_mark.png`, `dash_icon.png`, `doorLight.png`, `hud lantern light.png`, `light_ray.png`, `small_orb.png`, `Pixeled.ttf`, `Retro Gaming.ttf`, the three `html/` icons, `sword_hit.mp3`, `sword_hit_2.mp3`, and `theme.mp3`.

### Godot import

- Engine: Godot 3.5.3-stable official headless binary.
- Editor runs generated the missing `.import` cache; early runs reported missing `.stex`/`.mp3str` files while the scan was still running.
- Once the cache was present, a subsequent run produced **no errors** and 521 cache files.
- Conclusion: the recovered project imports cleanly in Godot 3.5.3 after the cache is generated. The missing cache is expected for a PCK recovery.

### Main scene run

- Command: headless Godot 3.5.3 with the temporary project copy.
- Duration: 15 s.
- Result: **no script errors or runtime errors** in the log.

### Runtime probes

Temporary probe scenes in a `/tmp` copy; the repository copy was not modified.

| Probe | Result |
|---|---|
| Sword slash vs Mumford | `ENEMY_HEALTH_START=5`, `ENEMY_HEALTH_AFTER=4` — damage works |
| Vertical spear vs player | `PLAYER_HEALTH_START=3`, `HEALTH=2`, `CAN_BE_HURT=False` — damage and invulnerability work |
| Currency pickup | `CURRENCY_START=0`, `CURRENCY=1`; coin still valid at frame 180 — leak confirmed |
| Beam-start effect | Freed by frame 60 — no leak |

The probes also reproduced the `GlobalStats._ready()` player-group error in isolated scenes; the main scene did not show it.

### CI

- GitHub Actions run [50525304202](https://github.com/Senior-Toasty/monolith/actions/runs/50525304202) on commit `44a4627`:
  - `Foundation / original audit`: **success** (documentation check, original-project validation, signing-material scan).
  - `Rust format, lint and tests`: success by **skip** (no `rust/Cargo.toml` yet).
  - `Dart format, analyze and tests`: success by **skip** (no `app/pubspec.yaml` yet).
  - `Dart-Rust boundary integration`: success by **skip** (no code yet).
  - `Android debug APK`: success by **skip** (no app yet).
- The skip is intentional until Phase 1 adds the code. No APK was produced.

### Builds

No Flutter, Dart, Rust, Java or Android build was run in the Phase 0 sandbox because those toolchains are not installed. Do not claim an APK or test build passed. CI is the build authority once Phase 1 lands.

## Known issues / deviations

These are original defects or decisions that need user approval. Details and evidence: `docs/ORIGINAL_GAME_AUDIT.md` §8.

1. Coin pickup node leaks (confirmed).
2. Health upgrade updates max health/HUD but not current health (static).
3. Intro area has an unreachable gate with an empty next-level path (static).
4. The triggering level block is not faded during a transition (static).
5. Cleanse progress and some camera smoothing are frame-rate dependent (static).
6. `GlobalStats._ready()` assumes a player exists (confirmed in isolated scenes).
7. `intro_combat` mood defaults to transparent black (static).
8. Mumford's stun state is unreachable (static).
9. No restart after death; no ending; no save (static).
10. Unused content: horizontal spear, checkpoint, two fonts, three audio files, stub scripts (static).
11. Asset/music/SFX licensing is unconfirmed; public release is blocked until resolved.

## Next actions

1. User reviews Phase 0 and answers the open questions in `HANDOFF.md` §6.
2. Phase 1 starts only after that review.
3. Phase 1 objectives are listed in `HANDOFF.md` §7 and `ROADMAP.md`.

## Changelog

### 2026-12-19 — Phase 0

- Audited the recovered Godot 3.5.0 project.
- Added `docs/ORIGINAL_GAME_AUDIT.md`, `docs/TESTING.md`, `docs/CI_CD.md`.
- Added `AGENTS.md`, `rulestofollow.md`, `HANDOFF.md`, `PROGRESS.md`, `ROADMAP.md`, `ARCHITECTURE.md`.
- Added `tools/validate_original_project.py`.
- Added `.github/workflows/ci.yml` and `.github/workflows/release.yml`.
- Added `.gitignore`, `.gitattributes`, updated `README.md`.
- Extracted `original-godot/` as a read-only reference.
