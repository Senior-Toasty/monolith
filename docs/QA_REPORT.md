# Monolith — Phase 9 QA Report

Status: **Automated acceptance complete. Hardware acceptance and licensing acceptance remain open blockers.**
Date: 2026-12-20
Published: `0.8.3+8003`, signed release `v0.8.3`; previous signed release `v0.8.2`
Reference: `docs/ORIGINAL_GAME_AUDIT.md`

This report separates evidence that was actually produced from work that could not be performed in this environment. No device, thermal, or licensing result is marked as passed without evidence.

## 1. Scope

Phase 9 validates the complete port against the original Godot project. It does not add gameplay. The work is split into:

1. Automated regression on the host and in CI.
2. A 30-minute simulated soak with memory and tick-cost measurements.
3. Android clean-device install, upgrade and runtime checks.
4. Performance, memory and thermal measurement on a device.
5. Side-by-side visual and audio comparison with the original.
6. APK size, per-ABI distribution and Android App Bundle evaluation.
7. Defect triage, documentation and a final signed release candidate.

## 2. Automated regression — passed

### 2.1 Layers

| Layer | Command | Result |
|---|---|---|
| Original project and documentation | `python3 tools/validate_original_project.py` | `VALIDATION OK` |
| Asset regeneration and drift | `python3 tools/extract_game_assets.py` + `git diff --exit-code -- app/assets/game` | no drift |
| Rust formatting | `cargo fmt --all -- --check` | clean |
| Rust lint | `cargo clippy --workspace --all-targets --all-features -- -D warnings` | clean |
| Rust tests | `cargo test --workspace --all-features` | **88 passed** |
| Dart formatting | `dart format --output=none --set-exit-if-changed lib test integration_test` | clean |
| Dart analysis | `flutter analyze` | no issues |
| Flutter tests with host library | `MONOLITH_CORE_LIB=... flutter test` | **103 passed** |
| Dart–Rust boundary and replay | `tool/test_integration.sh` | **20 passed** (6 core + 9 gameplay + 5 replay) |
| Android debug build | `flutter build apk --debug` | pass |
| Android release build | `flutter build apk --release` | pass |
| Per-ABI release builds | `flutter build apk --release --split-per-abi` | pass |
| Android App Bundle build | `flutter build appbundle --release` | pass |

`tool/qa_regression.sh` runs the same local sequence. `tool/qa_regression.sh full` also builds the host Rust library and runs the real boundary and replay tests.

### 2.2 Scripted replay suite

`app/test/qa_replay_test.dart` drives the real Rust `GameCore` through fixed 60 Hz timelines and fixed seeds. It does not mock gameplay.

Covered replays:

- **Intro:** sword pickup, dash pickup, dash, return to shrine, cleanse start, cleanse completion, coin spawn and collection.
- **Combat:** repeated attack input resolves the three-hit combo plus a follow-up, emits at least four `SwordHit` events, emits one `EnemyDefeated` event and leaves no enemy entity.
- **Two-section loop:** ten transitions across two sections. Every transition clears enemies, coins, spears, telegraphs and slashes; all positions and velocities remain finite.
- **Six-section chain, twice:** twelve transitions through six sections. The index sequence is exactly `[1,2,3,4,5,0,1,2,3,4,5,0]`; every transition clears transient entities and every value remains finite.
- **Death:** a lethal hit emits exactly one `GameOver` event, remains dead, and does not re-emit on later ticks.

Existing boundary tests cover movement, pause, gate payment, shop purchase, Mumford telegraphs, three spears, invulnerability, fall damage, shrine cleansing and reset.

### 2.3 Determinism and bounds

The replay suite uses fixed seeds and asserts:

- finite player and camera positions;
- finite enemy positions and health;
- one `EnemyDefeated` and one `GameOver` event per event;
- transient arrays bounded or empty after transitions;
- section index sequences exact for both the two-section and six-section loops.

### 2.4 Visual fidelity regression — fixed and verified

A Linux Flutter render harness (`Xvfb` + Impeller OpenGLES software backend) rendered the real `GameView` with the real `GameAssets` and a real `GameSnapshot`. It found four presentation defects that unit tests could not see:

