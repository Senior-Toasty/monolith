# Original Game Audit — Monolith (Godot 3.5 recovery)

Status: Phase 0 complete. This document is the evidence base for the migration. It records what the original project actually contains and how it behaves. It is not a design wish list.

Canonical source: `recovered-project.zip`
- SHA-256: `3dd32ff55579aa0d9c38ed6842ef7a320e9be920926dd0c3206dea79bea785d5`
- Entries: 619
- Extracted reference copy: `original-godot/` (byte-for-byte verified by `tools/validate_original_project.py`)
- Recovery log: `original-godot/gdre_export.log`
  - GDRE Tools v2.7.4
  - Engine: Godot 3.5.0-stable (bytecode revision 13)
  - 673 files verified/extracted from the PCK; 54 scripts decompiled; 314 imported resources converted; 0 failures
  - Project config saved; use Godot 3.5.0 to edit the original

The original project is a Godot Wild Jam 80 entry named `Godot Wild Jam 80 (Controlled Chaos)`. It is a 2D isometric action game with a sword, dash, cleansing shrines, one enemy type, shops, and a looping section flow. There is no title screen, no save system, no boss, and no ending state.

## 1. Repository state at Phase 0 start

The GitHub repository contained only:
- `README.md` (one line: Monolith is a 2D action roguelite for Android, built with Flutter/Dart and Rust)
- `recovered-project.zip`

None of the six required project documents existed. No Flutter, Dart, Rust, Android, CI, or test scaffolding existed. The original project had to be located inside the ZIP; it was not at a documented path.

## 2. Original project layout

```
original-godot/
  project.godot
  default_bus_layout.tres
  default_env.tres
  icon.png (+ .import)
  gdre_export.log
  dash_node.gd                  # empty, unreferenced stub
  enemy_class.gd                # empty Node stub, unreferenced
  level_block_class.gd          # empty Node stub, unreferenced
  tile_class.gd                 # class_name tile_class, used
  fonts/
    BebasNeue-Regular.ttf       # used
    Pixeled.ttf                 # unreferenced
    Retro Gaming.ttf            # unreferenced
    BBCodeShake.gd              # RichTextShake effect, not used by any scene
  globals/
    global_stats.gd             # autoload: run state, health, currency, prices
  levels/
    test_level.tscn             # main scene
  sounds/                       # 14 MP3 files
  html/                         # exported-web icons only, no export preset
  assets/
    camera/                     # player camera + shake
    currency/                   # coin pickup
    enemies/
      enemy_class.gd            # base enemy
      enemy_2/                  # Mumford: scene, sprites, spear, beam
      wave_spawner/             # wave spawner
    environment/
      background_gradient.png
      check_point_ruin/         # checkpoint scene, never instanced
      dynamic_tile_wall/        # hall sections, tile walls, container script
      enter_level_area/         # transition trigger
      floor_tiles/              # isometric floor tile, pedestal
      level_particles.tscn
      next_level_button/        # paid section gate
      shop/                     # four-upgrade shop
      skill_shrine/             # cleansing shrine
      tile_sections/            # intro, combat sections, level block base
    hud/                        # HUD, health, dash, currency
    lighting/                   # light textures
    main_player/                # player, timers, dust, breath, dash effects
    sword/                      # sword, slashes, ground sword
```

Inventory by extension (619 files, about 5.5 MB extracted):

| Extension | Count | Notes |
|---|---:|---|
| `.import` | 260 | Godot import metadata; no `.import` cache was recovered |
| `.png` | 246 | sprite frames, tiles, UI, lighting |
| `.gd` | 54 | 50 scripts with `_ready`; several are empty or unused |
| `.tscn` | 38 | scenes |
| `.mp3` | 14 | 7 music stems + SFX |
| `.ttf` | 3 | 1 used, 2 unused |
| `.tres` | 2 | audio bus layout, default environment |
| `.log` | 1 | GDRE recovery report |
| `.godot` | 1 | project config |

## 3. Engine configuration (`project.godot`)

- Config version: 4 (Godot 3.5)
- Application name: `Godot Wild Jam 80 (Controlled Chaos)`
- Main scene: `res://levels/test_level.tscn`
- Icon: `res://icon.png`
- Autoloads:
  - `GlobalStats` = `res://globals/global_stats.gd`
  - `PlayerHud` = `res://assets/hud/player_hud.tscn`
- Display:
  - Base size: 640 × 360
  - Test size: 1280 × 720
  - Stretch mode: `2d`
  - Stretch aspect: `keep_height`
- Global classes:
  - `RichTextShake` → `res://fonts/BBCodeShake.gd` (unused)
  - `enemy_class` → `res://assets/enemies/enemy_class.gd`
  - `level_block_class` → `res://assets/environment/tile_sections/level_block_class.gd`
  - `tile_class` → `res://tile_class.gd`
- Physics layer names:
  1. Main Player
  2. Walls
  3. Player Hurt
  4. Object Hurt
  5. tile_wall
  6. tile_check
  7. floor_check
  8. cleansing_area
  - Layer 9 is used by the enemy body but has no name.
- Audio buses (`default_bus_layout.tres`): `drums`, `drums_light`, `guitar_rhythm`, `guitar_melody`, `guitar_background`, `piano_chords`, `piano_melody`, all sending to Master. Default state mutes every stem except `piano_chords`.
- Environment: `default_env.tres` uses a procedural sky; the game is effectively 2D with `CanvasModulate` tinting and `Light2D` textures.
- No `export_presets.cfg` was recovered. The original build target is not recorded; the presence of `html/` icons suggests a web export was considered or used.

## 4. World, camera and rendering model

This is an isometric 2D game, not a plain top-down game.

- World units are pixels, y-down.
- Floor tiles use a diamond footprint: `CollisionPolygon2D` polygon `(0,-16), (-32,0), (0,16), (32,0)` in `assets/environment/floor_tiles/test_tile.tscn`.
- Tile placement follows a 32 × 16 pixel grid: x changes by 32, y changes by 16 between neighbouring tiles. Tile art is 128 × 128 with transparent overhang.
- Player movement input halves the vertical axis before normalising:
  - `input_vector.y = (down - up) / 2`
  - This is isometric foreshortening, not a bug.
