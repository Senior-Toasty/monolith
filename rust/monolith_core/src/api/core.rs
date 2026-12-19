use crate::error::CoreError;
use crate::sim::camera::CameraState;
use crate::sim::clock::{ClockSnapshot, FixedStepClock, TickReport, DEFAULT_STEP_HZ};
use crate::sim::player::{PickupState, Player};

pub const API_VERSION: u32 = 1;
pub const CORE_NAME: &str = "monolith_core";
pub const MAX_SELF_TEST_ITERATIONS: u32 = 100_000;

#[derive(Debug, Clone)]
pub struct CoreInfo {
    pub name: String,
    pub version: String,
    pub api_version: u32,
    pub fixed_step_hz: u32,
    pub target: String,
    pub build_profile: String,
}

#[derive(Debug, Clone)]
pub struct CoreHealth {
    pub healthy: bool,
    pub api_version: u32,
    pub tick: u64,
    pub simulated_seconds: f64,
    pub step_seconds: f64,
    pub dropped_seconds: f64,
}

#[derive(Debug, Clone)]
pub struct CoreSnapshot {
    pub api_version: u32,
    pub seed: u64,
    pub clock: ClockSnapshot,
}

#[derive(Debug, Clone)]
pub struct EchoReply {
    pub message: String,
    pub byte_len: u32,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum PlayerAnimation {
    Idle,
    Walk,
    Dash,
}

#[derive(Debug, Clone, Copy, Default)]
pub struct InputFrame {
    pub move_x: f64,
    pub move_y: f64,
    pub dash_pressed: bool,
    pub aim_x: f64,
    pub aim_y: f64,
}

#[derive(Debug, Clone, Copy)]
pub struct RoomTile {
    pub x: f64,
    pub y: f64,
}

#[derive(Debug, Clone, Copy)]
pub struct DashPickupDefinition {
    pub x: f64,
    pub y: f64,
}

#[derive(Debug, Clone)]
pub struct RoomDefinition {
    pub name: String,
    pub spawn_x: f64,
    pub spawn_y: f64,
    pub tiles: Vec<RoomTile>,
    pub dash_pickups: Vec<DashPickupDefinition>,
}

#[derive(Debug, Clone, Copy)]
pub struct PlayerSnapshot {
    pub x: f64,
    pub y: f64,
    pub velocity_x: f64,
    pub velocity_y: f64,
    pub facing: f64,
    pub animation: PlayerAnimation,
    pub animation_time: f64,
    pub dashing: bool,
    pub dash_charges: u32,
    pub max_dashes: u32,
    pub on_floor: bool,
    pub falling: bool,
    pub falls: u32,
}

#[derive(Debug, Clone, Copy)]
pub struct CameraSnapshot {
    pub x: f64,
    pub y: f64,
    pub zoom: f64,
    pub shake_x: f64,
    pub shake_y: f64,
}

#[derive(Debug, Clone, Copy)]
pub struct DashPickupSnapshot {
    pub id: u32,
    pub x: f64,
    pub y: f64,
    pub collected: bool,
}

#[derive(Debug, Clone)]
pub struct GameSnapshot {
    pub api_version: u32,
    pub tick: u64,
    pub paused: bool,
    pub room_loaded: bool,
    pub player: PlayerSnapshot,
    pub camera: CameraSnapshot,
    pub pickups: Vec<DashPickupSnapshot>,
}

#[derive(Debug, Clone)]
pub struct SelfTestReport {
    pub iterations: u32,
    pub ticks: u64,
    pub simulated_seconds: f64,
    pub checksum: u64,
    pub passed: bool,
}

#[flutter_rust_bridge::frb(init)]
pub fn init_app() {
    flutter_rust_bridge::setup_default_user_utils();
}

#[flutter_rust_bridge::frb(sync)]
pub fn core_info() -> CoreInfo {
    CoreInfo {
        name: CORE_NAME.to_owned(),
        version: env!("CARGO_PKG_VERSION").to_owned(),
        api_version: API_VERSION,
        fixed_step_hz: DEFAULT_STEP_HZ,
        target: format!("{}-{}", std::env::consts::OS, std::env::consts::ARCH),
        build_profile: if cfg!(debug_assertions) {
            "debug".to_owned()
        } else {
            "release".to_owned()
        },
    }
}

#[flutter_rust_bridge::frb(sync)]
pub fn echo(message: String) -> EchoReply {
    EchoReply {
        byte_len: message.len() as u32,
        message,
    }
}

#[flutter_rust_bridge::frb(sync)]
pub fn self_test(iterations: u32) -> anyhow::Result<SelfTestReport> {
    if iterations == 0 || iterations > MAX_SELF_TEST_ITERATIONS {
        return Err(CoreError::InvalidIterations {
            requested: iterations,
            maximum: MAX_SELF_TEST_ITERATIONS,
        }
        .into());
    }

    let mut clock = FixedStepClock::new(DEFAULT_STEP_HZ)?;
    let step_seconds = clock.step_seconds();

    for _ in 0..iterations {
        clock.advance(step_seconds)?;
    }

    let snapshot = clock.snapshot();
    let checksum = checksum(snapshot.tick, snapshot.simulated_seconds);

    Ok(SelfTestReport {
        iterations,
        ticks: snapshot.tick,
        simulated_seconds: snapshot.simulated_seconds,
        checksum,
        passed: snapshot.tick == u64::from(iterations),
    })
}

/// Opaque simulation handle owned by Rust and driven by Dart.
///
/// Holds the fixed-step clock, player, camera, room and dash pickups. Dart
/// sends input intents and renders the returned snapshot; it never advances
/// gameplay rules itself.
#[flutter_rust_bridge::frb(opaque)]
pub struct GameCore {
    seed: u64,
    clock: FixedStepClock,
    player: Player,
    camera: CameraState,
    room: RoomDefinition,
    pickups: Vec<PickupState>,
    paused: bool,
    room_loaded: bool,
}

impl GameCore {
    #[flutter_rust_bridge::frb(sync)]
    pub fn new(seed: u64) -> anyhow::Result<Self> {
        Ok(Self {
            seed,
            clock: FixedStepClock::new(DEFAULT_STEP_HZ)?,
            player: Player::new(0.0, 0.0),
            camera: CameraState::new(0.0, 0.0),
            room: RoomDefinition::empty(),
            pickups: Vec::new(),
            paused: false,
            room_loaded: false,
        })
    }