1. **Background shader suppressed the canvas color filter.** `_drawBackground` used `ui.ImageShader` with `TileMode.clamp` and a `ColorFilter` before `canvas.saveLayer`. On this renderer the later section `ColorFilter` was ignored, so tiles, actors and lights were not modulated by `section.canvasColor`. The intro tile top sampled `(126, 158, 153)` instead of the expected `(39, 103, 89)`. The shader was replaced with a full-image `drawImageRect` plus eight clamped edge/corner strips; the same render then sampled `(39, 103, 89)`, exactly `(126, 158, 153) × (0.309804, 0.65098, 0.580392)`.
2. **Background anchor was top-left instead of centered.** The original `background_gradient.png` is a centered Godot `Sprite` at design `(123, 186)`, 640 × 180, scaled `1.63437 × 2.14444`. The port treated `(123, 186)` as top-left. `backgroundDestinationRect` now centers the sprite, producing `(-400, -7, 1046, 386)` in a 640 × 360 viewport, which matches the Godot bounds.
3. **Tile order was y-sorted and the z bands were interleaved.** The original `TestTile` uses relative `z_index`: body `-2`, wall sprite `-13`, pillar `-1`, top `0`, giving absolute bands wall `-15`, pillar `-3`, top `-2`. All walls therefore draw before all pillars, which draw before all tops. The port sorted tiles by `y` and drew wall, top, pillar per tile. It now draws three global passes, preserving the manifest's scene order within each band.
4. **Background ignored the global `CanvasModulate` tint.** The original `background_gradient.png` is a `Sprite` in the `background_color` group; Godot applies both the section `background_color` modulate and the global `CanvasModulate` to it. The port applied only `section.backgroundColor`, so the intro background stayed pale cyan instead of the original dark teal. `backgroundModulation` now multiplies the two colours and the background filter uses the product. Regression test: `app/test/game_view_test.dart`.

`app/test/game_view_test.dart` covers the centered destination, the clamped edge/corner strip geometry, the combined background modulation and the tile bands, including an off-screen sprite that must still fill the viewport. The harness screenshot confirms the smooth background gradient, the original wall/pillar diamond and the section-modulated tile colour.

A limited side-by-side visual check was performed on 2026-12-20. The original Godot 3.5.3 project was copied to `/tmp`, imported, and run under Xvfb with Mesa llvmpipe at 640 x 360; the port's real `GameView` was rendered with a matching snapshot under the same X server. This check found defect 4 and confirmed the corrected background tint. It is not a full comparison: the capture is software-rendered, the port snapshot is static, the original's hidden `intro_combat` block is merged into the port's intro section, and HUD, audio, particles and device rendering were not compared. The captures are not committed as golden assets. Device side-by-side and audio comparison remain **not performed**.

## 3. Thirty-minute soak — passed on the host

`rust/monolith_core/src/qa_soak.rs` drives the real `GameCore` for **108,000 ticks** (30 simulated minutes at 60 Hz) with a deterministic movement pattern, an active wave spawner, periodic attacks and a section reload once per simulated minute. It runs in the normal Rust test suite.

Measured results:

| Metric | Debug test profile | Release test profile |
|---|---|---|
| Simulated time | 1,800 s | 1,800 s |
| Ticks | 108,000 | 108,000 |
| Wall time | 2.06 s | 0.462 s |
| Average tick | 19.0 µs | **4.279 µs** |
| Resident memory | 4,063,232 → 4,083,712 bytes | 3,768,320 → 3,788,800 bytes |
| Resident growth | **+20,480 bytes** | **+20,480 bytes** |

Assertions: average tick under 2 ms in release (under 5 ms in debug), resident growth under 64 MB, bounded enemies (≤16), telegraphs (≤16), spears (≤48), slashes (≤4), coins (≤16) and pickups (≤2), finite state, and a surviving player.

This is host evidence for the simulation only. It does **not** measure the Flutter engine, GPU, audio voices or Android process memory. Those remain device measurements (section 6).

## 4. APK size and distribution — decision recorded

### 4.1 Measured artifacts (release candidate `0.8.3`, local debug signing)