- Actors are children of a `YSort` node (`groups=["ysort"]`), so draw order is by Y position.
- Tile draw layers:
  - Tile body `z_index = -2`
  - Tile wall sprite `z_index = -13`
  - Pillar `z_index = -1`
  - Sword switches `z_index` to 1 while hovering above a shrine, otherwise 0.
- Camera:
  - `Camera2D` with initial `zoom = (0.4, 0.4)`.
  - Follows the player; adds a small `offset_h`/`offset_v` lean based on player velocity.
  - Shake: `shake_strength` decays by `10 * delta`; each frame offset is random within ±strength; also triggers controller vibration for 0.2 s with strength clamped to 0.3–1.0.
  - Section changes tween zoom over 0.5 s with `TRANS_BACK`/`EASE_IN_OUT`.
- Background: `background_gradient.png` (640 × 180) as a `Sprite` on a `CanvasLayer` with layer −5, scaled to cover the view; `CanvasModulate` tints the world; large additive `Light2D` textures provide sky/room lighting.
- Level particles: 2,000 particles in the intro scene, 900 in later sections; a drifting star gradient. Cosmetic only.

## 5. Scene graph and game flow

### 5.1 Main scene

`levels/test_level.tscn` contains:
- `level_blocks`:
  - `intro_area` (`intro_section.tscn`, `hidden_section = false`)
  - `intro_combat` (`intro_combat.tscn`, `hidden_section` defaults to `true`) at `(-22, 14)`
- `ysort`:
  - `sky_light` (`Light2D`)
  - `main_player` at `(-607, 391)`
  - three `skill_shrine_node` instances at `(-64,-6)`, `(-476,620)`, `(-688,355)`
  - two `ground_dash` pickups at `(-580,341)` and `(-535,328)`
  - three `ground_pedestal` instances
  - `ground_sword` at `(-222,44)` (the player starts unarmed)
  - tutorial labels: `[space] to dash`, `attack [left click]`
- `CanvasModulate` color `(0.310, 0.651, 0.580)`
- `CanvasLayer` background sprite
- `level_particles`
- `audio`: seven `AudioStreamPlayer`s, all autoplay, one per music stem

### 5.2 Section chain

The effective chain is:

```
test_level
  intro_area (visible starting area)
  intro_combat (hidden; first gate)
    -> intro_game_loop
      -> hall_section
        -> combat_section_1
          -> hall_section_2
            -> combat_section_2
              -> hall_section
                -> combat_section_1
                  -> ... repeats
```

`new_level_load` values:

| Scene | Next scene | Button cost |
|---|---|---:|
| `intro_combat` | `intro_game_loop` | 1 (default) |
| `intro_game_loop` | `hall_section` | 0 |
| `combat_section_1` | `hall_section_2` | 0 |
| `combat_section_2` | `hall_section` | 0 |
| `hall_section` | `combat_section_1` | 1 (default) |
| `hall_section_2` | `combat_section_2` | 1 (default) |

`intro_section` has no `new_level_load`, but it contains an off-map `next_level_button` at `(-1335,572)` and `enter_level_area` at `(-1362,800)`. Its tiles only span roughly x `-689..+91`, y `0..640`, so this gate is unreachable in normal play. Treat it as vestigial; do not reproduce it as a working gate without a decision.

The exact first-gate path is inferred from scene positions: the player walks through the visible intro area, picks up the sword, cleanses a shrine for a coin, then reaches `intro_combat`'s gate near `(-22,14)`. Phase 0 did not script a full playthrough, so confirm this path during the Phase 4 side-by-side test.

### 5.3 Transition mechanics

`level_block_class.gd` (used by `intro_combat`, `intro_game_loop`, `combat_section_*`, `hall_section*` via `hall_section.gd`) and `tile_section_container.gd` (used by `intro_section`) implement transitions:

1. A `next_level_button` has a `player_area` that fades the cost prompt in/out, and a `button_area` with `collision_mask = 16` (layer 5, `tile_wall`; the player body is on layers 1 and 5, so this detects the player).
2. When the player enters the paid area with enough currency, the button:
   - calls `body._forced_dash()` (a fixed-direction dash `(0.89, -0.44)`, spending a dash charge if available),
   - subtracts `cost`,
   - calls `GlobalStats._player_heal()` (full heal),
   - plays the step sound, sets the floor button to `down`,
   - emits `show_level`.
3. The section's `_show_tiles()`:
   - enables the `enter_level_area` collision,
   - frees every node in group `objects` (enemies, shrines, shops, next-level buttons, particles, etc.),
   - fades in its tiles, staggered by 0.05 s per tile.
4. Entering `enter_level_area`:
   - marks the section active and disables the enter collision,
   - applies mood (`CanvasModulate` color and background color tween over 0.5 s),
   - applies camera zoom (0.5 s tween),
   - applies audio bus mute settings instantly,
   - calls `_level_effect()` (only `intro_combat` overrides it: spawns two Mumfords),
   - fades out sibling level blocks (but not `self`; see defects),
   - loads `new_level_load` at `next_level_pos`,
   - starts the wave spawner if `wave_section`.

### 5.4 Section settings

| Section | `hidden_section` | `wave_section` | Camera zoom | Canvas tint | Background | Wave cap |
|---|---|---|---:|---|---|---:|
| `intro_area` | false | false | 0.4 (initial) | none applied | none applied | — |
| `intro_combat` | true | false | 0.4 (default) | `(0,0,0,0)` default | default transparent | — |
| `intro_game_loop` | true | true | 0.5 | `(0.800, 0.427, 0.098)` | `(0.302, 0.216, 0.102)` | 2 |
| `combat_section_1` | true | true | 0.6 | `(0.800, 0.427, 0.098)` | `(0.302, 0.216, 0.102)` | 25 |
| `combat_section_2` | true | true | 0.8 | `(0.357, 0.059, 0.051)` | `(0.094, 0.063, 0.024)` | 25 |
| `hall_section` | true | true | 0.4 (default) | `(0.310, 0.651, 0.580)` | white | 16 |
| `hall_section_2` | true | true | 0.4 (default) | `(0.310, 0.651, 0.459)` | white | 16 |