    /// Replaces the active room and resets the player, camera and pickups.
    ///
    /// Dart loads the original room JSON once and passes the same definition to
    /// Rust. Rust owns floor and pickup state; Dart only renders it.
    #[flutter_rust_bridge::frb(sync)]
    pub fn load_room(&mut self, room: RoomDefinition) {
        self.player.reset(room.spawn_x, room.spawn_y);
        self.camera = CameraState::new(room.spawn_x, room.spawn_y);
        self.pickups = room
            .dash_pickups
            .iter()
            .enumerate()
            .map(|(index, pickup)| PickupState::new(index as u32, pickup.x, pickup.y))
            .collect();
        self.room = room;
        self.clock.reset();
        self.paused = false;
        self.room_loaded = true;
    }

    #[flutter_rust_bridge::frb(sync)]
    pub fn tick(&mut self, input: InputFrame, delta_seconds: f64) -> anyhow::Result<GameSnapshot> {
        if !self.paused {
            let room_loaded = self.room_loaded;
            {
                let Self {
                    clock,
                    player,
                    camera,
                    room,
                    pickups,
                    ..
                } = self;
                clock.advance_with(delta_seconds, |step| {
                    if room_loaded {
                        player.step(input, step, |x, y| room.contains_floor(x, y), pickups);
                    }
                    camera.follow(
                        player.position.x,
                        player.position.y,
                        player.velocity.x,
                        player.velocity.y,
                    );
                })?;
            }
        }
        Ok(self.game_snapshot())
    }

    #[flutter_rust_bridge::frb(sync)]
    pub fn game_snapshot(&self) -> GameSnapshot {
        GameSnapshot {
            api_version: API_VERSION,
            tick: self.clock.tick(),
            paused: self.paused,
            room_loaded: self.room_loaded,
            player: self.player.snapshot(),
            camera: self.camera.snapshot(),
            pickups: self
                .pickups
                .iter()
                .map(|pickup| pickup.snapshot())
                .collect(),
        }
    }

    #[flutter_rust_bridge::frb(sync)]
    pub fn set_paused(&mut self, paused: bool) {
        self.paused = paused;
    }

    #[flutter_rust_bridge::frb(sync)]
    pub fn is_paused(&self) -> bool {
        self.paused
    }

    #[flutter_rust_bridge::frb(sync)]
    pub fn advance(&mut self, delta_seconds: f64) -> anyhow::Result<TickReport> {
        self.clock.advance(delta_seconds).map_err(Into::into)
    }

