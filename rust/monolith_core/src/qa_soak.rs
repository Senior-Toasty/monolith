//! Phase 9 long-session QA.
//!
//! These tests exercise the real `GameCore` for a simulated 30-minute session
//! and a full six-section chain traversed twice. They are host measurements,
//! not device measurements: they prove the simulation stays bounded and cheap,
//! and they record resident memory so a leak shows up as a failed assertion.

use std::time::{Duration, Instant};

use crate::api::core::{
    EnemyDefinition, GameCore, GameEventKind, GateDefinition, InputFrame, RoomTile, SectionColor,
    SectionDefinition, SectionsDefinition, SwordDefinition, WaveDefinition,
};

const TICKS_PER_SECOND: u64 = 60;
const SOAK_SECONDS: u64 = 30 * 60;
const SOAK_TICKS: u64 = SOAK_SECONDS * TICKS_PER_SECOND;

fn input(move_x: f64, move_y: f64, attack: bool) -> InputFrame {
    InputFrame {
        move_x,
        move_y,
        dash_pressed: false,
        aim_x: move_x,
        aim_y: move_y,
        attack_pressed: attack,
        attack_held: attack,
        cleanse_pressed: false,
        return_sword_pressed: false,
    }
}

fn color(r: f64, g: f64, b: f64) -> SectionColor {
    SectionColor { r, g, b, a: 1.0 }
}

fn enemy_template() -> EnemyDefinition {
    EnemyDefinition {
        kind: "mumford".to_owned(),
        x: 0.0,
        y: 0.0,
        max_health: 5.0,
        body_offset_x: 5.0,
        body_offset_y: 10.0,
        body_radius: 3.0,
        hurt_offset_x: 5.0,
        hurt_offset_y: 3.0,
        hurt_radius: 7.0,
    }
}

fn island(min_x: i32, max_x: i32) -> Vec<RoomTile> {
    let mut tiles = Vec::new();
    for x in min_x..=max_x {
        for y in -6..=6 {
            tiles.push(RoomTile {
                x: f64::from(x) * 32.0,
                y: f64::from(y) * 16.0,
            });
        }
    }
    tiles
}

fn soak_section() -> SectionDefinition {
    // Two disconnected islands: the player moves on the near island while the
    // wave spawns on the far one, so the soak stays alive and keeps spawning.
    let mut tiles = island(-6, 6);
    tiles.extend(island(20, 26));

    SectionDefinition {
        name: "qa-soak".to_owned(),
        spawn_x: 0.0,
        spawn_y: 0.0,
        tiles,
        dash_pickups: Vec::new(),
        sword: Some(SwordDefinition {
            x: 0.0,
            y: 0.0,
            pickup_radius: 5.0,
        }),
        shrines: Vec::new(),
        shops: Vec::new(),
        gate: GateDefinition {
            x: 100_000.0,
            y: 100_000.0,
            cost: 0,
            next_index: 0,
            exit_x: 100_000.0,
            exit_y: 100_000.0,
            exit_radius: 1.0,
        },
        wave: WaveDefinition {
            enabled: true,
            max_enemies: 16,
            base_spawn_amount: 2,
            max_iterations: 6,
            interval_seconds: 1.0,
            spawn_positions: vec![
                RoomTile { x: 640.0, y: -64.0 },
                RoomTile { x: 640.0, y: 0.0 },
                RoomTile { x: 640.0, y: 64.0 },
                RoomTile { x: 704.0, y: -32.0 },
                RoomTile { x: 704.0, y: 32.0 },
                RoomTile { x: 768.0, y: 0.0 },
            ],
        },
        gate_enemies: Vec::new(),
        camera_zoom: 1.0,
        canvas_color: color(0.31, 0.65, 0.58),
        background_color: color(1.0, 1.0, 1.0),
        audio_mutes: vec![false; 7],
    }
}