Audio stem settings per section are in `audio_settings` arrays. Each entry is `[bus_name, muted]`. Example: `intro_game_loop` enables drums, guitar_background, guitar_melody, piano_melody; disables drums_light, guitar_rhythm, piano_chords. The full arrays are in the scene files and must be extracted, not guessed.

`intro_combat` has no `canvas_mod_color`/`background_color` override, so it tweens to transparent black. The transition is normally immediate, so this is a latent visual bug.

## 6. Gameplay systems inventory

### 6.1 Player character and movement

Evidence: `assets/main_player/main_player.gd`, `main_player.tscn`, camera, timers.

- One player character. No character select, no naming, no skins.
- Body: `KinematicBody2D`, `collision_layer = 17` (layers 1 and 5), `collision_mask = 2` (Walls).
- Collision shape: capsule radius 2, height 2, at `(0,10)`, rotated 90°. The body is deliberately tiny; the hurt area is larger.
- Hurt area: `Area2D` layer 4 (`Player Hurt`), mask 0; capsule radius 5, height 10 at `(0,2)`.
- Floor area: `Area2D` layer 64, mask 64 (`floor_check`); capsule radius 2, height 4 at `(0,10)`.
- Sprite: 32 × 32 frames.
- Speed: 85 px/s.
- Acceleration and friction: `85 * 10 = 850 px/s²`.
- Input: x = right − left; y = (down − up) / 2; then normalised.
- Movement uses `move_and_slide`.
- `dead` stops processing except idle animation.
- No jump, no gravity, no stamina.

Must preserve: movement speed/acceleration/friction, the halved vertical axis, the small body vs larger hurtbox, the isometric feel, and the sprite animation set.

### 6.2 Controls and input handling

`project.godot` input map:

| Action | Keyboard / mouse | Controller |
|---|---|---|
| `movement_up` | W, Up | Left stick up, D-pad up |
| `movement_down` | S, Down | Left stick down, D-pad down |
| `movement_left` | A, Left | Left stick left, D-pad left |
| `movement_right` | D, Right | Left stick right, D-pad right |
| `dash` | Space | Button 0 (A) |
| `attack` | Left mouse button | Button 5 (RB) |
| `cleanse` | F | Button 2 (X) |
| `return_sword` | Right mouse button | Button 1 (B) |
| `start` | Enter | Buttons 22 and 11 (Start/Select) |
| `1` | 1 | — (debug spawn) |
| `controller_activation` | — | Any stick/button 0–3 |
| `keyboard_mouse_activation` | Mouse 1/2, Space, WASD | — |

Aim:
- If `GlobalStats.keyboard_and_mouse_support` is true, the sword pivot looks at the global mouse position.
- Otherwise it uses the right stick (same movement axes) and only rotates when magnitude > 0.8.
- Input source switches on controller activation and keyboard/mouse activation.
- There is no touch input in the original.

Pause:
- `start` toggles `get_tree().paused` and a full-screen `pause_rect` with the word "paused".
- No resume/menu buttons; pressing start again resumes.
- The HUD has `pause_mode = 2`, so it keeps processing while paused.

Debug:
- Pressing `1` spawns a Mumford next to the player. This is a developer cheat, not player-facing content.

Must preserve: all actions and their semantics, aim behaviour, pause toggle, and the ability to play with keyboard/mouse and controller. Touch controls are a new Android requirement, not a replacement for the original schemes.

### 6.3 Combat and abilities

#### Sword acquisition

- The player starts unarmed. `ground_sword` sits at `(-222,44)` in the intro area.
- Entering its area hides it, spawns the sword at its position, plays `unsheath.mp3`, and frees the pickup.
- After pickup, the sword follows the player.

#### Sword idle and placement

- Idle: the sword lerps toward `sword_resting_position` (10, −6); it bobs ±3 px with a repeating tween; rotation leans ±20° based on horizontal movement.
- The sword is a separate `Node2D` in group `sword`, not a child of the player.

#### Three-hit combo

| Hit | Attack duration | Player lunge speed | Slash animation | Slash damage | Camera shake |
|---:|---:|---:|---|---:|---:|
| 1 | 0.30 s | 50 | `attack_0`, 6 frames @ 16 fps | 1.0 | 9 |
| 2 | 0.40 s | 60 | `attack_1`, 7 frames @ 16 fps | 1.5 × `damage_power` | 9 |
| 3 | 0.60 s | 100 | `attack_2`, 7 frames @ 16 fps | 2.0 (not multiplied by `damage_power`) | 12 |

- Attack input is blocked while the shop is showing, while dashing, and while falling.
- Pressing attack while attacking queues the next hit; holding attack re-queues.
- `attack_timer` sets `currently_attacking = false`; `attack_time_out` returns the sword to idle after `duration + 0.05 s`.
- The slash spawns at `pivot_end` (26 px from the pivot), rotated to the pivot angle; the player lunges in the aim direction; lunge speed decays at 500 px/s².
- Slash collision polygons differ per hit; each is enabled only for its hit.
- Enemy hit reaction: white shader flash for 0.2 s, hit sound with random pitch 0.7–1.2, knockback `velocity += area_direction` (1 px/s), health reduction by `slash.damage`.
- Enemy death: fade 0.3 s, free. No drop, no score, no currency.
- The slash also fades its `Light2D` over 0.2 s.
- Camera shake is triggered by the slash's area overlap; body-overlap handlers exist but are dead because slash masks only layer 8.

#### Dash

- Starts with `max_dashes = 0`; the player must pick up ground dash pickups. The intro area has two.
- Each dash spends one charge.
- Recharge time: 2 s per charge.
- Spending a charge interrupts charging on all other charges (`_stop_all_charges`), so charges refill one at a time.
- Dash speed: `85 * 3.75 = 318.75 px/s`.
- Dash speed decays by `85 * 6.5 = 552.5 px/s²`.
- Dash direction: current normalised movement input.
- Requirements: a dash charge, not already dashing, not falling, not swinging, and non-zero movement input.
- During dash: hurt collision disabled, collision layer bit 4 disabled, sprite unshaded, dash shadow frames emitted every 0.05 s.
- Dash lasts until the dash animation finishes (10 frames @ 20 fps = 0.5 s).
- `can_dash` and `can_dash_timer` exist; the timer is unused.

