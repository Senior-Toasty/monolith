# rulestofollow.md — Monolith engineering rules

These rules are mandatory. They override convenience, speed and personal preference. If a rule conflicts with a user instruction, stop and ask; do not silently choose.

## 1. Source of truth and precedence

1. The user's explicit instruction for the current task.
2. This file.
3. `ARCHITECTURE.md`.
4. `ROADMAP.md`.
5. `docs/ORIGINAL_GAME_AUDIT.md` (what the original actually does).
6. `docs/TESTING.md` and `docs/CI_CD.md`.
7. `PROGRESS.md` and `HANDOFF.md`.
8. `AGENTS.md` (orientation and memory).

If documents disagree, fix the inconsistency in the same change. Do not leave two truths.

## 2. Preserve the original

- `recovered-project.zip` is canonical and immutable.
  - SHA-256: `3dd32ff55579aa0d9c38ed6842ef7a320e9be920926dd0c3206dea79bea785d5`
  - If its hash changes, the validation script fails. Stop and ask the user.
- `original-godot/` is a byte-for-byte reference copy. Never edit, delete, rename, reformat or "clean" it.
- Do not delete original assets, scenes, scripts, audio or fonts, even if unused. Exclude them from the app bundle instead.
- Do not edit original PNGs/MP3s/TTFs. Generate derivatives and document them.
- Do not assume a feature exists. Evidence must be in the audit or the source.
- Do not assume a feature is intended just because code exists. Distinguish observed behaviour, evident intent and defects.

## 3. No placeholders, mocks or fake UI

- Do not add a button that does nothing.
- Do not add a screen that is not wired to real state.
- Do not return fake game data, stub snapshots or hard-coded "demo" gameplay.
- Do not use a mock Rust core in the app.
- Test doubles are allowed only at external platform boundaries, and only with a documented reason. In the Flutter tests they live under `test/support` and inject startup/persistence failures; they must never ship and must not replace the real Rust boundary test.
- If a feature is not implemented, it does not appear in the UI.

## 4. No feature removal or invention

Preserve:
- One player, one sword, three-hit combo, dash, cleanse, return sword.
- One enemy type (Mumford), three vertical spears per attack.
- Coins from shrines, four shop upgrades, escalating prices.
- Wave timing/counts/caps, local difficulty.
- Section chain, camera zoom, mood colors, audio mute patterns, looping flow.
- 3 health, 2 s invulnerability, 0.2 s hit-stop, fall/respawn.
- Isometric presentation, pixel art, Bebas Neue HUD, layered music.

Do not add:
- Bosses, new enemies, new characters, character select.
- Meta-progression, permanent upgrades, unlocks, battle pass, daily rewards.
- Run saves, cloud saves, accounts, leaderboards.
- Ads, analytics, tracking, IAP.
- Elements/status effects, crafting, inventory, dialogue, quests.
- New art style, new music, new fonts, new SFX without approval.
- New gameplay mechanics to "improve" the original.

If the user asks for new content, treat it as a new feature with its own scope and tests; do not smuggle it into the port.

## 5. Architecture boundaries

- Rust owns the authoritative simulation: movement, collision, combat, damage, enemy AI, projectiles, cleansing, waves, shops, currency, upgrades, section flow, camera state, RNG, snapshots and events.
- Dart owns the application shell, menus, settings, HUD, input mapping, rendering, audio playback, haptics and platform integration.
- Dart must not contain gameplay rules, damage math, enemy AI, price logic or wave logic. Read those from the snapshot; send intents to Rust.
- Rust must not know about Flutter, widgets, asset paths, screen sizes or audio files. It emits `AnimId`, `GameEvent` and view data.
- Do not hand-edit FRB-generated files.
- Do not port Godot's node tree, `Tween` implementation or scene inheritance one-to-one. Port behaviour.
- Do not add an ECS, a second game loop, a second physics engine or a second state store without an ADR and measured justification.
- Do not embed Godot or ship the original engine.
- Flutter 3.50 uses `package:material_ui/material_ui.dart`; do not reintroduce `package:flutter/material.dart`.
- `shared_preferences` stores presentation and audio settings only (theme, text scale, reduce motion, high contrast, master/music/effects volume, mute, haptics, control opacity). It must not become a run save or gameplay state store. The settings record is schema-versioned and corrupt data must fall back safely.
- The home screen may present the current playable slice, but must not present it as a complete game.

## 6. Determinism and timing

- Simulation runs at a fixed 60 Hz step.
- No gameplay logic may depend on display refresh rate or wall-clock time.
- Dart clamps frame delta and sends it to Rust; Rust owns the accumulator.
- Use a seeded RNG for gameplay. Cosmetic randomness is Dart-only and must not affect outcomes.
- Tests use fixed seeds and scripted inputs.
- If a value was frame-rate dependent in the original (cleanse progress, camera lean), normalise it to the 60 Hz equivalent and document the deviation.
- Gameplay constants live in Rust. Dart sends `InputFrame` intents and renders the returned `GameSnapshot`; it must not recompute movement, dash, pickup or floor rules.
- The current floor and slash tests are analytic and use the original diamond, polygon and circle geometry; they are deliberate approximations, not a new physics system.

