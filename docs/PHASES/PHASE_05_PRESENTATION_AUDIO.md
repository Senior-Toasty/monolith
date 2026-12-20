# Phase 5 — Presentation and Audio

**Status: Pending. Start only after Phase 4 passes.**

## Objective

Complete the original game's presentation and audio layer without changing gameplay rules or inventing new mechanics.

## Preparation

Read the repository rules and current handoff/progress/roadmap/architecture. Inspect the original Godot lighting, shaders/materials, particles, animation timing, camera effects, audio buses, music stems, sound effects, and event triggers. Check licensing and provenance before bundling or redistributing assets.

## Scope

### Visual presentation
- Reproduce original lighting, colour modulation, mood changes, and section-specific presentation where recoverable.
- Implement original particles, impact effects, cleansing effects, enemy defeat effects, and other existing VFX.
- Improve animation transitions and layering while preserving original frame order and pixel-art filtering.
- Ensure camera shake and hit feedback remain driven by Rust snapshots/events and are not duplicated.
- Keep effects bounded and performant.

### Audio
- Extract and validate original music stems and sound effects.
- Implement the original layered music/stem synchronisation and section chain.
- Add gameplay SFX for sword pickup, attacks, hits, enemy actions, spears, cleansing, coins, shops, transitions, and UI where original sounds exist.
- Implement audio buses, volume controls, mute behaviour, and lifecycle handling.
- Avoid overlapping/restarting loops incorrectly and prevent audio leaks.
- Keep audio presentation in Flutter/platform audio layers; gameplay events originate from authoritative game state.
- Do not use unlicensed replacement audio or copy third-party assets without permission.

### Quality
- Add graceful handling for missing/unsupported audio assets.
- Ensure reduce-motion settings are respected by visual effects.
- Avoid expensive per-frame work and unnecessary allocations.
- Keep gameplay simulation deterministic and independent of audio playback.

## Tests and validation
Add tests for asset manifests, audio event mapping, music state transitions, volume/mute settings, effect triggers, and reduce-motion behaviour. Run all prior tests, format/lint/analyze, integration tests, asset validation, and Android builds.

## Acceptance criteria
- Original intended presentation and audio systems are implemented to the extent supported by source assets and licensing.
- All audio triggers are connected to real game events.
- No gameplay rule is moved into the presentation layer.
- Missing assets fail gracefully.
- Reduce-motion and audio settings work.
- Performance does not regress materially.
- All previous phase tests and CI pass.

Update HANDOFF.md, PROGRESS.md, ROADMAP.md, ARCHITECTURE.md, README.md, and relevant testing documentation. Commit and push only after validation.