#### Cleansing

- The player must be inside a skill shrine's `player_area`; the shrine sets `can_cleanse = true` and `cleanse_node = self`.
- Pressing `cleanse` while not attacking, dashing, or falling starts `CLEANSING`.
- The sword flies to the shrine (`lerp` 0.05), spins to 1260°, hovers above the shrine.
- After `cleanse_animation_timer` (default 1 s), the sword plunges to the shrine position, spins to 1080°, plays the `cleanse` animation (6 frames @ 100 fps), shows the cleanse effect (9 frames @ 20 fps), and sets `shrine.cleansing = true`.
- The shrine adds `GlobalStats.cleanse_power` to `progress.value` every rendered frame while `cleansing` is true. `progress.max_value = 2000`.
  - At 60 fps with base `cleanse_power = 1.5`, this is about 90 units/s, or about 22 s.
  - The shrine's own timer also adds 1 unit per second.
  - This is frame-rate dependent. The port must normalise to a fixed 60 Hz equivalent and document the deviation.
- Cleansing completes when `progress.value >= 2000`; the shrine disables its cleansing collision, spawns one coin at `sword_position + (0,15)`, and plays `monolith done.mp3`.
- Right-click / controller B returns the sword: state returns to idle, `shrine.cleansing = false`, cleanse checks off.
- If the shrine is freed while cleansing, the sword returns to idle.
- The sword's `cleanse_area` (`mask = 128`) and the shrine's `cleansing_area` (`layer = 128`) exist, but neither has a signal handler; progress is driven by the boolean, not by the area overlap. Treat the area as legacy.

#### Health, damage and status

- `GlobalStats.max_health = 3`; `health` starts at max.
- Player damage:
  - If `can_be_hurt`, set `can_be_hurt = false`, subtract from `GlobalStats.health`, update HUD, set `get_tree().paused = true` for 0.2 s (hit-stop), then unpause.
  - Camera shake 10.
  - Start 2 s invulnerability: hurt collision disabled, modulate flash tween, then restore.
  - If health ≤ 0, game over: `dead = true`, player `dead = true`, HUD shows "you died" overlay. No restart path.
- Fall:
  - `floor_area` checks overlapping bodies. If there are none, or the first overlapping body's modulate alpha is 0 (hidden tile), the player falls.
  - Fall tween: scale to 0.1 and fade over 0.2 s.
  - Respawn at `last_known_safe_position` (initial `(85,-45)`, updated on dash), take 1 damage, camera shake 10, play `awaken` (5 frames @ 14 fps), then `falling = false`.
  - This is the only respawn mechanic.
- Enemy status:
  - `stun` state exists but no code ever enters it. `stun_timer` has no wait time and no logic that sets state to `STUNNED`.
  - `attacking` boolean is unused.
- No poison, burn, bleed, slow, knockback status, or elemental system.
- No health pickups in the world. Healing comes from the next-level button (full heal) and from the shop's health upgrade (HUD heals; see defects).

Must preserve: 3 health, 2 s invulnerability, 0.2 s hit-stop, camera shake, fall/respawn, the "you died" state, and the lack of a restart unless a later decision adds one.

### 6.4 Enemies and bosses

Only one enemy exists: Mumford (`assets/enemies/enemy_2/mumford.tscn`, script `mumford.gd`). `enemy_1` is declared but never assigned. `all_enemies` contains only Mumford. There is no boss.

Mumford:
- `KinematicBody2D`, group `enemy` and `objects`.
- `collision_layer = 256` (layer 9, unnamed), `collision_mask = 274` (Walls + tile_wall + layer 9).
- Body capsule radius 3, height 6, at `(5,10)`, rotated 90°.
- Hurt area: `Area2D` layer 8 (`Object Hurt`), mask 0; capsule radius 7, height 6 at `(4,-2)+(1,5)`.
- Attack area: `Area2D` layer 0, default mask 1 (Main Player); huge capsule radius 241, height 330. It detects the player body and triggers the attack state.
- Sprite: 64 × 64 frames.
- `max_health = 5`, `damage = 1`, `speed = 20`, `acceleration = 600`.
- Spawn effect: fade/scale tween over about 0.5 s; `spawned` becomes true after it.
- State machine:
  - `IDLE`: plays `idle` (16 frames @ 12 fps, loop). If `idle_timer.time_left == 0`, start it (default 1 s).
  - `WALKING_TO_PLAYER`: plays `walk` (12 frames @ 12 fps, loop); direction to player; `velocity = move_toward(direction * speed, acceleration)`; `move_and_slide`.
  - `WANDERING`: plays `walk`; moves in the current direction; `move_and_collide`; bounces direction on collision.
  - `ATTACKING`: stops idle/walk; plays `attack` (7 frames @ 12 fps, one-shot); starts `attack_timer` (1.5 s); disables attack collision; waits for animation finish; spawns three `beam_start` telegraphs at `ground_pos_1..3`.
  - `STUNNED`: plays `stun` (same 16 idle frames @ 5 fps, loop); stops timers; unreachable.
- Idle timeout: `rand_range(0,3)`; if ≥ 2, walk to player; otherwise wander toward the player and bounce. `walk_timer` = 3 s; on timeout return to idle and re-enable attack collision.
- Attack timer timeout: spawn three `spear_vertical` instances at `player.global_position + (rand(-45,45), rand(-40,40))`; then `attacking = false` and re-run idle timeout.
- `beam_start`:
  - 8 frames @ 16 fps, loop = true.
  - Plays `default`, yields `animation_finished`, frees itself.
  - Runtime probe showed it is freed by frame 60, so the loop flag did not prevent the signal in Godot 3.5.3. Not a leak.