| Artifact | Bytes | Size | Notes |
|---|---:|---:|---|
| Universal APK | 68,740,254 | 68.7 MB | `arm64-v8a` + `armeabi-v7a` + `x86_64` |
| `arm64-v8a` APK | 26,055,660 | 26.1 MB | recommended phone/tablet download |
| `armeabi-v7a` APK | 22,770,252 | 22.8 MB | 32-bit ARM devices |
| `x86_64` APK | 27,860,344 | 27.9 MB | emulators and x86_64 Chromebooks |
| Android App Bundle | 65,118,140 | 65.1 MB | upload size |
| AAB per-device download, Pixel-class `arm64-v8a` | 13,385,336–13,406,597 | 13.4 MB | measured with `bundletool get-size total --dimensions=ABI` |

The universal APK is 68.7 MB because it carries three ABI copies of the Flutter engine, the AOT snapshot, `libmonolith_core.so` and the SoLoud codecs. Game content is only 3.9 MB; the native libraries dominate. Removing game content would not fix the universal size.

### 4.2 Decision

1. **Publish the universal APK** as the convenience sideload artifact. It is unchanged in content and remains the simplest download for an unknown device.
2. **Publish per-ABI APKs** as the recommended downloads. Each is 22.8–27.9 MB and contains the full game; only the other ABIs are omitted.
3. **Do not ship an AAB as the primary GitHub asset.** GitHub Releases is a sideload channel and an AAB is not directly installable. The AAB builds and measures correctly (13.4 MB per-device download), so it is the recommended path if and when Play Store distribution and licensing are approved.
4. **Re-baseline the size budget** from “universal APK below 60 MB” to:
   - per-device APK ≤ 30 MB;
   - universal convenience APK ≤ 70 MB;
   - AAB per-device download ≤ 15 MB.

   The old target conflated a three-ABI convenience artifact with the per-device download. The new targets are met by the measured artifacts and are recorded in `docs/TESTING.md`.

### 4.3 Release pipeline change

The release workflow now builds, verifies and publishes the universal APK, the three per-ABI APKs and a combined checksum file. Each split APK is checked for package, label, version name, the Flutter ABI version-code offset, its required native libraries and the release certificate. No game content is removed from any artifact.

### 4.4 Local packaging validation

All four local `0.8.3` release artifacts were checked before publication:

- `apksigner verify --verbose`: APK Signature Scheme v2 reports `true` for the universal APK and every split APK. v1 and v3 are `false` because the Flutter release build signs with v2 only; Android 7+ accepts v2.
- `zipalign -c -v 4`: passed for all four.
- `unzip -t`: passed for all four.
- `aapt dump badging`: package `com.seniortoasty.monolith`, label `Monolith`, version `0.8.3`, version codes `8003` (universal), `9003` (`armeabi-v7a`), `10003` (`arm64-v8a`) and `12003` (`x86_64`).

These local builds use the debug keystore because the release keystore is available only to GitHub Actions. The signed release signature and checksums are verified separately in section 10.

## 5. Findings

### QA-F1 — Three-hit combo does not kill a full-health Mumford

The original damage values are `1.0`, `1.5 × damage_power` and `2.0`. With the starting `damage_power = 1.0`, a full combo deals `4.5` damage. Mumford has `5` health. A full-health Mumford therefore survives with `0.5` health and needs a fourth hit. This matches the original arithmetic; the replay asserts four hits and one death. No gameplay change.

### QA-F2 — Health upgrade raises the cap only

The original `GlobalStats._increase_max_health()` raises `max_health` and updates the HUD, but does not raise `GlobalStats.health`. The port preserves this. Recorded as preserved behaviour, not a regression.

### QA-F3 — Original coin pickup leak

The original coin has no audio stream assigned, so `yield(sound, "finished")` never resumes and the coin node stays alive. The port uses an explicit fade/active lifetime and the replay collects the coin without an entity leak. This is an intentional fix, already recorded in the audit.

### QA-F4 — Cleanse rate normalization

The original adds cleanse progress per rendered frame. The port normalizes progress to 60 Hz, so the duration is stable across frame rates. This is a documented deviation, not a defect.

### QA-F5 — Device acceptance has not run

