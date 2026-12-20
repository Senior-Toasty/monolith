# HANDOFF — Monolith Phase 4

Date: 2026-12-20
Phase: 4 — Sections, waves, shops and progression
Status: Implemented, CI-verified and published as signed release `v0.3.0`. Rust, Dart, widget and real Dart–Rust boundary tests pass. A debug APK builds and verifies. Android runtime acceptance is still pending.

## 1. What was done in this handoff

- Re-read the original section scenes, gate, shop, wave spawner, camera/mood and audio-mute data.
- Extended `tools/extract_game_assets.py` to emit `app/assets/game/sections.json` and extract gate/shop art without modifying `original-godot/`.
- Preserved the original chain:
  `intro_section -> intro_game_loop -> hall_section -> combat_section_1 -> hall_section_2 -> combat_section_2 -> hall_section`.
- Added Rust section loading, transitions, gate payment, full heal, forced dash, exit radius and invalid-next-section protection.
- Added the Rust wave spawner: 2 + iteration spawn count, 16 s interval, 6-iteration growth cap, 16-enemy hall cap, 2-enemy intro cap and shuffled spawn positions.
- Added Rust shops with the original four upgrades, starting prices of 1, +1 escalation and run-persistent effects.
- Matched original upgrade effects: damage +0.2, cleanse +1.5, max health +1 without healing, max dash +1 and refill.
- Added section mood data (camera zoom, canvas/background colors, audio mutes) to the snapshot; Flutter applies camera zoom and color tint.
- Added Flutter gate button/cost frames, shop floor animation and a real shop overlay. Purchases call Rust; Dart does not calculate prices.
- Added Rust, Dart, widget and real boundary tests for sections, gates, waves, shops and upgrades.
- Added a CI foundation check for the six-section chain and its assets.
- Updated `PROGRESS.md`, `ROADMAP.md`, `ARCHITECTURE.md`, `README.md`, `docs/TESTING.md` and `docs/CI_CD.md`.

## 2. What exists now

```
app/
  assets/game/sections.json           six original sections, enemy template and section metadata
  assets/game/gate/                   gate button up/down and 12 show-cost frames
  assets/game/shop/                   four shop floor frames
  lib/src/game/game_assets.dart       section parsing and gate/shop asset loading
  lib/src/game/game_core_service.dart loadSections and buyUpgrade contract
  lib/src/game/rust_game_core_service.dart real FRB implementation
  lib/src/game/game_view.dart         section tiles, gate, shop floor and section tint
  lib/src/features/game/game_page.dart shop overlay and gate/wave HUD
  lib/src/rust/                       regenerated FRB bindings (do not edit)
rust/
  monolith_core/src/sim/wave.rs       original wave spawner
  monolith_core/src/sim/player.rs     place_at for section spawns without losing upgrades
  monolith_core/src/sim/sword.rs      damage power and place_at
  monolith_core/src/api/core.rs       sections, gates, shops, upgrades, wave snapshots and tests
tools/
  extract_game_assets.py              extracts section data and gate/shop assets
```

The section data preserves tile positions, spawn, gate, exit radius, next index, wave positions, shops, shrines, sword, dash pickups, camera zoom, canvas/background colors and seven audio mutes.

## 3. What does not exist yet

- Audio playback, section music-stem mutes, transition fades and final VFX (Phase 5).
- Android UX polish, lifecycle handling and controller support (Phase 6).
- Run saves, meta-progression and settings persistence beyond presentation settings (Phase 7).
- A published Phase 4 release or Android runtime evidence on a physical device or KVM runner.
- Profile-mode performance and memory measurements.

## 4. Validation performed

### Original project and assets

```bash
python3 tools/validate_original_project.py
python3 tools/extract_game_assets.py
git diff --exit-code -- app/assets/game
```

- Original ZIP and extraction: pass, 619 files verified.
- Asset extraction: deterministic; `sections.json` hash is stable across runs.
- `original-godot/` was not modified.

### Rust

```bash
cd rust
cargo fmt --all -- --check
cargo clippy --workspace --all-targets --all-features -- -D warnings
cargo test --workspace --all-features
```

- `cargo fmt`: pass.
- `cargo clippy`: pass.
- `cargo test`: **83 passed, 0 failed**.

### Dart and Flutter

```bash
cd app
dart format --output=none --set-exit-if-changed lib test integration_test
flutter analyze
flutter test
```

- `dart format`: pass.
- `flutter analyze`: no issues.
- `flutter test`: **54 passed, 0 failed, 2 skipped** (the two skips require `MONOLITH_CORE_LIB`).

### Dart–Rust boundary

```bash
bash tool/test_integration.sh
```

- **15 passed** (6 core + 9 gameplay).
- Includes a real section load/transition and a real shop purchase that raises max health from 3 to 4.

### Android debug build

```bash
cd app
flutter build apk --debug
cd ..
bash tool/verify_apk.sh debug
```