    #[flutter_rust_bridge::frb(sync)]
    pub fn health(&self) -> CoreHealth {
        let snapshot = self.clock.snapshot();
        CoreHealth {
            healthy: true,
            api_version: API_VERSION,
            tick: snapshot.tick,
            simulated_seconds: snapshot.simulated_seconds,
            step_seconds: snapshot.step_seconds,
            dropped_seconds: snapshot.dropped_seconds,
        }
    }

    #[flutter_rust_bridge::frb(sync)]
    pub fn snapshot(&self) -> CoreSnapshot {
        CoreSnapshot {
            api_version: API_VERSION,
            seed: self.seed,
            clock: self.clock.snapshot(),
        }
    }

    #[flutter_rust_bridge::frb(sync)]
    pub fn reset(&mut self, seed: u64) {
        self.seed = seed;
        self.clock.reset();
        if self.room_loaded {
            self.player.reset(self.room.spawn_x, self.room.spawn_y);
            self.camera = CameraState::new(self.room.spawn_x, self.room.spawn_y);
            self.pickups = self
                .room
                .dash_pickups
                .iter()
                .enumerate()
                .map(|(index, pickup)| PickupState::new(index as u32, pickup.x, pickup.y))
                .collect();
        } else {
            self.player.reset(0.0, 0.0);
            self.camera = CameraState::new(0.0, 0.0);
            self.pickups.clear();
        }
        self.paused = false;
    }