- `spear_vertical`:
  - Travel time 1 s; `travel_spear` moves from y −2000 to y 3 with fade-in; shadow fades/scales from 2× to 1×.
  - After travel, enable `damage_area` collision; hide shadow; show `landed_spear` and `landing_animation`; play landing effect (6 frames @ 16 fps); choose landed variant 1–4.
  - After landing animation, disable damage collision.
  - Fade out over 0.2 s after a 3 s delay; free.
  - Damage = 1. `damage_area` layer 0, mask 4 (`Player Hurt`).
  - There is no explicit damage handler in `spear_vertical.gd`; the player's `health_area` handler receives the overlap and applies `area.get_parent().damage`. Runtime probe confirmed player health 3 → 2.
  - The static masks look one-way (player health area has mask 0), but the Godot 3.5.3 probe showed the player handler receiving the overlap. Do not infer broken combat from the masks alone; verify in the runtime before changing collision wiring.
- `mumford_spear.tscn` / `mumford_spear.gd` (horizontal spear) exist but are not referenced by any scene or script. Unused.
- `walk_area_area` on the vertical spear is unused.

Must preserve: Mumford's tuning, state machine, telegraph, spear pattern, damage, and spawn effect. No boss or additional enemy should be invented in the port.

### 6.5 Waves, progression and difficulty

`assets/enemies/wave_spawner/wave_spawner.gd`:
- `base_spawn_amount = 2`.
- `iterations` starts at 0 and increments up to 6.
- Each spawn wave spawns `base_spawn_amount + iterations` enemies, capped by `max_enemies`.
- Spawn timer: 16 s.
- `_start()` spawns immediately, then starts the timer.
- Spawn positions: 10 `Position2D` children; shuffled each wave; spawn index wraps.
- Enemies are added to the `ysort` node.
- `max_enemies`: 16 default; 25 in `combat_section_1/2`; 2 in `intro_game_loop`.
- If the enemy count is at the cap, the timer returns early and does not increment `iterations`.
- Difficulty does not carry between sections: each section instance has its own `iterations` starting at 0.
- There is no global difficulty curve, no wave counter UI, no boss wave, no victory condition.
- The section loop is the progression: `hall -> combat_1 -> hall_2 -> combat_2 -> hall ...`, with shops and shrines resetting per section instance.

Must preserve: spawn counts, caps, timer, random positions, and the fact that difficulty is local to a section. Do not add a global escalation system unless explicitly requested.

### 6.6 Currency, shops and upgrades

#### Currency

- Source: one coin per completed shrine.
- `currency_node`:
  - Sprite `currency_icon.png` (7 × 13), bobbing tween.
  - `_process` moves toward `player[0].global_position + (0,10)` at 120 px/s, always (`move_to_player = true`).
  - `pickup_area` (layer 0, default mask 1) detects the player body; increments `GlobalStats.currency` by 1, plays its `AudioStreamPlayer`, fades/scales the sprite, then frees.
  - The `AudioStreamPlayer` has no `stream` assigned. `sound.play()` does nothing, and `yield(sound, "finished")` never resumes. Runtime probe: currency incremented 0 → 1, but the coin node was still valid after 180 frames. This is a confirmed leak.
- Currency is global run state (`GlobalStats.currency`), persists across sections, resets on app restart.

#### Shops

`assets/environment/shop/shop.tscn` / `shop.gd`:
- The shop is a `Node2D` in groups `check_point` and `objects`.
- It appears on tiles with `shop_tile = true` (`hall_section`, `hall_section_2`).
- `shop_area` (layer 0, default mask 1) detects the player. Entering sets `GlobalStats.shop_showing = true` and fades the menu in; exiting sets it false and fades out.
- The menu has four buttons, each with an animated card (28 frames @ 20 fps, loop) and a price label.
- Prices start at 1 and increase by 1 after each purchase. Prices are global (`GlobalStats.damage_price`, `cleanse_price`, `health_price`, `dash_price`) and do not reset between shops or sections.
- Effects:
  - Damage: `damage_power += 0.2`; price += 1.
  - Cleanse: `cleanse_power += 1.5`; price += 1.
  - Health: `max_health += 1`; HUD adds a heart and heals all HUD hearts; `GlobalStats.health` is **not** updated. This creates a mismatch between HUD and internal health. Price += 1.
  - Dash: `max_dashes += 1`; `dashes = max_dashes`; HUD adds a dash node; price += 1.
- Purchases only happen if `currency >= price`.
- The shop is also in group `check_point`, but it has no `_deactivate` method; the checkpoint system would error if it tried to deactivate it.
- Attacking is blocked while `GlobalStats.shop_showing` is true.

#### Checkpoints

`check_point_ruin.tscn` / `check_point_ruin.gd` exist and are in group `check_point`, but no scene instances the checkpoint. `GlobalStats.respawn_point` is only set by checkpoints, so it is never used in normal play. The actual fall respawn uses the player's `last_known_safe_position`. Treat checkpoints as dead content.

Must preserve: one coin per shrine, coin attraction, global currency, four upgrades, price escalation, shop show/hide, and the full heal on section transition. Decide whether to preserve or fix the health-upgrade mismatch and the coin leak.

### 6.7 Animations and visual effects

All animations are Godot `SpriteFrames`. Frame order is **not** numeric filename order; it is the order listed in the `.tscn`. For example, the player `idle` animation order is `idle_4, idle_12, idle_16, ...`, not `idle_1, idle_2, ...`. Any asset pipeline must extract the exact frame sequence from the scene files.