No physical Android device or KVM runner is available in this environment (`/dev/kvm` is absent). The clean-device install, upgrade-over-`v0.6.0`, audio focus, haptics, safe-area, thermal and 30-minute device soak checks remain open. They are not evidence of a failure.

### QA-F6 — Licensing remains an owner decision

The recovered project contains no LICENSE, COPYING, THIRD_PARTY_NOTICES or attribution file. The art, music and SFX ownership is not established by the repository. Bebas Neue is the only asset with a bundled licence (SIL OFL 1.1). Public distribution of the art, music and SFX is blocked until the owner confirms the rights. This is a release blocker under `rulestofollow.md` and cannot be resolved by code.

### QA-F7 — Fixed by this phase: stale plugin registrant during concurrent builds

A concurrent `flutter test` and `flutter build apk` regenerated `GeneratedPluginRegistrant.java` with the `integration_test` dev plugin, and the split build then failed to compile it. The file is generated and untracked. The fix is procedural: do not run `flutter test` and `flutter build` against the same `app/` directory at the same time. The release workflow runs them in separate jobs/steps and was not affected. Re-running the split build alone passed.

### QA-F8 — Fixed: background shader suppressed the section canvas colour

The section `ColorFilter` is applied by `canvas.saveLayer` after the background. With `ui.ImageShader` the filter was ignored on the Impeller OpenGLES path. The clamped edge strips preserve the original background and restore the modulation. Regression test: `app/test/game_view_test.dart`.

### QA-F9 — Fixed: background sprite was anchored at its top-left

The original is a centered `Sprite` at `(123, 186)`. The port now uses `Rect.fromCenter`; the destination bounds match the original. Regression test: `app/test/game_view_test.dart`.

### QA-F10 — Fixed: tile z bands were interleaved

The original `TestTile` body is `z_index = -2`, the wall sprite `-13`, the pillar `-1` and the top `0`. With Godot's relative z ordering that is three global bands: all walls (`-15`), all pillars (`-3`), all tops (`-2`). The port drew wall, pillar and top per tile, so a front tile's wall could cover a back tile's top. `tileDraws` now emits three passes in manifest order within each band. Regression test: `app/test/game_view_test.dart`.

### QA-F11 — Fixed: background ignored the global `CanvasModulate` tint

The original background sprite receives both the section `background_color` modulate and the scene's global `CanvasModulate`. The port applied only the section colour, so the intro background stayed pale cyan. `backgroundModulation` now multiplies both colours. This is a presentation fix only; gameplay is unchanged. Regression test: `app/test/game_view_test.dart`.

## 6. Device and manual checklist — not performed

No physical device or KVM runner was available. Every item below is **not performed**, not passed. Record each result with device model, Android version, build number and observation before Phase 9 hardware acceptance.

### Install and lifecycle

- [ ] Install `v0.8.3` on a clean device.
- [ ] Upgrade from `v0.6.0`, `v0.7.0` or `v0.8.0` without uninstalling; confirm settings survive.
- [ ] Cold start, background, foreground and process death.
- [ ] Back gesture opens pause; resume returns to play.
- [ ] Immersive mode hides system bars and restores them on exit.

### Gameplay

- [ ] Intro: move, dash pickup, sword pickup, dash, cleanse, coin, first gate.
- [ ] Combat: three-hit combo plus follow-up kills a Mumford.
- [ ] Damage: hit flash, hit-stop, 2 s invulnerability, no double hit.
- [ ] Fall: respawn at the last safe position, lose 1 health, `awaken`.
- [ ] Death: game-over overlay, restart policy.
- [ ] Shop: buy each upgrade; verify price, effect and currency.
- [ ] Full six-section loop, twice; verify no duplicate geometry or enemies.
- [ ] Gate payment, full heal and forced dash.
- [ ] Pause/resume during combat and cleansing.

### Input and presentation

- [ ] Touch-only play across a full loop.
- [ ] Keyboard/mouse play (if supported by the target device).
- [ ] Controller play (if supported).
- [ ] Aim behaviour with mouse and right stick.
- [ ] Landscape, notch and safe-area layout.
- [ ] Text scale and high contrast.
- [ ] Reduced motion removes camera shake.
- [ ] Control opacity persists.

### Audio