    #[flutter_rust_bridge::frb(sync)]
    pub fn seed(&self) -> u64 {
        self.seed
    }
}

fn checksum(tick: u64, simulated_seconds: f64) -> u64 {
    const FNV_OFFSET: u64 = 0xcbf2_9ce4_8422_2325;
    const FNV_PRIME: u64 = 0x0000_0100_0000_01b3;

    let mut hash = FNV_OFFSET;
    for byte in tick
        .to_le_bytes()
        .iter()
        .chain(simulated_seconds.to_bits().to_le_bytes().iter())
    {
        hash ^= u64::from(*byte);
        hash = hash.wrapping_mul(FNV_PRIME);
    }
    hash
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn info_describes_the_phase_one_core() {
        let info = core_info();

        assert_eq!(info.name, CORE_NAME);
        assert_eq!(info.api_version, API_VERSION);
        assert_eq!(info.fixed_step_hz, DEFAULT_STEP_HZ);
        assert!(!info.version.is_empty());
        assert!(!info.target.is_empty());
        assert!(info.build_profile == "debug" || info.build_profile == "release");
    }

    #[test]
    fn echo_preserves_text_and_counts_utf8_bytes() {
        let reply = echo("Monolith ✓".to_owned());

        assert_eq!(reply.message, "Monolith ✓");
        assert_eq!(reply.byte_len, "Monolith ✓".len() as u32);
        assert!(reply.byte_len > reply.message.chars().count() as u32);
    }

    #[test]
    fn self_test_runs_the_requested_fixed_steps() {
        let report = self_test(600).expect("600 ticks is valid");

        assert!(report.passed);
        assert_eq!(report.ticks, 600);
        assert!((report.simulated_seconds - 10.0).abs() < 1e-9);
        assert_ne!(report.checksum, 0);
    }

    #[test]
    fn self_test_rejects_invalid_iteration_counts() {
        let error = self_test(0).expect_err("zero iterations must fail");
        assert_eq!(
            error.downcast_ref::<CoreError>(),
            Some(&CoreError::InvalidIterations {
                requested: 0,
                maximum: MAX_SELF_TEST_ITERATIONS,
            })
        );

        let error =
            self_test(MAX_SELF_TEST_ITERATIONS + 1).expect_err("too many iterations must fail");
        assert_eq!(
            error.downcast_ref::<CoreError>(),
            Some(&CoreError::InvalidIterations {
                requested: MAX_SELF_TEST_ITERATIONS + 1,
                maximum: MAX_SELF_TEST_ITERATIONS,
            })
        );
    }

    #[test]
    fn self_test_checksum_is_deterministic() {
        let first = self_test(120).expect("valid");
        let second = self_test(120).expect("valid");

        assert_eq!(first.checksum, second.checksum);
        assert_eq!(first.ticks, second.ticks);
    }

    #[test]
    fn game_core_advances_and_reports_health() {
        let mut core = GameCore::new(42).expect("valid core");

        let report = core.advance(1.0 / 60.0).expect("valid delta");
        assert_eq!(report.steps, 1);

        let health = core.health();
        assert!(health.healthy);
        assert_eq!(health.tick, 1);
        assert_eq!(health.api_version, API_VERSION);
        assert_eq!(core.seed(), 42);
    }

    #[test]
    fn game_core_rejects_invalid_delta() {
        let mut core = GameCore::new(7).expect("valid core");
        let error = core.advance(-1.0).expect_err("negative delta must fail");
        assert_eq!(
            error.downcast_ref::<CoreError>(),
            Some(&CoreError::InvalidDelta)
        );
    }

    fn test_room() -> RoomDefinition {
        RoomDefinition {
            name: "test".to_owned(),
            spawn_x: 0.0,
            spawn_y: 0.0,
            tiles: (-2..=6)
                .map(|index| RoomTile {
                    x: f64::from(index) * 32.0,
                    y: 0.0,
                })
                .collect(),
            dash_pickups: vec![DashPickupDefinition { x: 0.0, y: 0.0 }],
        }
    }

    fn move_right() -> InputFrame {
        InputFrame {
            move_x: 1.0,
            move_y: 0.0,
            dash_pressed: false,
            aim_x: 0.0,
            aim_y: 0.0,
        }
    }

    #[test]
    fn game_tick_moves_the_player_and_camera_on_fixed_steps() {
        let mut core = GameCore::new(1).expect("valid core");
        core.load_room(test_room());

        let mut snapshot = core.game_snapshot();
        assert!(snapshot.room_loaded);
        assert_eq!(snapshot.player.x, 0.0);
        assert_eq!(snapshot.pickups.len(), 1);

        for _ in 0..60 {
            snapshot = core.tick(move_right(), 1.0 / 60.0).expect("valid tick");
        }

        assert!(snapshot.player.x > 50.0);
        assert!(snapshot.camera.x > snapshot.player.x);
        assert_eq!(snapshot.tick, 60);
        assert!(!snapshot.player.falling);
    }

    #[test]
    fn game_tick_collects_a_pickup_and_allows_a_dash() {
        let mut core = GameCore::new(1).expect("valid core");
        core.load_room(test_room());

        let collected = core.tick(move_right(), 1.0 / 60.0).expect("valid tick");
        assert!(collected.pickups[0].collected);
        assert_eq!(collected.player.max_dashes, 1);
        assert_eq!(collected.player.dash_charges, 1);

        let mut dash = move_right();
        dash.dash_pressed = true;
        let snapshot = core.tick(dash, 1.0 / 60.0).expect("valid tick");
        assert_eq!(snapshot.player.dash_charges, 0);
        assert!(snapshot.player.dashing);
        assert_eq!(snapshot.player.animation, PlayerAnimation::Dash);
    }

    #[test]
    fn pause_freezes_the_simulation_until_resumed() {
        let mut core = GameCore::new(1).expect("valid core");
        core.load_room(test_room());
        core.set_paused(true);

        let paused = core.tick(move_right(), 1.0 / 60.0).expect("valid tick");
        assert!(paused.paused);
        assert_eq!(paused.tick, 0);
        assert_eq!(paused.player.x, 0.0);
        assert!(core.is_paused());

        core.set_paused(false);
        let resumed = core.tick(move_right(), 1.0 / 60.0).expect("valid tick");
        assert!(!resumed.paused);
        assert_eq!(resumed.tick, 1);
        assert!(resumed.player.x > 0.0);
    }

    #[test]
    fn reset_returns_the_player_to_the_room_spawn() {
        let mut core = GameCore::new(1).expect("valid core");
        core.load_room(test_room());
        for _ in 0..30 {
            core.tick(move_right(), 1.0 / 60.0).expect("valid tick");
        }
        assert!(core.game_snapshot().player.x > 0.0);

        core.reset(5);
        let snapshot = core.game_snapshot();
        assert_eq!(snapshot.player.x, 0.0);
        assert_eq!(snapshot.player.y, 0.0);
        assert_eq!(snapshot.tick, 0);
        assert!(!snapshot.pickups[0].collected);
    }

    #[test]
    fn game_core_reset_changes_seed_and_clock() {
        let mut core = GameCore::new(1).expect("valid core");
        core.advance(1.0 / 60.0).expect("valid delta");
        core.reset(99);

        let snapshot = core.snapshot();
        assert_eq!(snapshot.seed, 99);
        assert_eq!(snapshot.clock.tick, 0);
        assert_eq!(snapshot.clock.simulated_seconds, 0.0);
    }
}
