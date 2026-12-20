# Phase 4 — Sections, Waves, Shops, and Progression

**Status: Implemented, CI-verified and included in signed release `v0.3.0`. Android device runtime acceptance remains. Historical record only; do not rerun automatically.**

## Objective

Migrate the original game's section chain, room transitions, wave spawner, shops, upgrades, next-level gate, and progression into the existing Flutter + Rust architecture. This is implementation work, not a planning-only exercise.

## Mandatory preparation

1. Read AGENTS.md, rulestofollow.md, HANDOFF.md, PROGRESS.md, ROADMAP.md, ARCHITECTURE.md, docs/ORIGINAL_GAME_AUDIT.md, docs/TESTING.md, and docs/CI_CD.md.
2. Inspect original Godot section scenes, scripts, resources, spawn points, shop data, upgrade data, and transition logic.
3. Inspect the completed Phase 1B, 2, and 3 implementations and their tests.
4. Inspect the current Git state and latest CI results.
5. Resolve discrepancies between this prompt and the source-of-truth repository documentation before implementation. Never assume mechanics.

## 1. Reproducible section data

- Convert original section/room scenes into reproducible JSON or another established data format.
- Preserve original layouts, tile references, spawn points, enemy spawn positions, gates, shop locations, and section ordering.
- Extend the existing asset/data extraction tooling rather than manually duplicating source data.
- Keep original-godot/ unchanged.
- Validate schemas, references, and extraction determinism.

## 2. Section loading and transitions

Implement additive section loading using the existing room and Rust APIs.

- Section definitions and ordering.
- Room/section transitions and transition state.
- Player spawn and camera/mood changes as supported by original data.
- Cleanup of enemies, hazards, projectiles, effects, and room-scoped entities.
- Correct preservation/reset of player health, dash charges, currency, upgrades, and other run state according to original rules.
- Prevent duplicate loading, stale entities, invalid transitions, and softlocks.

## 3. Original wave spawner

Recover the original wave system's timing, counts, enemy cap, spawn selection, and shuffled spawn positions from source scenes/scripts.

Implement:
- Wave definitions and sequence.
- Spawn timing and pacing.
- Enemy composition and per-wave counts.
- Spawn-position selection and deterministic shuffling where appropriate.
- Active enemy cap.
- Wave start, completion, and transition conditions.
- Correct handling of enemies that die, despawn, or become invalid.
- Prevention of duplicate or premature wave completion.

Wave state and spawning decisions must be authoritative in Rust. Do not hardcode wave data in Flutter widgets.

## 4. Shops and upgrades

Implement the original shop system, including the original four upgrades and escalating prices.

- Shop availability and entry/exit.
- Original inventory and upgrade definitions.
- Original prices and price escalation.
- Purchase validation and atomic currency deduction.
- Insufficient-currency feedback.
- Upgrade effects applied to actual Rust gameplay statistics.
- Correct stacking, replacement, limits, and persistence scope.
- Prevent duplicate purchases, duplicate rewards, and currency exploits.
- Ensure every displayed purchase option performs a real transaction.

Do not invent upgrade effects or values. Recover them from original game data and document any genuinely ambiguous behaviour.

## 5. Next-level gate and progression

Implement the original next-level gate and its currency cost.

- Gate availability conditions.
- Cost validation.
- Currency deduction.
- Successful transition to the next section.
- Insufficient-currency handling.
- Invalid/missing next-section handling.
- Correct completion and failure states where supported by the original game.

## 6. Preserve earlier gameplay

Mumford, spear hazards, sword combat, shrines, coins, health, dash, and camera behaviour must continue working inside progressed sections. Do not regress or simplify Phase 1B–3 mechanics.

## 7. Architecture

Rust remains authoritative for section state, wave state, spawning, shop transactions, upgrade effects, currency, progression, cleanup, and game rules.

Maintain the established boundary:

Dart InputFrame → Rust GameCore.tick() → Rust simulation → GameSnapshot → Dart renderer

Flutter renders snapshots and sends explicit player choices/actions through the API. Do not duplicate progression rules in Dart or create a second game engine.

## 8. Tests

Add Rust tests for:
- Section data validation and ordering.
- Section loading and transitions.
- Spawn positions.
- Entity and hazard cleanup.
- Wave timing, counts, enemy cap, and spawn selection.
- Wave completion and duplicate prevention.
- Shop availability and entry/exit.
- Original upgrade definitions and escalating prices.
- Successful and rejected purchases.
- Upgrade effects and stacking rules.
- Next-level gate conditions and currency cost.
- Currency conservation and duplicate reward prevention.
- State preservation across transitions.

Add Dart tests for presentation and input. Extend the real Dart–Rust boundary tests to cover at least one complete section transition and a real shop purchase with an upgrade effect.

Keep all existing Phase 1B, Phase 2, and Phase 3 tests passing.

## 9. Validation and builds

Run:
- Original-project validation.
- Reproducible asset/section data extraction and drift checks.
- Rust format, Clippy with warnings denied, and all Rust tests.
- Dart format, Flutter analysis, and all Flutter tests.
- Generated binding drift check if the API changes.
- Real Dart–Rust integration tests.
- Android debug APK build and verification.
- Android release build where signing is configured.

Fix failures at their root cause. Do not suppress tests or claim unrun checks passed.

## 10. Documentation and delivery

Update HANDOFF.md, PROGRESS.md, ROADMAP.md, and ARCHITECTURE.md. Update README.md, docs/TESTING.md, and docs/CI_CD.md if needed.

Work directly on main. Commit in logical units and push only after validation succeeds. Never force-push or commit secrets.

## Acceptance criteria

Phase 4 is complete only when:
1. Original section data is reproducibly converted and validated.
2. Sections load and transition correctly.
3. The original wave spawner works with original timing, counts, cap, and spawn selection.
4. Shops function with the original four upgrades and escalating prices.
5. Upgrade purchases change real Rust gameplay behaviour.
6. The next-level gate enforces the original currency cost.
7. Cleanup and run-state preservation are correct.
8. A boundary test covers a section transition and shop purchase.
9. All earlier tests remain green.
10. Android builds and required CI pass.
11. Documentation and Git history accurately reflect the implementation.

Report actual changed files, commands, test counts, CI links, APK artifacts, commit hashes, and remaining limitations. Do not mark the phase complete if core progression remains a placeholder.