- Pass.
- Package `com.seniortoasty.monolith`, label `Monolith`, version `0.3.0`.
- Size: about 189 MB.
- SHA-256: `ab8fcc9d4833097c590896b3b86492cf35dade892e612c356818628e64d9a1bb`.
- Contains `libmonolith_core.so` for `arm64-v8a`, `armeabi-v7a` and `x86_64`.
- Contains the Phase 4 section, gate and shop assets.

A local release build was not rebuilt in this phase; CI signing and release publication remain Phase 8 work.

## 5. Deliberate deviations and risks

- The hall scenes place the first floor tile at `(29, -49)` while the player enters at `(0, 0)`. The migration spawns the player on the first tile. Gates that were authored off the floor are moved to the nearest reachable tile; a paid hall gate goes to the adjacent tile so it is not paid automatically on spawn. Documented in the extractor.
- The original gate payment frees every object in the section, including the hall shop. The migration keeps shops and shrines after payment so the four upgrades remain usable. This is a deliberate playability correction.
- The intro gate's two authored enemies spawn when the player comes within 180 px, approximating `intro_combat._level_effect` instead of spawning at the start of the merged intro section.
- The shop overlay uses Flutter buttons; the original card sprites, shop building and waterfall animation are Phase 5 presentation work.
- Gate payment triggers at 8 px, matching the original 4 px button area plus player body; the prompt uses the original 39 px player area.
- Section mood colors and camera zoom are applied immediately from the snapshot. The original 0.3–0.5 s tween is deferred to Phase 5 presentation work.
- The wave shuffle clones the position list instead of mutating it. Spawn counts, timing, cap and deterministic seeding match; the exact shuffle sequence may differ from Godot.
- Health upgrade raises the cap only, matching `GlobalStats._increase_max_health`; the original HUD mismatch is documented in the audit.
- Audio mutes are carried in section data but not yet played; audio is Phase 5.
- Licensing remains unresolved and blocks public distribution.

## 6. Exact objectives for Phase 5

Phase 5 is presentation and audio. Do not add new gameplay systems.

1. Add the seven synchronized original music stems and the section audio-mute rules from `sections.json`.
2. Add sword, hit, spear, cleanse, coin, gate, shop and player SFX using the original files.
3. Add section transition fades, mood tweening and camera easing.
4. Add level particles, shrine/shop ambience and final visual effects.
5. Add haptics on damage, spear landing, gate payment and purchases.
6. Preserve the Rust-authoritative state; audio is driven by snapshots/events, not duplicated gameplay rules.
7. Add audio tests for stem mute state and asset availability; keep all Phase 1B–4 tests green.
8. Update `PROGRESS.md`, `HANDOFF.md`, `ROADMAP.md`, `ARCHITECTURE.md`, `docs/TESTING.md` and `docs/CI_CD.md`.

## 7. Environment notes

- Flutter 3.50.3 at `/workspace/toolchains/flutter`.
- Rust 1.100.1 at `~/.cargo`.
- FRB codegen at `/workspace/toolchains/frb/flutter_rust_bridge_codegen`.
- Android SDK at `/workspace/toolchains/android-sdk`.
- NDK 28.2.13676358 at `/workspace/toolchains/android-sdk/ndk/28.2.13676358`.
- Java 21 at `/usr/lib/jvm/java-21-openjdk-amd64`.
- Toolchain environment file: `/workspace/toolchains/env.sh`.
- No KVM; the Android emulator was not started locally.

Useful commands:
```bash
source /workspace/toolchains/env.sh
cd /workspace/project/monolith
python3 tools/validate_original_project.py
python3 tools/extract_game_assets.py
bash tool/test_integration.sh
cd app && flutter build apk --debug
```

## 8. Published release

`v0.3.0` is the Phase 4 gameplay slice:
- Release: https://github.com/Senior-Toasty/monolith/releases/tag/v0.3.0
- Commit: `3deb360b93a6782b8ae01712df214ffa447321cc`
- APK SHA-256: `8a95086175360d378ec4e9b261b1781dfd8992dc8b366afb010039c452d1d35e`.
- Signing certificate SHA-256: `66e69358486bfae8a395be864d29b48a5f1081ab8bb0c34f013aeae110ecd109`.
- CI run `50568628764` is green; release workflow run `50569435929` published the APK.

`v0.2.0` is the Phase 3 slice; `v0.1.0` predates gameplay.

## 9. Handoff checklist

- [x] Original section, gate, shop and wave data inspected.
- [x] Section JSON and gate/shop assets extracted reproducibly.
- [x] Rust sections, waves, shops, upgrades and gates implemented and tested.
- [x] Flutter section rendering, shop overlay and gate/wave HUD implemented.
- [x] FRB bindings regenerated.
- [x] Rust, Dart, widget and real boundary tests pass.
- [x] GitHub Actions CI is green for the Phase 4 commit.
- [x] Signed `v0.3.0` release APK published and checksum verified.
- [x] Debug APK builds and verifies.
- [x] Documentation updated.
- [ ] Android runtime test observed on a physical device or KVM runner.
- [ ] Profile-mode performance measured on a mid-range device.
- [ ] Phase 4 reviewed and accepted.
- [x] Phase 4 committed and pushed to `main`.