fn chain_section(name: &str, next_index: u32) -> SectionDefinition {
    SectionDefinition {
        name: name.to_owned(),
        spawn_x: 0.0,
        spawn_y: 0.0,
        tiles: vec![RoomTile { x: 0.0, y: 0.0 }],
        dash_pickups: Vec::new(),
        sword: None,
        shrines: Vec::new(),
        shops: Vec::new(),
        gate: GateDefinition {
            x: 0.0,
            y: 0.0,
            cost: 0,
            next_index,
            exit_x: 0.0,
            exit_y: 0.0,
            exit_radius: 32.0,
        },
        wave: WaveDefinition {
            enabled: false,
            max_enemies: 0,
            base_spawn_amount: 2,
            max_iterations: 6,
            interval_seconds: 16.0,
            spawn_positions: Vec::new(),
        },
        gate_enemies: Vec::new(),
        camera_zoom: 1.0,
        canvas_color: color(0.31, 0.65, 0.58),
        background_color: color(1.0, 1.0, 1.0),
        audio_mutes: vec![false; 7],
    }
}

fn resident_bytes() -> Option<u64> {
    let status = std::fs::read_to_string("/proc/self/status").ok()?;
    for line in status.lines() {
        if let Some(rest) = line.strip_prefix("VmRSS:") {
            let kib = rest.split_whitespace().next()?.parse::<u64>().ok()?;
            return Some(kib * 1024);
        }
    }
    None
}

fn assert_finite(snapshot: &crate::api::core::GameSnapshot) {
    assert!(snapshot.player.x.is_finite());
    assert!(snapshot.player.y.is_finite());
    assert!(snapshot.player.velocity_x.is_finite());
    assert!(snapshot.player.velocity_y.is_finite());
    assert!(snapshot.camera.x.is_finite());
    assert!(snapshot.camera.y.is_finite());
    for enemy in &snapshot.enemies {
        assert!(enemy.x.is_finite());
        assert!(enemy.y.is_finite());
        assert!(enemy.health.is_finite());
    }
}

fn assert_bounded(snapshot: &crate::api::core::GameSnapshot) {
    assert!(
        snapshot.enemies.len() <= 16,
        "enemies: {}",
        snapshot.enemies.len()
    );
    assert!(
        snapshot.telegraphs.len() <= 16,
        "telegraphs: {}",
        snapshot.telegraphs.len()
    );
    assert!(
        snapshot.spears.len() <= 48,
        "spears: {}",
        snapshot.spears.len()
    );
    assert!(
        snapshot.slashes.len() <= 4,
        "slashes: {}",
        snapshot.slashes.len()
    );
    assert!(
        snapshot.coins.len() <= 16,
        "coins: {}",
        snapshot.coins.len()
    );
    assert!(
        snapshot.pickups.len() <= 2,
        "pickups: {}",
        snapshot.pickups.len()
    );
}

#[test]
fn thirty_minute_soak_keeps_state_bounded() {
    let data = SectionsDefinition {
        sections: vec![soak_section()],
        enemy_template: enemy_template(),
    };
    let mut core = GameCore::new(9_001).expect("valid core");
    core.load_sections(data.clone(), 0).expect("valid sections");

    // A deterministic rectangle on the player island: 2 s right, 1 s down,
    // 2 s left, 1 s up. 85 px/s keeps the player inside the 384 x 192 island.
    let pattern = [
        (1.0, 0.0, 120_u64),
        (0.0, 1.0, 60),
        (-1.0, 0.0, 120),
        (0.0, -1.0, 60),
    ];
    let mut cursor = 0_usize;
    let mut phase = 0_u64;

    for tick in 0..SOAK_TICKS {
        if tick % 3_600 == 0 {
            // A section reload once per simulated minute gives the wave and
            // cleanup paths fresh state, like a long real session.
            core.load_sections(data.clone(), 0).expect("valid sections");
            cursor = 0;
            phase = 0;
        }
        let (mx, my, length) = pattern[cursor];
        phase += 1;
        if phase >= length {
            phase = 0;
            cursor = (cursor + 1) % pattern.len();
        }
        let snapshot = core
            .tick(input(mx, my, tick % 30 == 0), 1.0 / 60.0)
            .expect("tick succeeds");

        if tick % 60 == 0 {
            assert_finite(&snapshot);
            assert_bounded(&snapshot);
        }
    }

    let final_snapshot = core.game_snapshot();
    assert_finite(&final_snapshot);
    assert_bounded(&final_snapshot);
    assert!(
        !final_snapshot.player.dead,
        "player should survive the soak"
    );
    assert_eq!(core.health().tick, 3_600); // the last minute reload resets the clock
}

