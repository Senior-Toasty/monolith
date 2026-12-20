# Phase 7 — Settings, Accessibility, and Persistence

**Status: Pending. Start only after Phase 6 passes.**

## Objective

Complete player-facing settings and accessibility options, and implement only the persistence that matches the original game's design and explicitly approved scope.

## Preparation

Read repository rules and current documentation. Inspect original settings, input map, display options, and persistence behaviour. The original audit says there is no run-save system and only presentation settings persisted. Do not silently invent permanent progression or run saves.

## Scope

### Settings
- Centralise settings with typed validation and sensible defaults.
- Implement audio/music volume and mute settings.
- Implement display and visual preferences supported by the app.
- Implement control preferences and remapping where feasible.
- Persist settings reliably and handle corrupt/missing preference data.
- Ensure settings apply immediately and remain consistent after restart.

### Accessibility
- Text scaling and readable UI.
- Reduce motion, including camera shake and nonessential effects.
- Colour/contrast choices that preserve gameplay readability.
- Clear visual and audio cues for important gameplay warnings.
- Control alternatives and configurable touch controls where supported.
- Do not rely on colour or audio alone for essential information.

### Persistence
- Persist presentation and user settings.
- Decide run-state persistence only from original design and explicit repository requirements.
- If implementing checkpoint/run recovery is genuinely required, document schema, versioning, atomic writes, corruption recovery, and migration.
- Never claim a run is saved if only settings are stored.
- Avoid storing unnecessary personal data.

## Tests and validation
Test defaults, serialization, migration, corrupt data recovery, settings application, reduce-motion behaviour, control preferences, and restart persistence. If run persistence is in scope, test interruption, recovery, schema migration, and invalid save handling. Run all previous tests and CI.

## Acceptance criteria
- Settings persist and apply correctly.
- Accessibility options have real effects throughout the app.
- Essential information remains perceivable without relying on a single sensory channel.
- Persistence scope is documented accurately and matches the original design.
- Corrupt or old settings fail safely.
- No fake toggles or UI-only settings.
- All previous tests and CI pass.

Update HANDOFF.md, PROGRESS.md, ROADMAP.md, ARCHITECTURE.md, README.md, and docs/TESTING.md. Commit and push only after validation.