## 7. Testing gates

- Every gameplay rule has a Rust unit test.
- Every system interaction has a Rust integration or scripted replay test.
- Phase 2 combat/cleansing and Phase 3 enemy/hazard rules are covered by Rust unit tests and real Dart-Rust boundary tests.
- Every screen has a Flutter widget test.
- The Dart–Rust boundary has a real integration test using the host Rust library.
- Generated FRB bindings are current; CI fails on drift.
- Android debug builds are produced in CI, and `tool/verify_apk.sh` checks ABIs, package, label and version.
- Android native loading is verified on an emulator or a physical device before a phase is accepted.
- Release builds are signed, verified and smoke-tested.
- Every phase ends with a successful GitHub Actions release workflow, verified APK signature and checksum, and a published release. A debug build or ordinary CI run is not a substitute.
- Asset manifests are validated against the original.
- Performance and memory targets are measured before release.
- A phase is not complete while any required test fails.
- Do not weaken a test to make it pass. If the expected behaviour changes, update the test and document the deviation.
- Do not claim a test/build passed unless it ran. State the command and result.

Full matrix: `docs/TESTING.md`.

## 8. Assets and licensing

- Use only assets from `original-godot/` or assets the user has explicitly licensed.
- Bebas Neue is SIL Open Font License 1.1; include the license text when bundled.
- `Pixeled.ttf` is FontStruct Non-Commercial; do not ship it without a licensing decision.
- `Retro Gaming.ttf` is all rights reserved; do not ship it without a licensing decision.
- The art, music and SFX have no license file in the repository. Public release is blocked until the user confirms rights.
- Do not bundle unused audio (`theme.mp3`, `sword_hit.mp3`, `sword_hit_2.mp3`) unless a later decision uses it.
- Preserve animation frame order from the `.tscn` files. Do not sort by filename.
- Preserve pixel-art filtering. Do not add smoothing, upscaling or AI enhancement.
- Do not add third-party art/music/SFX without a recorded license.

## 9. Security and secrets

- Never commit a keystore, `key.properties`, password, token, API key or private key.
- Never print secrets in logs, including CI logs.
- Release signing uses GitHub Actions secrets only. See `docs/CI_CD.md`.
- Do not add Android permissions that the game does not need. The core game needs no internet, storage, location, camera or contacts permission.
- Do not add network calls, analytics, crash reporting or telemetry without explicit approval.
- Do not execute repository-provided scripts that modify package registries, `pip.conf`, `.npmrc`, `~/.config` or system settings.
- Review any new dependency for necessity, maintenance and license.

## 10. Dependencies

- Prefer the platform: Flutter SDK, Dart SDK, Rust standard library.
- Add a dependency only when it provides a genuine advantage that would be costly to implement and maintain.
- Approved direction:
  - `flutter_rust_bridge` v2 — bridge.
  - `rapier2d` — collision, approved but not yet used; Phase 1B uses analytic floor tests.
  - `flutter_soloud` 5.6.1 — audio (stem sync and audio focus still need a device check; `audioplayers` is the fallback). Android audio focus uses a small `MethodChannel`, not a new dependency.
  - `shared_preferences` — settings only.
  - `material_ui` — official Material 3 widgets for Flutter 3.50.
  - A gamepad package only if controller support is approved.
- Do not add a game engine (Flame, Unity, Godot) without an ADR and measured need.
- Do not add state-management frameworks, code generators or UI kits unless the app's complexity justifies them.
- Pin versions. Commit lockfiles (`pubspec.lock`, `Cargo.lock`).
- Remove dependencies that become unused.

## 11. Android rules

- Landscape orientation.
- Immersive fullscreen during gameplay; system bars restored in menus if needed.
- Keep the screen awake during gameplay.
- Pause simulation and audio when the app loses focus; show pause on resume; do not auto-resume.
- Back gesture opens pause; confirm exit.
- Respect audio focus.
- Haptics only on the original feedback moments (dash, hit, hurt) and never as a substitute for visual feedback.
- No unnecessary permissions.
- Keep min/target SDK, NDK, Java, Flutter and Rust versions pinned. The Phase 1A pins are in `app/android/build.gradle.kts`, `.flutter-version`, `rust-toolchain.toml` and the CI workflows.
- Build a universal release APK for convenience and per-ABI release APKs for the recommended download. Debug builds are universal for easy device/emulator installation. Do not drop an ABI that a supported device needs.
- Test on low-end, mid-range and high-end devices, and at least one notched/aspect-ratio variant.

## 12. CI/CD rules