#[test]
fn thirty_minute_soak_records_tick_cost_and_memory() {
    let data = SectionsDefinition {
        sections: vec![soak_section()],
        enemy_template: enemy_template(),
    };
    let mut core = GameCore::new(9_002).expect("valid core");
    core.load_sections(data.clone(), 0).expect("valid sections");

    // Warm the allocator so the baseline is not the first-tick footprint.
    for _ in 0..600 {
        core.tick(input(1.0, 0.0, false), 1.0 / 60.0)
            .expect("tick succeeds");
    }
    let baseline = resident_bytes();

    let start = Instant::now();
    for tick in 0..SOAK_TICKS {
        if tick % 3_600 == 0 {
            core.load_sections(data.clone(), 0).expect("valid sections");
        }
        core.tick(input(1.0, 0.0, tick % 30 == 0), 1.0 / 60.0)
            .expect("tick succeeds");
    }
    let elapsed = start.elapsed();
    let average = elapsed / SOAK_TICKS as u32;

    let budget = if cfg!(debug_assertions) {
        Duration::from_millis(5)
    } else {
        Duration::from_millis(2)
    };
    assert!(
        average < budget,
        "average tick {average:?} exceeded {budget:?} over {SOAK_TICKS} ticks"
    );

    if let (Some(before), Some(after)) = (baseline, resident_bytes()) {
        let growth = after.saturating_sub(before);
        assert!(
            growth < 64 * 1024 * 1024,
            "resident memory grew by {growth} bytes over {SOAK_SECONDS} simulated seconds"
        );
        eprintln!(
            "soak: {SOAK_TICKS} ticks in {elapsed:?} (avg {average:?}), RSS {before} -> {after} (+{growth} bytes)"
        );
    }
}

#[test]
fn six_section_chain_is_traversed_twice_without_leaks() {
    let data = SectionsDefinition {
        sections: vec![
            chain_section("a", 1),
            chain_section("b", 2),
            chain_section("c", 3),
            chain_section("d", 4),
            chain_section("e", 5),
            chain_section("f", 0),
        ],
        enemy_template: enemy_template(),
    };
    let mut core = GameCore::new(9_003).expect("valid core");
    core.load_sections(data, 0).expect("valid sections");

    let mut indices = Vec::new();
    let mut transitions = 0;
    for _ in 0..12 {
        let snapshot = core
            .tick(input(0.0, 0.0, false), 1.0 / 60.0)
            .expect("tick succeeds");
        transitions += snapshot
            .events
            .iter()
            .filter(|event| event.kind == GameEventKind::SectionEntered)
            .count();
        indices.push(snapshot.section.index);
        assert!(snapshot.enemies.is_empty());
        assert!(snapshot.coins.is_empty());
        assert!(snapshot.spears.is_empty());
        assert!(snapshot.telegraphs.is_empty());
        assert!(snapshot.slashes.is_empty());
        assert_finite(&snapshot);
        assert_bounded(&snapshot);
    }

    assert_eq!(indices, vec![1, 2, 3, 4, 5, 0, 1, 2, 3, 4, 5, 0]);
    assert_eq!(transitions, 13); // one initial load plus twelve transitions
}
