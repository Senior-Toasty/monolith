# Phase 9 — QA and Gameplay Regression

**Status: Final phase. Start only after Phase 8 passes.**

## Objective

Perform a full-system gameplay, regression, platform, performance, and release-readiness pass. Fix verified defects and deliver a clearly documented test/release candidate.

## Preparation

Read all repository rules and source-of-truth documentation. Review the full commit history, all phase handoffs, outstanding risks, CI runs, and original-game audit. Build a test matrix from actual supported features and devices.

## Scope

### Full gameplay regression
Test a complete run from application launch through:
- Player movement, dash, pickups, floor/fall behaviour.
- Sword pickup, all combo stages, lunge, hitboxes, enemy damage.
- Mumford behaviours, telegraphs, spear hazards, player damage, invulnerability, death, and restart.
- Shrine cleansing, coin rewards, and currency.
- Section transitions, wave progression, enemy caps, cleanup, shops, upgrades, escalating prices, and next-level gate.
- Audio, visual effects, HUD, settings, accessibility, and persistence.
- Pause/resume, background/foreground, back navigation, touch and gamepad input.

### Regression and edge cases
- Test invalid and missing data, repeated actions, interrupted transitions, insufficient currency, duplicate reward prevention, simultaneous hazards, enemy despawn, death during transitions, and app lifecycle interruptions.
- Check for softlocks, stuck states, crashes, memory leaks, runaway entity counts, and stale entities.
- Verify that no previous phase behaviour was broken.

### Performance
- Measure profile-mode frame time, memory, startup, asset loading, and sustained gameplay on representative real Android hardware where available.
- Record device model, Android version, build type, test scenario, and measurement method.
- Do not fabricate device results. If hardware is unavailable, record the limitation and use available automated checks without calling them physical-device acceptance.

### Release candidate
- Run all Rust, Dart, Flutter, boundary, asset, and Android checks.
- Verify release signature, checksum, package identity, version, ABI contents, and install/launch where hardware permits.
- Review known licensing and attribution blockers. Do not redistribute assets whose rights are unresolved.
- Produce a final bug list prioritised by severity and fix all release-blocking defects.

## Testing evidence
For each test, record the command or manual procedure, environment, result, and relevant CI run or artifact. Distinguish passed, failed, blocked, and not run.

## Acceptance criteria
- Complete gameplay regression matrix is executed to the extent supported by available hardware.
- All release-blocking defects are fixed.
- All automated tests and required CI pass.
- Android install/launch evidence is recorded where possible.
- Performance results and hardware limitations are documented honestly.
- Asset licensing/attribution blockers are resolved or clearly prevent public distribution.
- Final release candidate APK and checksum are verified.
- HANDOFF.md, PROGRESS.md, ROADMAP.md, README.md, docs/TESTING.md, and docs/CI_CD.md accurately describe final state.

Do not claim the game is ready for public release if licensing, device acceptance, or critical QA remains blocked. Provide a final release-readiness report with known limitations and exact artifact links.
