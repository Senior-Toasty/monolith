# Monolith Autonomous Phase Execution

## Current starting point

**Phase 9 automated acceptance is complete; signed `v0.8.3` background-modulation QA release is published and verified; `v0.8.2` is the previous tile-order QA release and `v0.8.1` is the previous visual-fidelity QA release. Phase 9 is not fully accepted: clean-device, performance and side-by-side checks need a physical device or KVM runner, and art/music/SFX licensing needs an owner decision. Phases 0 through 8 are recorded as completed implementation phases. Phase 9 is the final phase; do not create Phase 10.** Do not rerun or overwrite completed work unless a later phase discovers a concrete regression or missing prerequisite.

Read this file and the current phase prompt before starting work.

## Execution order

1. Phase 5 — Presentation and audio — complete
2. Phase 6 — Android UX and platform — complete and CI-verified
3. Phase 7 — Settings, accessibility, and persistence — complete and published as `v0.6.0`
4. Phase 8 — Release engineering — complete and published as `v0.7.0`
5. Phase 9 — QA and gameplay regression — automated acceptance complete; signed `v0.8.3` published; device and licensing acceptance blocked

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
- **Mandatory release CI policy (Phase 7 onward):** every phase ends with a successful GitHub Actions release workflow, a signed and verified APK, a published GitHub Release, and a checksum verified against the `.sha256` asset. A debug build or ordinary CI run is not a substitute. Record the workflow run URL, release URL, checksum and commit. Never fabricate workflow results. If release CI is blocked externally, document the blocker and stop before marking the phase complete.
- Never commit signing keys, credentials, Base64 secrets, or generated secrets.
- Update HANDOFF.md, PROGRESS.md, ROADMAP.md, ARCHITECTURE.md, README.md, docs/TESTING.md, docs/CI_CD.md and this file as appropriate after each phase.
- Preserve a clean, reproducible repository state at every phase boundary.

## Phase transition protocol

A phase may be marked complete only when every mandatory acceptance criterion in its prompt is satisfied, tests pass, required builds succeed, documentation is updated, and the changes are committed and pushed.

After completing a phase:
1. Write a concise completion report in HANDOFF.md.
2. Update the phase status and evidence in PROGRESS.md and ROADMAP.md.
3. Commit and push the validated changes.
4. Verify the pushed commit, the release workflow, the published release assets and the APK checksum.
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

Phase 9 automated work is complete: `docs/QA_REPORT.md` records 88 Rust tests, 103 Flutter tests, 20 boundary/replay tests, the 30-minute soak, the APK/AAB measurements and the release pipeline change. The remaining work is hardware and licensing acceptance: clean-device install/update, profile-mode performance, device visual/audio side-by-side comparison and the art/music/SFX rights decision. Do not mark Phase 9 fully accepted until those are recorded.