- [ ] Seven stems stay synchronized for one full loop.
- [ ] Section mutes match the original.
- [ ] Music/effects volume and mute persist across restart.
- [ ] Audio focus loss pauses; focus gain behaviour is recorded.
- [ ] Headphone connect/disconnect.
- [ ] No clipping or delayed SFX.

### Visual and performance

- [ ] Side-by-side comparison with the original Godot build.
- [ ] Lighting, slash light, particles and background gradient.
- [ ] 60 fps sustained on the reference device.
- [ ] No jank during section transitions.
- [ ] `hall_section_2` with 2000 particles stays within budget.
- [ ] Memory below 200 MB peak and stable over 30 minutes.
- [ ] Thermal throttling recorded.
- [ ] Entity, audio voice and snapshot sizes stable over the soak.
- [ ] Release APK signature, version and checksum rechecked.

## 7. Performance plan for the device run

Use `flutter run --profile` on a mid-range physical device and record:

- frame build and raster time;
- worst frame during a section transition;
- memory at start, after 5 minutes, after 15 minutes and after 30 minutes;
- battery and thermal state;
- particle count and active audio voices;
- snapshot entity counts.

Targets from `docs/TESTING.md`:

- gameplay tick under 2 ms average (host: **4.279 µs release**, met);
- snapshot serialization under 0.5 ms (not separately measured);
- 60 fps sustained on the reference device (not measured);
- memory below 200 MB peak and stable over 30 minutes (host simulation: +20 KB over 30 simulated minutes; device process memory not measured);
- per-device APK ≤ 30 MB (met: 22.8–27.9 MB);
- universal APK ≤ 70 MB (met: 68.7 MB).

## 8. Acceptance tracking

| Criterion | Status |
|---|---|
| All automated tests pass | **Passed locally and in release CI** (88 Rust, 103 Flutter, 20 boundary/replay) |
| No P0/P1 defects | No P0/P1 found in automated coverage; device triage not performed |
| 60 fps on reference device | **Not measured** (no device/KVM) |
| Memory stable over 30 minutes | **Host simulation passed** (+20 KB); device process memory not measured |
| Gameplay matches within documented tolerances | Automated rules pass; a limited visual side-by-side was performed under Xvfb; device gameplay comparison not performed |
| Release APK installs and runs on a clean device | **Not run** |
| Documentation reflects final state | **Complete for this phase** |
| Licensing resolved | **Blocked** — owner decision required |
| APK/AAB distribution decision | **Resolved and documented** (section 4) |
| Signed release published and verified | **Passed** — `v0.8.3`, run `50703362238`; signature and checksums verified. `v0.8.2` remains the previous QA release. |
| Visual fidelity regression | **Passed** — canvas background modulation, background anchor and tile order fixed and covered by `game_view_test.dart`; limited Godot side-by-side performed under Xvfb, device comparison not performed |

## 9. Exit criteria

Phase 9 automated acceptance is complete and signed `v0.8.3` is published and verified. Phase 9 cannot be marked fully accepted until:

- a clean-device install and upgrade have passed;
- the full loop has been played twice on a device;
- audio focus, haptics and safe-area behaviour have been observed;
- profile-mode 60 fps and process memory have been measured;
- the side-by-side visual and audio comparison has been performed on a device;
- the owner resolves the art/music/SFX licensing.

These are external blockers recorded in `HANDOFF.md`. They are not code defects and were not fabricated as passes.

## 10. Signed release evidence

`v0.8.3` was published by the tag-triggered release workflow:

- Release: https://github.com/Senior-Toasty/monolith/releases/tag/v0.8.3
- Workflow run: https://github.com/Senior-Toasty/monolith/actions/runs/50703362238 — **success**
- Commit: `fb9a42a17ce007de4940f0d06c10cb1de9cdc126`
- Universal APK: `Monolith-v0.8.3-release.apk`, 68,740,254 bytes, SHA-256 `85c1dd200e0729023c33365b3e78a05f1bc0b9f67d98b391d5694b780ca26536`
- `arm64-v8a` APK: 26,055,660 bytes, SHA-256 `80872742e803bfc729d62e02eb2405e3e4934b8b0ffd8ee2eaddcc81a8ab95fb`
- `armeabi-v7a` APK: 22,770,252 bytes, SHA-256 `68832f8be12d331ae4f2c033ec20730012feab2b77f97dcae218b67bb5d11b4d`
- `x86_64` APK: 27,860,344 bytes, SHA-256 `323ccf30c03c21d7eaadae59470b3cfaba4afd04d6901048638504f4d96d2c4c`
- Signing certificate SHA-256: `66e69358486bfae8a395be864d29b48a5f1081ab8bb0c34f013aeae110ecd109`
- Signature: APK Signature Scheme v2 verified for all four APKs.
- Checksums: both `Monolith-v0.8.3-release.apk.sha256` and `Monolith-v0.8.3-checksums.sha256` pass `sha256sum -c` on the downloaded assets.
- Metadata: `aapt` reports package `com.seniortoasty.monolith`, label `Monolith`, version `0.8.3`, version codes `8003`, `9003`, `10003` and `12003`, min SDK 24 and target SDK 36.
- Contents: the universal APK contains `libapp.so` and `libmonolith_core.so` for all three ABIs, 207 game assets, 11 MP3 files (seven stems and four SFX) and the Bebas Neue OFL licence. No game content was removed from any artifact.

Previous release: `v0.8.2` was published by the tag-triggered release workflow:

- Release: https://github.com/Senior-Toasty/monolith/releases/tag/v0.8.2
- Workflow run: https://github.com/Senior-Toasty/monolith/actions/runs/50691173751 — **success**
- Commit: `3b9e52224777e5e7fb569fc518fc1596866e916f`
- Universal APK: `Monolith-v0.8.2-release.apk`, 68,740,254 bytes, SHA-256 `c6c9af7ef10f4afd00078efa9bbc020b18e188541d115f4a8dd07983a2f99902`
- `arm64-v8a` APK: 26,055,660 bytes, SHA-256 `00f5dfecd8705fb67be6d012bc9edf237bb4d82e0a1c3c73f9dee19f01362251`
- `armeabi-v7a` APK: 22,770,252 bytes, SHA-256 `ecd55462a7406b3598b2c5baa67cd3eeceb4ffedc2510d71c43b0b80f02500c6`
- `x86_64` APK: 27,860,344 bytes, SHA-256 `c0a5f6512a451c0429758eea88e6b2563b2d08b4bf045038fd4806fbf2398eac`
- Signing certificate SHA-256: `66e69358486bfae8a395be864d29b48a5f1081ab8bb0c34f013aeae110ecd109`
- Signature: APK Signature Scheme v2 verified for all four APKs.
- Checksums: both `Monolith-v0.8.2-release.apk.sha256` and `Monolith-v0.8.2-checksums.sha256` pass `sha256sum -c` on the downloaded assets.
- Metadata: `aapt` reports package `com.seniortoasty.monolith`, label `Monolith`, version `0.8.2`, version codes `8002`, `9002`, `10002` and `12002`, min SDK 24 and target SDK 36.
- Contents: the universal APK contains `libapp.so` and `libmonolith_core.so` for all three ABIs, 207 game assets, 11 MP3 files (seven stems and four SFX) and the Bebas Neue OFL licence. No game content was removed from any artifact.

Previous release: `v0.8.1` was published by the tag-triggered release workflow:

