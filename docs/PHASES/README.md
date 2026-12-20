# Monolith Autonomous Phase Execution

## Current starting point

**Phase 4 implementation is complete, CI-verified and published as `v0.3.0`; Android device acceptance remains, then resume at Phase 5.** Phases 0, 1A, 1B, 2, 3 and 4 are recorded as completed implementation phases in the current repository documentation. Do not rerun or overwrite them unless a later phase discovers a concrete regression or missing prerequisite.

Read this file and the current phase prompt before starting work.

## Execution order

1. Phase 5 — Presentation and audio
2. Phase 6 — Android UX and platform
3. Phase 7 — Settings, accessibility, and persistence
4. Phase 8 — Release engineering
5. Phase 9 — QA and gameplay regression

Historical prompt records for Phases 0–3 are retained in this directory for traceability only.

## Mandatory operating rules

- Work directly on main. Do not create branches.
- Read AGENTS.md, rulestofollow.md, HANDOFF.md, PROGRESS.md, ROADMAP.md, ARCHITECTURE.md, and the relevant docs before each phase.
- Inspect the current implementation and Git state before editing.
- Treat original-godot/ and docs/ORIGINAL_GAME_AUDIT.md as the source of truth for migrated mechanics and assets.
- Preserve working features. Do not replace existing systems wholesale or silently remove behaviour.
- Rust remains authoritative for simulation, game rules, collision, combat, progression, currency, and persistent run state. Dart/Flutter handles input, presentation, and platform UI.
- No fake buttons, placeholder mechanics, mock success paths, or invented original-game values.
- Implement the current phase, not future phases. Respect the phase boundaries.
- Add tests for every meaningful behaviour and retain all earlier tests.
- Run formatting, linting, unit tests, boundary tests, asset validation, and Android builds relevant to the change.
- Fix failures at their root cause. Never suppress a test or report a check as passed unless it actually ran and passed.
- Commit in logical, descriptive commits. Push to main only after local validation succeeds. Never force-push or rewrite history.
- Never commit signing keys, credentials, Base64 secrets, or generated secrets.
- Update HANDOFF.md, PROGRESS.md, ROADMAP.md, and ARCHITECTURE.md as appropriate after each phase. Update testing and CI documentation when their procedures change.
- Preserve a clean, reproducible repository state at every phase boundary.

## Phase transition protocol

A phase may be marked complete only when every mandatory acceptance criterion in its prompt is satisfied, tests pass, required builds succeed, documentation is updated, and the changes are committed and pushed.

After completing a phase:
1. Write a concise completion report in HANDOFF.md.
2. Update the phase status and evidence in PROGRESS.md and ROADMAP.md.
3. Commit and push the validated changes.
4. Verify the pushed commit and relevant GitHub Actions runs.
5. Begin the next numbered phase automatically.

Do not wait for user confirmation between phases when all criteria pass.

## Blocker protocol

Stop automatic progression only for a genuine blocker that cannot be resolved safely without user input, such as missing credentials, a required product decision, unavailable hardware needed for acceptance, or unresolved legal/licensing permission.

When blocked:
- Finish all safe, independent work in the current phase.
- Do not mark the phase complete.
- Record the exact blocker, evidence, attempted remedies, and the smallest user decision needed.
- Do not start later phases if doing so would depend on the blocked work.
- Continue only with independent tasks that cannot compromise the blocked phase.

## Starting instruction

Phase 4 is implemented; read HANDOFF.md and PROGRESS.md for its evidence and remaining CI/device checks. The next implementation phase is Phase 5 (presentation and audio), followed by Phase 6, Phase 7, Phase 8, and Phase 9 in order.