| Owner | Animation | Frames | Speed (fps) | Loop |
|---|---|---:|---:|---|
| Player | `idle` | 16 | 14 | yes |
| Player | `walk` | 10 | 14 | yes |
| Player | `dash` | 10 | 20 | no |
| Player | `awaken` | 5 | 14 | no |
| Player | `fallen` | 5 | 14 | no |
| Player dust | `dust_1` | 5 | 14 | no |
| Player dust | `dust_2` | 5 | 14 | no |
| Player breath | `default` | 8 | 14 | no |
| Player dash shadow | `dash` | 10 | 0 (frame selected manually) | no |
| Sword | `idle` | 1 | 0 | no |
| Sword | `cleanse` | 6 | 100 | no |
| Sword cleanse effect | `default` | 9 | 20 | yes |
| Slash | `attack_0` | 6 | 16 | no |
| Slash | `attack_1` | 7 | 16 | no |
| Slash | `attack_2` | 7 | 16 | no |
| Mumford | `idle` | 16 | 12 | yes |
| Mumford | `walk` | 12 | 12 | yes |
| Mumford | `attack` | 7 | 12 | no |
| Mumford | `stun` | 16 | 5 | yes |
| Mumford beam start | `default` | 8 | 16 | yes |
| Vertical spear | `default` (landing effect) | 6 | 16 | no |
| Vertical spear | `1`–`4` (landed variants) | 1 each | 5 | no |
| Horizontal spear (unused) | `idle` | 1 | 0 | no |
| Horizontal spear (unused) | `hit` | 5 | 14 | no |
| Health node | `full` / `empty` | 1 each | 5 | yes |
| Health flash | `flash` | 4 | 14 | no |
| Next-level button | `up` / `down` | 1 each | 5 | yes |
| Next-level show | `default` | 12 | 30 | yes |
| Shop card | `default` | 28 | 20 | yes |
| Checkpoint | `on` | 4 | 5 | yes |
| Checkpoint | `off` | 1 | 5 | yes |
| Checkpoint waterfall | `default` | 4 | 16 | yes |
| Currency | no AnimatedSprite | — | — | — |

Visual effects:
- White hit flash on Mumford via a `ShaderMaterial` with a canvas item shader that replaces RGB with white while preserving alpha. `enable_effect` is toggled for 0.2 s.
- Camera shake and controller vibration on hits, falls, and cleanse completion.
- Dash shadow trail (10 frames emitted every 0.05 s).
- Dust puffs while walking (timer 0.28 s), breath puffs while idle (timer 1.12 s).
- Slash `Light2D` fades out over 0.2 s.
- Shrine progress `TextureProgress` (max 2000) and text prompt "cleanse [f]".
- Shop cards animate continuously.
- Level particles: 2,000 stars in intro, 900 in later sections.
- Lighting: `CanvasModulate` tint, `Light2D` textures (`sky_light.png` 9000 × 1080, `room light.png` 900 × 500, `light_ray_2.png` 900 × 600, `lantern light 2.png` 320 × 320, `small_orb.png` 1920 × 400, `doorLight.png` 449 × 205, `hud lantern light.png` 128 × 128).
- Background gradient 640 × 180.
- No screen-space post-processing beyond lighting/blend modes.

Must preserve: all animation frame sequences, speeds, loop flags, the hit flash, camera shake, dash trail, dust/breath, shrine progress, particles, and lighting mood. Do not replace the art style.

### 6.8 Audio and sound effects

| File | Loop | Use |
|---|---|---|
| `drums.mp3` | yes | music stem |
| `drums_light.mp3` | yes | music stem |
| `guitar_rhythm.mp3` | yes | music stem |
| `guitar_background.mp3` | yes | music stem |
| `guitar_melody.mp3` | yes | music stem |
| `piano_chords.mp3` | yes | music stem |
| `piano_melody.mp3` | yes | music stem |
| `monolith done.mp3` | no | shrine completion |
| `sword_hit_3.mp3` | no | Mumford hit sound |
| `unsheath.mp3` | no | sword pickup |
| `woosh.mp3` | no | sword swing |
| `theme.mp3` | yes | **unreferenced** |
| `sword_hit.mp3` | no | **unreferenced** |
| `sword_hit_2.mp3` | no | **unreferenced** |

- Music is seven synchronized stems, one `AudioStreamPlayer` each, all autoplay in `test_level`. Section transitions mute/unmute stems via `AudioServer.set_bus_mute` according to `audio_settings`.
- `default_bus_layout.tres` starts with all stems muted except `piano_chords`. The intro area uses `tile_section_container.gd`, which does not apply audio settings, so the intro plays only `piano_chords` until the first `level_block_class` transition.
- Bus volumes are set in the layout (e.g., drums −0.13 dB, drums_light −17.02 dB, guitar_rhythm 0.66 dB, guitar_melody −6.58 dB, guitar_background −10.07 dB, piano_chords −4.25 dB, piano_melody −15.20 dB).
- The currency pickup has no sound assigned; the code attempts to play and wait for a stream that does not exist. This is the confirmed leak.
- There is no master volume setting, no music/SFX toggles, and no persistence of audio settings.

Must preserve: the seven-stem layered music, per-section mute patterns, bus volumes, and the used SFX. Decide whether to add a coin sound (do not invent one without approval).

### 6.9 Scenes and game flow summary

- One main scene, no title screen, no menus beyond pause and game-over overlays.
- No scene for settings, credits, or save slots.
- Section transitions are the only scene changes; they load new level blocks additively and fade old ones.
- The game loops sections indefinitely. The only "ending" text is `thanks for playing!` in `hall_section_2`; it does not stop the game.
- No victory, no score, no run timer, no death counter.
- No restart after death; the app must be restarted.

Must preserve: the section flow, transition feel, camera/mood/audio changes, and the loop. Adding a title screen/menus is required for Android UX, but it must not change gameplay.

### 6.10 Assets, fonts and licensing

- 246 PNGs, 809 KB total. Most are tiny pixel-art frames:
  - 32 × 32: player frames, sword, many effects (93 files)
  - 64 × 64: Mumford frames, some effects (66 files)
  - 44 × 24: shop cards (40 files)
  - 128 × 64: slash frames (20 files)
  - 128 × 128: tiles, shrine, some effects (13 files)
  - 900 × 500 / 900 × 600 / 9000 × 1080 / 320 × 320 / 1920 × 400: lighting textures
  - 640 × 180: background gradient
  - 7 × 13: currency icon
  - 64 × 64: app icon
  - 800 × 600, 180 × 180: HTML export icons
- 14 MP3s, 4.2 MB total.
- 3 TTFs:
  - `BebasNeue-Regular.ttf` — Copyright 2019 The Bebas Neue Project Authors; SIL Open Font License 1.1. Used throughout the HUD, labels, shop, and buttons.
  - `Pixeled.ttf` — Copyright OmegaPC777 2016; FontStruct Non-Commercial License. **Unreferenced. Do not ship without a licensing decision.**
  - `Retro Gaming.ttf` — Copyright © 2019 Vasily Draigo aka Daymarius; All rights reserved. **Unreferenced. Do not ship without a licensing decision.**