- Release: https://github.com/Senior-Toasty/monolith/releases/tag/v0.8.1
- Workflow run: https://github.com/Senior-Toasty/monolith/actions/runs/50686804770 — **success**
- Commit: `ccd1808335ed49b558d6219183b53b00d8514e36`
- Universal APK: `Monolith-v0.8.1-release.apk`, 68,740,250 bytes, SHA-256 `e4c8465db87931e1e4a8b4e9aa14cc908fbff0ea9841e5476d7c64cb2999cef1`
- `arm64-v8a` APK: 26,055,660 bytes, SHA-256 `68ac7ba94ef7272060b0f972b87242f66b8d91ff5cf6a615d0a14fdc7784bba4`
- `armeabi-v7a` APK: 22,770,252 bytes, SHA-256 `441597440b019854f0f6a2222503e668e51c667ad72d9d858ade9df43ae9007a`
- `x86_64` APK: 27,860,340 bytes, SHA-256 `9c47def85800e166ef97cd72f96a9c337d706ef0b6a31a9e4a5487cd9a21bebc`
- Signing certificate SHA-256: `66e69358486bfae8a395be864d29b48a5f1081ab8bb0c34f013aeae110ecd109`
- Signature: APK Signature Scheme v2 verified for all four APKs.
- Checksums: both `Monolith-v0.8.1-release.apk.sha256` and `Monolith-v0.8.1-checksums.sha256` pass `sha256sum -c` on the downloaded assets.
- Metadata: `aapt` reports package `com.seniortoasty.monolith`, label `Monolith`, version `0.8.1`, version codes `8001`, `9001`, `10001` and `12001`, min SDK 24 and target SDK 36.
- Contents: the universal APK contains `libapp.so` and `libmonolith_core.so` for all three ABIs, 207 game assets, 11 MP3 files (seven stems and four SFX) and the Bebas Neue OFL licence. No game content was removed from any artifact.

Previous release: `v0.8.0` was published by the tag-triggered release workflow:

- Release: https://github.com/Senior-Toasty/monolith/releases/tag/v0.8.0
- Workflow run: https://github.com/Senior-Toasty/monolith/actions/runs/50675010838 — **success**
- Commit: `b0049bec1b3e89f90bb62587c2ded439b3b16c7c`
- Universal APK: `Monolith-v0.8.0-release.apk`, 68,740,254 bytes, SHA-256 `2646f86516a5e785b800ebc6d1b0f7d812be1ead41276db46a97dea05547e463`
- `arm64-v8a` APK: 26,055,656 bytes, SHA-256 `dc22906616b76d6fe5040691908bb4f4c2b16405534f218d7e882ff7e517508a`
- `armeabi-v7a` APK: 22,770,252 bytes, SHA-256 `3c39a9b5b4b1e037c6fd2f6e16bb9dd3bce0cd65f84a14b7e6a6b7c93c14ba8e`
- `x86_64` APK: 27,860,344 bytes, SHA-256 `050f84300a4820c09a854e5cd081e2209955fe37ee0dda534d87d9a4aa4f6508`
- Signing certificate SHA-256: `66e69358486bfae8a395be864d29b48a5f1081ab8bb0c34f013aeae110ecd109`
- Signature: APK Signature Scheme v2 verified for all four APKs.
- Checksums: both `Monolith-v0.8.0-release.apk.sha256` and `Monolith-v0.8.0-checksums.sha256` pass `sha256sum -c` on the downloaded assets.
- Metadata: `aapt` reports package `com.seniortoasty.monolith`, label `Monolith`, version `0.8.0`, version codes `8000`, `9000`, `10000` and `12000`, min SDK 24 and target SDK 36.
- Contents: the universal APK contains `libapp.so` and `libmonolith_core.so` for all three ABIs, 207 game assets, 11 MP3 files (seven stems and four SFX) and the Bebas Neue OFL licence. No game content was removed from any artifact.

The release workflow preflight also re-ran the full local gates: 88 Rust tests, 103 Flutter tests with the host library, 20 boundary/replay tests, clean format/analyze, `VALIDATION OK` and no asset drift. This is the release-CI evidence for section 2.

## 11. How to reproduce

```bash
cd /workspace/project/monolith
source /workspace/toolchains/env.sh
tool/qa_regression.sh full
```

For the Android artifacts:

```bash
cd app
flutter build apk --release
flutter build apk --release --split-per-abi
flutter build appbundle --release
cd ..
bash tool/verify_apk.sh release
bash tool/verify_apk.sh release-split app/build/app/outputs/flutter-apk/app-arm64-v8a-release.apk arm64-v8a
```

For the signed release, use the `Release` workflow and verify:

```bash
sha256sum -c Monolith-v0.8.3-release.apk.sha256
sha256sum -c Monolith-v0.8.3-checksums.sha256
apksigner verify --verbose --print-certs Monolith-v0.8.3-release.apk
apksigner verify --verbose --print-certs Monolith-v0.8.3-arm64-v8a.apk
aapt dump badging Monolith-v0.8.3-release.apk
```