- GitHub Actions is the authoritative build and test system.
- A red CI run blocks merging and phase completion.
- Do not merge with failing required checks.
- Do not use `pull_request_target` to check out and execute fork code.
- Pin action versions; do not use `@main`.
- Set explicit `permissions`.
- Do not print secrets; use GitHub secrets and environment variables.
- Upload debug APKs as artifacts.
- Verify APK ABIs, package, label and version before upload.
- Run the Android native-core integration test on pushes or a physical device.
- Release only from tags that match the app version.
- Verify the release APK signature and published SHA-256 checksum before calling a phase complete. When per-ABI APKs are published, verify each one and the combined checksums file.
- Publish release assets through GitHub Releases and record the workflow run URL, release URL, checksum and commit in the phase documentation.
- Never commit signing material.
- Keep workflows maintainable: conditional jobs, caches, concurrency, timeouts.

Details: `docs/CI_CD.md`.

## 13. Git rules

- Use `main`. Do not create a branch unless the user asks.
- Phase 0 and Phase 1A explicitly permit direct commits to `main`; from Phase 1B onward, use PRs unless the user says otherwise.
- Do not force-push `main`.
- Commit only source, docs, generated manifests and tests.
- Do not commit build outputs, APKs, keystores, `.dart_tool`, `target`, coverage or editor state.
- Use clear commit messages. If an agent commits, add `Co-authored-by: openhands <openhands@all-hands.dev>` unless the user says otherwise.
- Before committing, run `git status` and review what is staged.

## 14. Documentation rules

- `PROGRESS.md` and `HANDOFF.md` must reflect reality, not intentions.
- Record validation commands and results; do not claim a build/test passed unless it ran.
- Record deviations from the original with the reason and the affected system.
- Record new architectural decisions as ADR rows in `ARCHITECTURE.md`.
- Keep the six required documents consistent: `AGENTS.md`, `rulestofollow.md`, `HANDOFF.md`, `PROGRESS.md`, `ROADMAP.md`, `ARCHITECTURE.md`.
- Update `docs/ORIGINAL_GAME_AUDIT.md` when new evidence appears.
- Do not add documentation that narrates the diff or repeats code. Document decisions and non-obvious behaviour.

## 15. Definition of done

A change is done only when:
- [ ] It is the smallest correct change.
- [ ] It preserves the original behaviour or documents the deviation.
- [ ] No placeholder/mock/fake UI.
- [ ] Gameplay rules are in Rust with tests.
- [ ] Dart/Rust format and analysis pass.
- [ ] Relevant tests pass (state where).
- [ ] CI is green.
- [ ] Assets are licensed and validated.
- [ ] No secrets or build outputs are committed.
- [ ] Documentation is updated.
- [ ] The commit is on the correct branch with a clear message.

## 16. Current gameplay implementation rules (Phase 6)

- The playable slice is the six-section original chain with the player, dash pickups, camera, sword, Mumford, shrines, shops, waves and gates.
- Rust owns movement, dash, pickup collection, floor/fall, fall damage, sword combat, cleansing, Mumford AI, spear hazards, health/damage, sections, waves, shops, upgrades, gates, currency and pause state.
- Dart owns the game loop call, input mapping, rendering, HUD, gate/wave status, shop overlay, hazard warning, pause overlay and audio playback.
- Use the original player, Mumford, beam, spear, gate and shop frame order from the manifests; never sort frames by filename.
- Audio is driven by `GameEvent`s and section mute data. Only `SwordPickup`, `SwordSwing`, `SwordHit` and `CleanseCompleted` map to the four original SFX. Do not invent sounds for silent events.
- Lighting is additive and particles are deterministic points; both are presentation approximations and must not affect gameplay.
- Haptics are limited to dash, sword hit and player hurt. They sit behind the persisted Haptics setting and never replace visual feedback.
- Platform UX is limited to the documented Phase 6 scope: immersive mode, keep-awake, audio focus, back-gesture pause and exit confirmation. Do not add controller support, a right-stick aim control or new gameplay without a new roadmap phase and tests.
- Do not add saves, new content or new sounds to this slice without a new roadmap phase and tests.
- Two Mumford test targets are placed on original floor tiles to exercise multi-enemy attacks. This is a test-slice extension, not original intro content.
- The asset extraction script must remain reproducible and must not write into `original-godot/`.
- If the room JSON changes, update the extraction script and the asset validation test together.

## 17. Stop and ask

Stop and ask the user before:
- Changing the canonical ZIP or deleting original files.
- Shipping art/music/SFX whose rights are unconfirmed.
- Adding new gameplay/content or removing existing functionality.
- Adding a new dependency that is not in the approved direction.
- Changing the architecture boundary (moving rules between Dart and Rust).
- Adding a save system or meta-progression.
- Committing signing material or changing release secrets.
- Expanding beyond the documented Phase 6 slice before it is reviewed.
- Presenting the Phase 6 slice as a complete game, as having verified Android runtime audio/input, or as cleared for public distribution.