- No LICENSE, COPYING, THIRD_PARTY_NOTICES, or attribution file exists in the recovered project. The ownership/licensing status of the art, music, and SFX is not established by the repository. This is a release blocker until the user confirms rights.

Must preserve: the pixel-art identity and Bebas Neue typography. Do not ship unused fonts. Do not assume the music/SFX are licensed for redistribution.

### 6.11 Plugins and external dependencies

- No `addons/`, `plugin.cfg`, GDNative, GDExtension, C#, or external libraries.
- The only engine dependency is Godot 3.5.0.
- The recovered project has no `export_presets.cfg`; the original export target is unknown.
- The `html/` directory contains only icons, not an HTML export.

### 6.12 Save data and persistence

- No persistence exists.
- No `ConfigFile`, `File`, `user://`, `OS.save`, or save/load code was found.
- `GlobalStats` is an in-memory autoload: health, currency, prices, upgrades, respawn point, dead flag, shop flag, input mode.
- Closing the app resets the run and all upgrades.
- There are no settings to persist.

Must preserve: no meta-progression and no run save in the initial port. Settings persistence (volumes, control layout, accessibility) is a new Android requirement and must be additive, not a gameplay save.

## 7. Tuning reference (exact values)

| Value | Original |
|---|---:|
| Base resolution | 640 × 360 |
| Stretch | 2D, keep height |
| Player speed | 85 px/s |
| Player accel/friction | 850 px/s² |
| Player vertical input | halved |
| Player max health | 3 |
| Invulnerability | 2 s |
| Hit-stop | 0.2 s |
| Dash speed | 318.75 px/s |
| Dash decay | 552.5 px/s² |
| Dash recharge | 2 s per charge |
| Starting max dashes | 0 |
| Dash pickup count (intro) | 2 |
| Sword combo durations | 0.30 / 0.40 / 0.60 s |
| Sword lunge speeds | 50 / 60 / 100 px/s |
| Sword lunge decay | 500 px/s² |
| Sword damage | 1.0 / 1.5× / 2.0 |
| Slash camera shake | 9 / 9 / 12 |
| Cleanse progress max | 2000 |
| Base cleanse power | 1.5 per frame (60 Hz) |
| Cleanse upgrade | +1.5 |
| Shrine completion reward | 1 coin |
| Mumford health | 5 |
| Mumford damage | 1 |
| Mumford speed | 20 px/s |
| Mumford acceleration | 600 px/s² |
| Mumford idle timer | 1 s |
| Mumford walk timer | 3 s |
| Mumford attack timer | 1.5 s |
| Mumford attack telegraphs | 3 |
| Mumford spears per attack | 3 |
| Spear travel time | 1 s |
| Spear damage | 1 |
| Wave timer | 16 s |
| Wave base count | 2 |
| Wave iterations max | 6 |
| Wave caps | 2 / 16 / 25 |
| Coin attraction speed | 120 px/s |
| Shop price start | 1 each |
| Shop price increment | +1 each purchase |
| Damage upgrade | +0.2 |
| Cleanse upgrade | +1.5 |
| Health upgrade | +1 max |
| Dash upgrade | +1 max, refill |
| Next-level cost | 1 or 0 depending on section |
| Camera zoom range | 0.4–0.8 |
| Camera shake decay | 10 / s |

## 8. Defects, incomplete content and dead code

These are observed in the recovered source. Runtime status is noted where a probe was run.

1. **Coin node leak (runtime confirmed).** `currency_node.gd` waits for `AudioStreamPlayer.finished`, but the player has no stream. The coin increments currency and fades but is never freed. Probe: currency 0 → 1, coin still valid after 180 frames.
2. **Health upgrade mismatch (static).** `GlobalStats._increase_max_health()` increments max health and heals HUD hearts but does not update `GlobalStats.health`. HUD and internal health can disagree.
3. **Intro area gate is off-map (static).** `intro_section` has a next-level button at `(-1335,572)` and enter area at `(-1362,800)`, outside its tile extents, with an empty `new_level_load`. It is not a normal path.
4. **Old level block is not faded (static).** `_erase_old_level_block()` fades every sibling except `self`; the section that triggers the transition stays alive until a later transition. This can leave overlapping geometry.
5. **Frame-rate-dependent logic (static).** Shrine cleansing adds `cleanse_power` per rendered frame; camera lean uses per-frame lerp constants; some timers assume 60 Hz. The port must use a fixed 60 Hz step and document equivalent values.
6. **Global init ordering (runtime confirmed in probes).** `GlobalStats._ready()` reads `get_nodes_in_group("player")[0]`. In isolated probe scenes the player is added after the autoload, causing `Invalid get index '0'`. The main scene ran headless for 15 s without this error. The port must not depend on autoload/player ordering.
7. **`intro_combat` mood defaults (static).** It has no canvas/background color override, so it tweens to transparent black. The transition is normally immediate.
8. **Unreachable stun state (static).** Mumford defines `STUNNED` and a stun animation, but nothing sets it.
9. **Unused content (static).** `mumford_spear.tscn/.gd`, `check_point_ruin.tscn`, `BBCodeShake.gd`, root `dash_node.gd`, root `enemy_class.gd`, root `level_block_class.gd`, `theme.mp3`, `sword_hit.mp3`, `sword_hit_2.mp3`, `Pixeled.ttf`, `Retro Gaming.ttf`, `all_level_tiles.gd`, and `Position2D3.gd` (only used in one tutorial label) are unused or nearly unused. The validation tool also reports `spear_floor_mark.png`, `dash_icon.png`, `doorLight.png`, `hud lantern light.png`, `light_ray.png`, `small_orb.png`, and the three `html/` icons as unreferenced.
10. **No restart after death (static).** The game-over overlay has no button; the app must be restarted.
11. **No ending (static).** `thanks for playing!` appears in `hall_section_2`, but the section loop continues. There is no boss or victory.
12. **Forced dash material bug (static).** `next_level_button` calls `_forced_dash()`; the player sets unshaded before checking whether a dash charge exists. With zero charges, the material may remain unshaded.
13. **Dead debug key (static).** Pressing `1` spawns a Mumford. This is a developer cheat and should not ship as player-facing behavior.
14. **FPS label is hidden and never updated (static).** Not player-facing.
15. **No mobile input (static).** The original has keyboard/mouse and controller only.
16. **No save/settings (static).** Everything resets on launch.
17. **Shop/checkpoint group collision (static).** The shop is in group `check_point` but lacks `_deactivate`; the checkpoint scene is never instanced.
18. **Cleansing area is legacy (static).** The shrine and sword cleansing areas have no signal handlers; progress is driven by the `cleansing` boolean.
19. **Slash body-overlap handlers are dead (static).** Slash areas mask only layer 8 (`Object Hurt`), so `body_entered` handlers cannot fire. Area overlap still triggers camera shake and enemy damage via the enemy's hurt-area handler (runtime confirmed sword damage).
20. **`intro_section` uses a different base script (static).** `tile_section_container.gd` lacks `_level_effect`, camera zoom, audio settings, and the `level_particles`/`particle_position` references. It is a near-duplicate of `level_block_class.gd`.

