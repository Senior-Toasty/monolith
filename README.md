# Monolith

Monolith: a 2D action roguelite for Android, built with Flutter (Dart) and Rust.

This repository is a preservation port of the original Godot 3.5 game recovered in `recovered-project.zip`. The original is an isometric sword-and-cleansing action game: three-hit combo, dash, cleansing shrines, one enemy type, shops with four upgrades, layered music, and a looping section flow. It has no save system, no boss, and no ending.

## Status

**Phase 0 — audit and foundation — complete.** No Flutter, Dart, Rust or Android application code exists yet. Phase 1 has not started.

The Phase 0 deliverable is the documented understanding of the original game, the Flutter + Rust architecture, the migration roadmap, the testing strategy, and the GitHub Actions CI/CD design.

## Documentation

Read in this order:

1. [`AGENTS.md`](AGENTS.md) — repository memory and instructions for future coding agents.
2. [`rulestofollow.md`](rulestofollow.md) — non-negotiable engineering rules.
3. [`ARCHITECTURE.md`](ARCHITECTURE.md) — target Flutter + Rust architecture and Dart–Rust boundary.
4. [`ROADMAP.md`](ROADMAP.md) — phases, scope, tests and acceptance criteria.
5. [`PROGRESS.md`](PROGRESS.md) — current status and validation results.
6. [`HANDOFF.md`](HANDOFF.md) — what exists, what does not, and what to do next.
7. [`docs/ORIGINAL_GAME_AUDIT.md`](docs/ORIGINAL_GAME_AUDIT.md) — complete original-game inventory and evidence.
8. [`docs/TESTING.md`](docs/TESTING.md) — test layers and requirements.
9. [`docs/CI_CD.md`](docs/CI_CD.md) — workflows, signing secrets and repository configuration.

## Repository layout

```
recovered-project.zip   canonical original Godot project (read-only)
original-godot/         extracted, byte-for-byte reference copy (read-only)
docs/                   audit, testing, CI/CD
tools/                  validation and migration tooling
.github/workflows/      GitHub Actions CI/CD
```

The target application layout (`app/`, `rust/`, `tool/`) is defined in `ARCHITECTURE.md` and will be created in Phase 1.

## Original project

- Godot 3.5.0, recovered with GDRE Tools v2.7.4.
- 619 files: 54 scripts, 38 scenes, 246 PNGs, 14 MP3s, 3 fonts.
- Canonical ZIP SHA-256: `3dd32ff55579aa0d9c38ed6842ef7a320e9be920926dd0c3206dea79bea785d5`.

Validate the archive and extraction:

```bash
python3 tools/validate_original_project.py
```

## Build and test

There is no application to build yet. Once Phase 1 lands, CI will run formatting, analysis, Rust tests, Dart tests, the Dart–Rust boundary test, and the Android debug build. The exact commands and required GitHub secrets are in `docs/CI_CD.md`.

## Licensing

The recovered project contains no license or attribution file. The art, music and sound effects must not be redistributed publicly until ownership/licensing is confirmed. The only font cleared for use is Bebas Neue (SIL Open Font License 1.1); `Pixeled.ttf` (non-commercial) and `Retro Gaming.ttf` (all rights reserved) are unused and must not be shipped.

## Current limitations

- No application code, APK, signing keys or release exists.
- The original game has known defects (coin leak, health-upgrade mismatch, unreachable intro gate, no restart, no ending). These are documented in the audit and require decisions before implementation.