## 9. Runtime probes performed in Phase 0

Environment: Ubuntu sandbox, Godot 3.5.3-stable headless binary downloaded from the official GitHub release. A temporary copy of `original-godot/` was used; the repository copy was not modified.

1. **Import validation.** Editor runs generated the `.import` cache; early runs reported missing `.stex`/`.mp3str` files while the scan was still running. Once the cache was present, a subsequent run produced **no errors** and 521 cache files. The project imports cleanly in Godot 3.5.3 after the cache is generated.
2. **Main scene run.** `godot --path /tmp/monolith-godot-test` ran the main scene headless for 15 s with no script errors or runtime errors in the log.
3. **Sword damage probe.** Instantiated `main_player`, `mumford`, and `slash_node`; called `slash._attack(0)` with overlapping areas. Result: `ENEMY_HEALTH_START=5`, `ENEMY_HEALTH_AFTER=4`. Sword damage works.
4. **Spear damage probe.** Instantiated `main_player` and `spear_vertical`; removed the floor area to avoid fall damage; positioned the spear damage area on the player. Result: `PLAYER_HEALTH_START=3`, `HEALTH=2`, `CAN_BE_HURT=False` after 180 frames. Spear damage and invulnerability work.
5. **Currency/beam probe.** Instantiated `main_player`, `currency_node`, and `mumford_beam_start`. Result: `CURRENCY_START=0`, `CURRENCY=1` at frame 60; coin still valid at frame 180 (leak confirmed); beam freed by frame 60 (no leak).

These probes are not a substitute for a full playthrough. They establish that the core damage paths work and that the coin leak is real.

## 10. What must be preserved

Per system:

- **Identity:** isometric 2D pixel art; sword-and-cleansing action; layered music; mood shifts; 640 × 360 presentation; Bebas Neue HUD.
- **Player:** one character, 85 px/s movement, halved vertical input, 3 health, 2 s invulnerability, 0.2 s hit-stop, dash with charges, fall/respawn.
- **Combat:** three-hit sword combo with exact timings, lunge, damage, camera shake, hit flash, hit sound; enemy health 5; no enemy drops.
- **Cleansing:** shrine interaction, sword flight/plunge, progress, coin reward, return sword.
- **Enemies:** Mumford state machine, telegraphs, three vertical spears, damage, spawn effect. No new enemy types or bosses.
- **Waves:** 16 s timer, 2 + iterations, caps, random spawn positions, local difficulty.
- **Currency/shop:** one coin per shrine, global currency, four upgrades, escalating prices, shop show/hide, full heal on transition.
- **Flow:** intro area, intro combat gate, intro gameplay loop, combat/hall section loop, camera/mood/audio changes, loop with no forced ending.
- **Audio:** seven stems, per-section mute patterns, bus volumes, used SFX.
- **Assets:** original art, animation frame order, fonts (Bebas Neue only unless licensed otherwise), no placeholder art.

## 11. What must not be blindly ported

- Do not port Godot's node system, scene inheritance, or `Tween` implementation one-to-one. Port behaviour, not architecture.
- Do not port the `intro_section` off-map gate or the duplicate `tile_section_container.gd`/`level_block_class.gd` split.
- Do not reproduce frame-rate-dependent cleanse progress. Use a fixed 60 Hz equivalent.
- Do not ship the unused non-commercial/all-rights-reserved fonts or unreferenced audio without a licensing decision.
- Do not ship the debug Mumford spawn key or the hidden FPS label.
- Do not invent bosses, meta-progression, characters, elements, or new content. This is a preservation port.
- Do not add placeholder screens or fake buttons. If a feature is not implemented, it does not appear in the UI.

## 12. Open questions for the user

1. **Asset rights:** Can the original art, music, and SFX be redistributed in an Android app? The repository has no license. This blocks a public release.
2. **Bug policy:** Fix the health-upgrade mismatch, coin leak, unreachable intro gate, lingering old block, and forced-dash material bug, or preserve them exactly? Recommendation: fix clear defects while preserving observable gameplay, and document each deviation.
3. **Restart:** Add a restart button to the game-over screen, or preserve the original "restart the app" behaviour? Recommendation: add restart; it is an Android UX necessity, not new gameplay.
4. **Touch controls:** Which scheme? Recommendation: floating left stick for movement, right-side attack/dash/cleanse/return buttons, and right-stick or movement-based aim. Confirm.
5. **Controller support:** Keep the original controller scheme in the Android build? If yes, which package/priority?
6. **Audio:** Use SoLoud for synchronized stems, or a simpler player? Add a coin SFX (the original is silent), or keep silence?
7. **Resolution/aspect:** Keep the 640 × 360 logical canvas letterboxed, or adapt the HUD to modern aspect ratios while keeping the world camera?
8. **Settings persistence:** Add volumes/control layout/reduced-motion settings, or keep everything ephemeral like the original?
9. **Release identity:** Application ID, display name, icon, versioning, and signing ownership.
10. **Distribution:** Google Play or sideloaded APK? This affects target SDK, signing, and policy work.
