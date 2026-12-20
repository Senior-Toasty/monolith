use crate::error::CoreError;
use crate::sim::camera::CameraState;
use crate::sim::clock::{ClockSnapshot, FixedStepClock, TickReport, DEFAULT_STEP_HZ};
use crate::sim::coin::Coin;
use crate::sim::enemy::Mumford;
use crate::sim::hazard::{BeamStart, Spear};
use crate::sim::math::Vec2;
use crate::sim::player::{PickupState, Player};
use crate::sim::rng::Rng;
use crate::sim::shrine::Shrine;
use crate::sim::sword::{Slash, Sword};
use crate::sim::wave::WaveSpawner;

pub const API_VERSION: u32 = 2;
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
    Fallen,
    Awaken,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum SwordState {
    Unarmed,
    Idle,
    Attacking,
    Cleansing,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum SwordAnimation {
    Idle,
    Attack0,
    Attack1,
    Attack2,
    Cleanse,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum EnemyState {
    Idle,
    WalkingToPlayer,
    Wandering,
    Attacking,
    Stunned,
    Dying,
    Dead,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum EnemyAnimation {
    Idle,
    Walk,
    Attack,
    Stun,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum SpearState {
    Falling,
    Landed,
    Fading,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum ShrineState {
    Idle,
    Cleansing,
    Cleansed,
}

/// One-shot gameplay facts consumed by the presentation layer.
///
/// Events are drained by `GameCore::tick`, so a snapshot returned by
/// `game_snapshot` never replays an old sound or effect.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum GameEventKind {
    SwordPickup,
    SwordSwing,
    SwordHit,
    EnemyDefeated,
    PlayerDamaged,
    PlayerFell,
    Dash,
    CleanseStarted,
    CleanseCompleted,
    CoinCollected,
    GateOpened,
    SectionEntered,
    BeamTelegraph,
    SpearLaunched,
    SpearLanded,
    ShopOpened,
    ShopPurchased,
    EnemySpawned,
    GameOver,
}

#[derive(Debug, Clone, Copy)]
pub struct GameEvent {
    pub id: u64,
    pub kind: GameEventKind,
    pub x: f64,
    pub y: f64,
    pub variant: u32,
}

#[derive(Debug, Clone, Copy, Default)]
pub struct InputFrame {
    pub move_x: f64,
    pub move_y: f64,
    pub dash_pressed: bool,
    pub aim_x: f64,
    pub aim_y: f64,
    pub attack_pressed: bool,
    pub attack_held: bool,
    pub cleanse_pressed: bool,
    pub return_sword_pressed: bool,
}

#[derive(Debug, Clone, Copy, PartialEq)]
pub struct RoomTile {
    pub x: f64,
    pub y: f64,
}

#[derive(Debug, Clone, Copy)]
pub struct DashPickupDefinition {
    pub x: f64,
    pub y: f64,
}

#[derive(Debug, Clone, Copy)]
pub struct SwordDefinition {
    pub x: f64,
    pub y: f64,
    pub pickup_radius: f64,
}

#[derive(Debug, Clone, Copy)]
pub struct ShrineDefinition {
    pub x: f64,
    pub y: f64,
}

#[derive(Debug, Clone, Copy)]
pub struct ShrineInteraction {
    pub offset_x: f64,
    pub offset_y: f64,
    pub radius: f64,
}

#[derive(Debug, Clone)]
pub struct EnemyDefinition {
    pub kind: String,
    pub x: f64,
    pub y: f64,
    pub max_health: f64,
    pub body_offset_x: f64,
    pub body_offset_y: f64,
    pub body_radius: f64,
    pub hurt_offset_x: f64,
    pub hurt_offset_y: f64,
    pub hurt_radius: f64,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum UpgradeKind {
    Damage,
    Cleanse,
    Health,
    Dash,
}

#[derive(Debug, Clone, Copy)]
pub struct SectionColor {
    pub r: f64,
    pub g: f64,
    pub b: f64,
    pub a: f64,
}

#[derive(Debug, Clone, Copy)]
pub struct ShopDefinition {
    pub x: f64,
    pub y: f64,
    pub radius: f64,
}

#[derive(Debug, Clone, Copy)]
pub struct GateDefinition {
    pub x: f64,
    pub y: f64,
    pub cost: u32,
    pub next_index: u32,
    pub exit_x: f64,
    pub exit_y: f64,
    pub exit_radius: f64,
}

#[derive(Debug, Clone)]
pub struct WaveDefinition {
    pub enabled: bool,
    pub max_enemies: u32,
    pub base_spawn_amount: u32,
    pub max_iterations: u32,
    pub interval_seconds: f64,
    pub spawn_positions: Vec<RoomTile>,
}

#[derive(Debug, Clone)]
pub struct SectionDefinition {
    pub name: String,
    pub spawn_x: f64,
    pub spawn_y: f64,
    pub tiles: Vec<RoomTile>,
    pub dash_pickups: Vec<DashPickupDefinition>,
    pub sword: Option<SwordDefinition>,
    pub shrines: Vec<ShrineDefinition>,
    pub shops: Vec<ShopDefinition>,
    pub gate: GateDefinition,
    pub wave: WaveDefinition,
    pub gate_enemies: Vec<RoomTile>,
    pub camera_zoom: f64,
    pub canvas_color: SectionColor,
    pub background_color: SectionColor,
    pub audio_mutes: Vec<bool>,
}

#[derive(Debug, Clone)]
pub struct SectionsDefinition {
    pub sections: Vec<SectionDefinition>,
    pub enemy_template: EnemyDefinition,
}

#[derive(Debug, Clone, Copy)]
pub struct GateSnapshot {
    pub x: f64,
    pub y: f64,
    pub cost: u32,
    pub next_index: u32,
    pub paid: bool,
    pub near: bool,
    pub can_pay: bool,
}

#[derive(Debug, Clone, Copy)]
pub struct ShopItemSnapshot {
    pub kind: UpgradeKind,
    pub price: u32,
    pub affordable: bool,
}

#[derive(Debug, Clone)]
pub struct ShopSnapshot {
    pub id: u32,
    pub x: f64,
    pub y: f64,
    pub open: bool,
    pub items: Vec<ShopItemSnapshot>,
}

#[derive(Debug, Clone, Copy)]
pub struct WaveSnapshot {
    pub enabled: bool,
    pub active_enemies: u32,
    pub max_enemies: u32,
    pub iterations: u32,
    pub seconds_until_spawn: f64,
}

#[derive(Debug, Clone)]
pub struct SectionSnapshot {
    pub index: u32,
    pub name: String,
    pub camera_zoom: f64,
    pub canvas_color: SectionColor,
    pub background_color: SectionColor,
    pub audio_mutes: Vec<bool>,
    pub gate: GateSnapshot,
    pub shops: Vec<ShopSnapshot>,
    pub wave: WaveSnapshot,
    pub active_shop: i32,
    pub transition_seconds: f64,
}

#[derive(Debug, Clone)]
pub struct RoomDefinition {
    pub name: String,
    pub spawn_x: f64,
    pub spawn_y: f64,
    pub tiles: Vec<RoomTile>,
    pub dash_pickups: Vec<DashPickupDefinition>,
    pub sword: SwordDefinition,
    pub shrines: Vec<ShrineDefinition>,
    pub shrine_interaction: ShrineInteraction,
    pub enemies: Vec<EnemyDefinition>,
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
    pub health: i32,
    pub max_health: i32,
    pub invulnerable: bool,
    pub dead: bool,
    pub can_cleanse: bool,
    pub swinging: bool,
}

#[derive(Debug, Clone, Copy)]
pub struct CameraSnapshot {
    pub x: f64,
    pub y: f64,
    pub zoom: f64,
    pub shake_x: f64,
    pub shake_y: f64,
    pub shake_strength: f64,
}

#[derive(Debug, Clone, Copy)]
pub struct DashPickupSnapshot {
    pub id: u32,
    pub x: f64,
    pub y: f64,
    pub collected: bool,
}

#[derive(Debug, Clone, Copy)]
pub struct SwordSnapshot {
    pub owned: bool,
    pub state: SwordState,
    pub x: f64,
    pub y: f64,
    pub rotation: f64,
    pub animation: SwordAnimation,
    pub animation_time: f64,
    pub combo_index: i32,
    pub currently_attacking: bool,
    pub queue_attack: bool,
    pub cleansing: bool,
    pub cleanse_effect: bool,
    pub cleanse_progress: f64,
    pub cleanse_max: f64,
}

#[derive(Debug, Clone, Copy)]
pub struct SlashSnapshot {
    pub active: bool,
    pub variant: u32,
    pub x: f64,
    pub y: f64,
    pub rotation: f64,
    pub animation_time: f64,
}

#[derive(Debug, Clone, Copy)]
pub struct EnemySnapshot {
    pub id: u32,
    pub x: f64,
    pub y: f64,
    pub health: f64,
    pub max_health: f64,
    pub state: EnemyState,
    pub animation: EnemyAnimation,
    pub animation_time: f64,
    pub facing: f64,
    pub hit_flash: bool,
    pub alpha: f64,
    pub scale: f64,
}

#[derive(Debug, Clone, Copy)]
pub struct BeamStartSnapshot {
    pub id: u32,
    pub x: f64,
    pub y: f64,
    pub animation_time: f64,
    pub alpha: f64,
}

#[derive(Debug, Clone, Copy)]
pub struct SpearSnapshot {
    pub id: u32,
    pub x: f64,
    pub y: f64,
    pub state: SpearState,
    pub travel_time: f64,
    pub travel_y: f64,
    pub shadow_y: f64,
    pub shadow_alpha: f64,
    pub shadow_scale: f64,
    pub animation_time: f64,
    pub landed_variant: u32,
    pub alpha: f64,
}

#[derive(Debug, Clone, Copy)]
pub struct ShrineSnapshot {
    pub id: u32,
    pub x: f64,
    pub y: f64,
    pub progress: f64,
    pub max_progress: f64,
    pub state: ShrineState,
    pub can_cleanse: bool,
}

#[derive(Debug, Clone, Copy)]
pub struct CoinSnapshot {
    pub id: u32,
    pub x: f64,
    pub y: f64,
    pub collected: bool,
    pub alpha: f64,
}

#[derive(Debug, Clone, Copy)]
pub struct HudSnapshot {
    pub health: i32,
    pub max_health: i32,
    pub currency: u32,
    pub dash_charges: u32,
    pub max_dashes: u32,
    pub sword_owned: bool,
    pub can_cleanse: bool,
    pub cleanse_progress: f64,
    pub cleanse_max: f64,
    pub dead: bool,
    pub hit_stop: bool,
    pub damage_power: f64,
    pub cleanse_power: f64,
    pub damage_price: u32,
    pub cleanse_price: u32,
    pub health_price: u32,
    pub dash_price: u32,
    pub active_shop: i32,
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
    pub sword: SwordSnapshot,
    pub slashes: Vec<SlashSnapshot>,
    pub enemies: Vec<EnemySnapshot>,
    pub shrines: Vec<ShrineSnapshot>,
    pub coins: Vec<CoinSnapshot>,
    pub telegraphs: Vec<BeamStartSnapshot>,
    pub spears: Vec<SpearSnapshot>,
    pub hud: HudSnapshot,
    pub section: SectionSnapshot,
    pub events: Vec<GameEvent>,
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
/// Holds the fixed-step clock, player, camera, room, sword, shrines, enemies,
/// coins and HUD state. Dart sends input intents and renders the returned
/// snapshot; it never advances gameplay rules itself.
#[flutter_rust_bridge::frb(opaque)]
pub struct GameCore {
    seed: u64,
    clock: FixedStepClock,
    player: Player,
    camera: CameraState,
    room: RoomDefinition,
    pickups: Vec<PickupState>,
    sword: Sword,
    slashes: Vec<Slash>,
    enemies: Vec<Mumford>,
    shrines: Vec<Shrine>,
    coins: Vec<Coin>,
    telegraphs: Vec<BeamStart>,
    spears: Vec<Spear>,
    next_hazard_id: u32,
    rng: Rng,
    currency: u32,
    cleanse_power: f64,
    next_coin_id: u32,
    hit_stop_seconds: f64,
    paused: bool,
    room_loaded: bool,
    sections: Vec<SectionDefinition>,
    enemy_template: EnemyDefinition,
    section_index: usize,
    section_mode: bool,
    gate_paid: bool,
    gate_enemies_spawned: bool,
    wave: WaveSpawner,
    shops: Vec<ShopDefinition>,
    active_shop: Option<u32>,
    damage_power: f64,
    damage_price: u32,
    cleanse_price: u32,
    health_price: u32,
    dash_price: u32,
    transition_seconds: f64,
    next_enemy_id: u32,
    events: Vec<GameEvent>,
    next_event_id: u64,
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
            sword: Sword::unarmed(0.0, 0.0),
            slashes: Vec::new(),
            enemies: Vec::new(),
            shrines: Vec::new(),
            coins: Vec::new(),
            telegraphs: Vec::new(),
            spears: Vec::new(),
            next_hazard_id: 0,
            rng: Rng::new(seed),
            currency: 0,
            cleanse_power: 1.5,
            next_coin_id: 0,
            hit_stop_seconds: 0.0,
            paused: false,
            room_loaded: false,
            sections: Vec::new(),
            enemy_template: default_enemy_definition(),
            section_index: 0,
            section_mode: false,
            gate_paid: false,
            gate_enemies_spawned: false,
            wave: WaveSpawner::disabled(),
            shops: Vec::new(),
            active_shop: None,
            damage_power: 1.0,
            damage_price: 1,
            cleanse_price: 1,
            health_price: 1,
            dash_price: 1,
            transition_seconds: 0.0,
            next_enemy_id: 0,
            events: Vec::new(),
            next_event_id: 0,
        })
    }

    fn push_event(&mut self, kind: GameEventKind, x: f64, y: f64, variant: u32) {
        self.next_event_id = self.next_event_id.saturating_add(1);
        self.events.push(GameEvent {
            id: self.next_event_id,
            kind,
            x,
            y,
            variant,
        });
    }

    /// Replaces the active room and resets the run.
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
        self.sword = Sword::unarmed(room.sword.x, room.sword.y);
        self.slashes.clear();
        self.enemies = room
            .enemies
            .iter()
            .enumerate()
            .map(|(index, enemy)| Mumford::new(index as u32, enemy))
            .collect();
        self.shrines = room
            .shrines
            .iter()
            .enumerate()
            .map(|(index, shrine)| Shrine::new(index as u32, shrine, room.shrine_interaction))
            .collect();
        self.coins.clear();
        self.telegraphs.clear();
        self.spears.clear();
        self.next_hazard_id = 0;
        self.rng = Rng::new(self.seed);
        self.currency = 0;
        self.cleanse_power = 1.5;
        self.next_coin_id = 0;
        self.hit_stop_seconds = 0.0;
        self.room = room;
        self.clock.reset();
        self.paused = false;
        self.room_loaded = true;
        self.sections.clear();
        self.section_mode = false;
        self.section_index = 0;
        self.gate_paid = false;
        self.gate_enemies_spawned = false;
        self.wave = WaveSpawner::disabled();
        self.shops.clear();
        self.active_shop = None;
        self.damage_power = 1.0;
        self.damage_price = 1;
        self.cleanse_price = 1;
        self.health_price = 1;
        self.dash_price = 1;
        self.transition_seconds = 0.0;
        self.next_enemy_id = 0;
        self.events.clear();
    }

    /// Replaces the run with the original section chain.
    #[flutter_rust_bridge::frb(sync)]
    pub fn load_sections(
        &mut self,
        data: SectionsDefinition,
        start_index: u32,
    ) -> anyhow::Result<()> {
        if data.sections.is_empty() || start_index as usize >= data.sections.len() {
            return Err(CoreError::InvalidSection {
                index: start_index,
                count: data.sections.len() as u32,
            }
            .into());
        }

        self.sections = data.sections;
        self.enemy_template = data.enemy_template;
        self.section_mode = true;
        self.player = Player::new(0.0, 0.0);
        self.sword = Sword::unarmed(0.0, 0.0);
        self.currency = 0;
        self.cleanse_power = 1.5;
        self.damage_power = 1.0;
        self.damage_price = 1;
        self.cleanse_price = 1;
        self.health_price = 1;
        self.dash_price = 1;
        self.rng = Rng::new(self.seed);
        self.next_enemy_id = 0;
        self.next_hazard_id = 0;
        self.next_coin_id = 0;
        self.hit_stop_seconds = 0.0;
        self.paused = false;
        self.room_loaded = true;
        self.events.clear();
        self.load_section(start_index as usize);
        self.clock.reset();
        Ok(())
    }

    fn load_section(&mut self, index: usize) {
        let section = self.sections[index].clone();
        let shrine_interaction = ShrineInteraction {
            offset_x: 0.0,
            offset_y: 15.0,
            radius: 27.0,
        };
        let sword_definition = section.sword.unwrap_or(SwordDefinition {
            x: section.spawn_x,
            y: section.spawn_y,
            pickup_radius: 5.0,
        });

        self.section_index = index;
        self.room = RoomDefinition {
            name: section.name.clone(),
            spawn_x: section.spawn_x,
            spawn_y: section.spawn_y,
            tiles: section.tiles.clone(),
            dash_pickups: section.dash_pickups.clone(),
            sword: sword_definition,
            shrines: section.shrines.clone(),
            shrine_interaction,
            enemies: Vec::new(),
        };
        self.player.place_at(section.spawn_x, section.spawn_y);
        self.camera = CameraState::new(section.spawn_x, section.spawn_y);
        self.camera.zoom = section.camera_zoom;
        self.pickups = section
            .dash_pickups
            .iter()
            .enumerate()
            .map(|(index, pickup)| PickupState::new(index as u32, pickup.x, pickup.y))
            .collect();
        if self.sword.owned() {
            self.sword.place_at(section.spawn_x, section.spawn_y);
        } else if section.sword.is_some() {
            self.sword = Sword::unarmed(sword_definition.x, sword_definition.y);
        } else {
            self.sword = Sword::unarmed(section.spawn_x, section.spawn_y);
        }
        self.sword.set_damage_power(self.damage_power);
        self.slashes.clear();
        self.enemies.clear();
        self.shrines = section
            .shrines
            .iter()
            .enumerate()
            .map(|(id, shrine)| Shrine::new(id as u32, shrine, shrine_interaction))
            .collect();
        self.coins.clear();
        self.telegraphs.clear();
        self.spears.clear();
        self.shops = section.shops.clone();
        self.active_shop = None;
        self.gate_paid = false;
        self.gate_enemies_spawned = false;
        self.transition_seconds = 0.0;
        let mut wave = WaveSpawner::new(&section.wave);
        let positions = wave.start(0, &mut self.rng);
        self.wave = wave;
        self.spawn_wave_enemies(positions);
        self.push_event(
            GameEventKind::SectionEntered,
            section.spawn_x,
            section.spawn_y,
            index as u32,
        );
    }

    fn spawn_wave_enemies(&mut self, positions: Vec<RoomTile>) {
        for position in positions {
            self.spawn_mumford(position.x, position.y);
        }
    }

    fn spawn_mumford(&mut self, x: f64, y: f64) {
        let mut definition = self.enemy_template.clone();
        definition.x = x;
        definition.y = y;
        self.enemies
            .push(Mumford::new(self.next_enemy_id, &definition));
        self.next_enemy_id = self.next_enemy_id.saturating_add(1);
        self.push_event(GameEventKind::EnemySpawned, x, y, 0);
    }

    fn update_shop_proximity(&mut self) {
        let previous = self.active_shop;
        let mut nearest = None;
        let mut nearest_distance = f64::MAX;
        for (index, shop) in self.shops.iter().enumerate() {
            let distance = (self.player.position - Vec2::new(shop.x, shop.y)).length();
            if distance <= shop.radius && distance < nearest_distance {
                nearest = Some(index as u32);
                nearest_distance = distance;
            }
        }
        self.active_shop = nearest;
        if self.active_shop != previous {
            if let Some(index) = self.active_shop {
                if let Some(shop) = self.shops.get(index as usize) {
                    let (x, y) = (shop.x, shop.y);
                    self.push_event(GameEventKind::ShopOpened, x, y, index);
                }
            }
        }
    }

    fn update_gate_and_exit(&mut self) -> bool {
        if !self.section_mode {
            return false;
        }
        let gate = self.sections[self.section_index].gate;
        let distance = (self.player.position - Vec2::new(gate.x, gate.y)).length();
        if !self.gate_enemies_spawned && distance <= 180.0 {
            let gate_enemies = self.sections[self.section_index].gate_enemies.clone();
            for enemy in gate_enemies {
                self.spawn_mumford(enemy.x, enemy.y);
            }
            self.gate_enemies_spawned = true;
        }
        if !self.gate_paid {
            let next_valid = self.sections.get(gate.next_index as usize).is_some();
            if distance <= 8.0 && self.currency >= gate.cost && next_valid {
                self.pay_gate(gate);
            }
        }

        if !self.gate_paid {
            return false;
        }
        let distance = (self.player.position - Vec2::new(gate.exit_x, gate.exit_y)).length();
        if distance > gate.exit_radius {
            return false;
        }
        let next_index = gate.next_index as usize;
        if next_index >= self.sections.len() {
            return false;
        }
        self.load_section(next_index);
        self.transition_seconds = 0.35;
        true
    }

    fn pay_gate(&mut self, gate: GateDefinition) {
        self.currency = self.currency.saturating_sub(gate.cost);
        self.player.heal_full();
        self.player.force_dash(Vec2::new(0.89, -0.44));
        self.gate_paid = true;
        self.push_event(GameEventKind::GateOpened, gate.x, gate.y, 0);
        self.push_event(
            GameEventKind::Dash,
            self.player.position.x,
            self.player.position.y,
            0,
        );
        self.enemies.clear();
        self.telegraphs.clear();
        self.spears.clear();
        self.coins.clear();
        // The original frees every object here, but shops and shrines live in
        // the same section as the gate. Keep them so upgrades and cleansing
        // remain available after paying.
    }

    #[flutter_rust_bridge::frb(sync)]
    pub fn buy_upgrade(&mut self, kind: UpgradeKind) -> bool {
        if self.active_shop.is_none() {
            return false;
        }
        let price = self.price_for(kind);
        if self.currency < price {
            return false;
        }
        let shop_index = self.active_shop.unwrap_or(0);
        let (shop_x, shop_y) = self
            .shops
            .get(shop_index as usize)
            .map(|shop| (shop.x, shop.y))
            .unwrap_or((self.player.position.x, self.player.position.y));
        self.currency -= price;
        match kind {
            UpgradeKind::Damage => {
                self.damage_power += 0.2;
                self.sword.set_damage_power(self.damage_power);
                self.damage_price += 1;
            }
            UpgradeKind::Cleanse => {
                self.cleanse_power += 1.5;
                self.cleanse_price += 1;
            }
            UpgradeKind::Health => {
                // GlobalStats._increase_max_health() raises the cap only.
                self.player.max_health += 1;
                self.health_price += 1;
            }
            UpgradeKind::Dash => {
                self.player.max_dashes += 1;
                self.player.dash_charges = self.player.max_dashes;
                self.dash_price += 1;
            }
        }
        self.push_event(GameEventKind::ShopPurchased, shop_x, shop_y, kind as u32);
        true
    }

    fn price_for(&self, kind: UpgradeKind) -> u32 {
        match kind {
            UpgradeKind::Damage => self.damage_price,
            UpgradeKind::Cleanse => self.cleanse_price,
            UpgradeKind::Health => self.health_price,
            UpgradeKind::Dash => self.dash_price,
        }
    }

    fn section_snapshot(&self) -> SectionSnapshot {
        if !self.section_mode {
            return SectionSnapshot {
                index: 0,
                name: self.room.name.clone(),
                camera_zoom: self.camera.zoom,
                canvas_color: SectionColor {
                    r: 0.310,
                    g: 0.651,
                    b: 0.580,
                    a: 1.0,
                },
                background_color: SectionColor {
                    r: 1.0,
                    g: 1.0,
                    b: 1.0,
                    a: 1.0,
                },
                audio_mutes: vec![false; 7],
                gate: GateSnapshot {
                    x: 0.0,
                    y: 0.0,
                    cost: 0,
                    next_index: 0,
                    paid: true,
                    near: false,
                    can_pay: false,
                },
                shops: Vec::new(),
                wave: self.wave.snapshot(0),
                active_shop: -1,
                transition_seconds: 0.0,
            };
        }
        let section = &self.sections[self.section_index];
        let gate = section.gate;
        let distance = (self.player.position - Vec2::new(gate.x, gate.y)).length();
        let active_enemies = self
            .enemies
            .iter()
            .filter(|enemy| !enemy.finished())
            .count() as u32;
        SectionSnapshot {
            index: self.section_index as u32,
            name: section.name.clone(),
            camera_zoom: section.camera_zoom,
            canvas_color: section.canvas_color,
            background_color: section.background_color,
            audio_mutes: section.audio_mutes.clone(),
            gate: GateSnapshot {
                x: gate.x,
                y: gate.y,
                cost: gate.cost,
                next_index: gate.next_index,
                paid: self.gate_paid,
                near: distance <= 42.0,
                can_pay: !self.gate_paid
                    && self.currency >= gate.cost
                    && self.sections.get(gate.next_index as usize).is_some(),
            },
            shops: self
                .shops
                .iter()
                .enumerate()
                .map(|(id, shop)| ShopSnapshot {
                    id: id as u32,
                    x: shop.x,
                    y: shop.y,
                    open: self.active_shop == Some(id as u32),
                    items: [
                        UpgradeKind::Damage,
                        UpgradeKind::Cleanse,
                        UpgradeKind::Health,
                        UpgradeKind::Dash,
                    ]
                    .iter()
                    .map(|kind| ShopItemSnapshot {
                        kind: *kind,
                        price: self.price_for(*kind),
                        affordable: self.currency >= self.price_for(*kind),
                    })
                    .collect(),
                })
                .collect(),
            wave: self.wave.snapshot(active_enemies),
            active_shop: self.active_shop.map(|id| id as i32).unwrap_or(-1),
            transition_seconds: self.transition_seconds,
        }
    }

    #[flutter_rust_bridge::frb(sync)]
    pub fn tick(&mut self, input: InputFrame, delta_seconds: f64) -> anyhow::Result<GameSnapshot> {
        if !self.paused {
            let mut clock = self.clock.clone();
            let result = clock.advance_with(delta_seconds, |step| {
                self.step_gameplay(input, step);
            });
            self.clock = clock;
            result?;
        }
        let mut snapshot = self.game_snapshot();
        snapshot.events = std::mem::take(&mut self.events);
        Ok(snapshot)
    }

    fn step_gameplay(&mut self, input: InputFrame, dt: f64) {
        if self.hit_stop_seconds > 0.0 {
            self.hit_stop_seconds = (self.hit_stop_seconds - dt).max(0.0);
            return;
        }

        self.transition_seconds = (self.transition_seconds - dt).max(0.0);
        self.update_shop_proximity();
        let mut input = input;
        if self.active_shop.is_some() {
            input.attack_pressed = false;
            input.attack_held = false;
            input.cleanse_pressed = false;
        }

        if !self.player.dead {
            let falls_before = self.player.falls;
            let was_dashing = self.player.dashing;
            self.player.step(
                input,
                dt,
                |x, y| self.room.contains_floor(x, y),
                &mut self.pickups,
            );
            if !was_dashing && self.player.dashing {
                self.push_event(
                    GameEventKind::Dash,
                    self.player.position.x,
                    self.player.position.y,
                    0,
                );
            }
            if self.player.falls > falls_before {
                self.player.take_fall_damage(1);
                self.camera.add_shake(10.0);
                self.hit_stop_seconds = 0.2;
                self.push_event(
                    GameEventKind::PlayerFell,
                    self.player.position.x,
                    self.player.position.y,
                    self.player.falls,
                );
                self.push_event(
                    GameEventKind::PlayerDamaged,
                    self.player.position.x,
                    self.player.position.y,
                    1,
                );
                if self.player.dead {
                    self.push_event(
                        GameEventKind::GameOver,
                        self.player.position.x,
                        self.player.position.y,
                        0,
                    );
                }
            }

            if self.update_gate_and_exit() {
                return;
            }

            if !self.sword.owned() {
                let sword_position = Vec2::new(self.room.sword.x, self.room.sword.y);
                if (self.player.position - sword_position).length() <= self.room.sword.pickup_radius
                {
                    self.sword.pickup(sword_position.x, sword_position.y);
                    self.push_event(
                        GameEventKind::SwordPickup,
                        sword_position.x,
                        sword_position.y,
                        0,
                    );
                }
            }

            self.update_cleanse_targets();
            let was_cleansing = self.sword.snapshot().state == SwordState::Cleansing;

            if let Some(slash) = self
                .sword
                .handle_input(input, &mut self.player, &mut self.shrines)
            {
                let snapshot = slash.snapshot();
                self.slashes.push(slash);
                self.push_event(
                    GameEventKind::SwordSwing,
                    snapshot.x,
                    snapshot.y,
                    snapshot.variant,
                );
            }
            if let Some(slash) = self
                .sword
                .step(dt, input, &mut self.player, &mut self.shrines)
            {
                let snapshot = slash.snapshot();
                self.slashes.push(slash);
                self.push_event(
                    GameEventKind::SwordSwing,
                    snapshot.x,
                    snapshot.y,
                    snapshot.variant,
                );
            }
            if !was_cleansing && self.sword.snapshot().state == SwordState::Cleansing {
                let position = self.sword.snapshot();
                self.push_event(GameEventKind::CleanseStarted, position.x, position.y, 0);
            }
            let shake = self.sword.take_shake();
            if shake > 0.0 {
                self.camera.add_shake(shake);
            }

            self.update_slashes(dt);
            self.update_shrines(dt);
            self.update_coins(dt);
        }

        let active_enemies = self
            .enemies
            .iter()
            .filter(|enemy| !enemy.finished())
            .count() as u32;
        let spawned = self.wave.step(dt, active_enemies, &mut self.rng);
        self.spawn_wave_enemies(spawned);

        for index in 0..self.enemies.len() {
            let action =
                self.enemies[index].step(dt, self.player.position, &self.room, &mut self.rng);
            if let Some(action) = action {
                self.spawn_enemy_action(action);
            }
        }
        self.enemies.retain(|enemy| !enemy.finished());
        self.update_hazards(dt);
        self.camera.step(dt, &self.player);
    }

    fn update_cleanse_targets(&mut self) {
        self.player.can_cleanse = false;
        self.player.cleanse_target = None;
        if !self.sword.owned() {
            return;
        }
        let mut nearest = f64::MAX;
        for shrine in &mut self.shrines {
            shrine.update_can_cleanse(self.player.position, true);
            if shrine.can_cleanse() {
                let distance = (shrine.position() - self.player.position).length();
                if distance < nearest {
                    nearest = distance;
                    self.player.can_cleanse = true;
                    self.player.cleanse_target = Some(shrine.id());
                }
            }
        }
    }

    fn update_slashes(&mut self, dt: f64) {
        let mut hits: Vec<(f64, f64, u32, bool)> = Vec::new();
        for slash in &mut self.slashes {
            for enemy in &mut self.enemies {
                if slash.try_hit(enemy) {
                    let shake = match slash.variant() {
                        0 | 1 => 9.0,
                        _ => 12.0,
                    };
                    self.camera.add_shake(shake);
                    let snapshot = enemy.snapshot();
                    hits.push((snapshot.x, snapshot.y, slash.variant(), enemy.dead()));
                }
            }
            slash.step(dt);
        }
        for (x, y, variant, defeated) in hits {
            self.push_event(GameEventKind::SwordHit, x, y, variant);
            if defeated {
                self.push_event(GameEventKind::EnemyDefeated, x, y, 0);
            }
        }
        self.slashes.retain(|slash| slash.active());
    }

    fn update_shrines(&mut self, dt: f64) {
        let mut completed = Vec::new();
        for shrine in &mut self.shrines {
            if shrine.step(dt, self.cleanse_power) {
                completed.push(shrine.position());
                if shrine.take_reward() {
                    let position = shrine.reward_position();
                    self.coins
                        .push(Coin::new(self.next_coin_id, position.x, position.y));
                    self.next_coin_id = self.next_coin_id.saturating_add(1);
                }
            }
        }
        for position in completed {
            self.push_event(GameEventKind::CleanseCompleted, position.x, position.y, 0);
        }
    }

    fn spawn_enemy_action(&mut self, action: crate::sim::enemy::EnemyAction) {
        match action {
            crate::sim::enemy::EnemyAction::Telegraphs(positions) => {
                for position in positions {
                    self.telegraphs.push(BeamStart::new(
                        self.next_hazard_id,
                        position.x,
                        position.y,
                    ));
                    self.next_hazard_id = self.next_hazard_id.saturating_add(1);
                    self.push_event(GameEventKind::BeamTelegraph, position.x, position.y, 0);
                }
            }
            crate::sim::enemy::EnemyAction::Spears(positions) => {
                for position in positions {
                    let variant = (self.rng.range(1.0, 5.0).floor() as u32).clamp(1, 4);
                    self.spears.push(Spear::new(
                        self.next_hazard_id,
                        position.x,
                        position.y,
                        variant,
                    ));
                    self.next_hazard_id = self.next_hazard_id.saturating_add(1);
                    self.push_event(
                        GameEventKind::SpearLaunched,
                        position.x,
                        position.y,
                        variant,
                    );
                }
            }
        }
    }

    fn update_hazards(&mut self, dt: f64) {
        for telegraph in &mut self.telegraphs {
            telegraph.step(dt);
        }
        self.telegraphs.retain(|telegraph| telegraph.active());

        let can_be_hurt =
            !self.player.dead && self.player.invulnerable_seconds <= 0.0 && !self.player.dashing;
        let mut hits = 0u32;
        let mut landed = Vec::new();
        for spear in &mut self.spears {
            let was_falling = spear.snapshot().state == SpearState::Falling;
            spear.step(dt);
            if was_falling && spear.snapshot().state == SpearState::Landed {
                let snapshot = spear.snapshot();
                landed.push((snapshot.x, snapshot.y, snapshot.landed_variant));
            }
            if spear.try_hit(self.player.position, can_be_hurt) {
                hits = hits.saturating_add(1);
            }
        }
        for (x, y, variant) in landed {
            self.push_event(GameEventKind::SpearLanded, x, y, variant);
        }
        for _ in 0..hits {
            self.damage_player(1);
        }
        self.spears.retain(|spear| spear.active());
    }

    fn update_coins(&mut self, dt: f64) {
        let mut collected = Vec::new();
        for coin in &mut self.coins {
            if coin.step(dt, self.player.position) {
                self.currency = self.currency.saturating_add(1);
                let snapshot = coin.snapshot();
                collected.push((snapshot.x, snapshot.y));
            }
        }
        for (x, y) in collected {
            self.push_event(GameEventKind::CoinCollected, x, y, 0);
        }
        self.coins.retain(|coin| coin.active());
    }

    #[flutter_rust_bridge::frb(sync)]
    pub fn damage_player(&mut self, amount: u32) -> bool {
        if self.player.take_damage(amount as i32) {
            self.camera.add_shake(10.0);
            self.hit_stop_seconds = 0.2;
            self.push_event(
                GameEventKind::PlayerDamaged,
                self.player.position.x,
                self.player.position.y,
                amount,
            );
            if self.player.dead {
                self.push_event(
                    GameEventKind::GameOver,
                    self.player.position.x,
                    self.player.position.y,
                    0,
                );
            }
            true
        } else {
            false
        }
    }

    #[flutter_rust_bridge::frb(sync)]
    pub fn game_snapshot(&self) -> GameSnapshot {
        let mut sword = self.sword.snapshot();
        let cleanse_progress = self
            .shrines
            .iter()
            .map(|shrine| shrine.progress())
            .fold(0.0, f64::max);
        sword.cleanse_progress = cleanse_progress;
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
            sword,
            slashes: self.slashes.iter().map(|slash| slash.snapshot()).collect(),
            enemies: self.enemies.iter().map(|enemy| enemy.snapshot()).collect(),
            shrines: self
                .shrines
                .iter()
                .map(|shrine| shrine.snapshot())
                .collect(),
            coins: self.coins.iter().map(|coin| coin.snapshot()).collect(),
            telegraphs: self
                .telegraphs
                .iter()
                .map(|telegraph| telegraph.snapshot())
                .collect(),
            spears: self.spears.iter().map(|spear| spear.snapshot()).collect(),
            hud: HudSnapshot {
                health: self.player.health,
                max_health: self.player.max_health,
                currency: self.currency,
                dash_charges: self.player.dash_charges,
                max_dashes: self.player.max_dashes,
                sword_owned: self.sword.owned(),
                can_cleanse: self.player.can_cleanse,
                cleanse_progress,
                cleanse_max: 2000.0,
                dead: self.player.dead,
                hit_stop: self.hit_stop_seconds > 0.0,
                damage_power: self.damage_power,
                cleanse_power: self.cleanse_power,
                damage_price: self.damage_price,
                cleanse_price: self.cleanse_price,
                health_price: self.health_price,
                dash_price: self.dash_price,
                active_shop: self.active_shop.map(|id| id as i32).unwrap_or(-1),
            },
            section: self.section_snapshot(),
            events: Vec::new(),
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
        if self.section_mode {
            let sections = self.sections.clone();
            let enemy_template = self.enemy_template.clone();
            self.player = Player::new(0.0, 0.0);
            self.sword = Sword::unarmed(0.0, 0.0);
            self.currency = 0;
            self.cleanse_power = 1.5;
            self.damage_power = 1.0;
            self.damage_price = 1;
            self.cleanse_price = 1;
            self.health_price = 1;
            self.dash_price = 1;
            self.rng = Rng::new(self.seed);
            self.next_enemy_id = 0;
            self.next_hazard_id = 0;
            self.next_coin_id = 0;
            self.sections = sections;
            self.enemy_template = enemy_template;
            self.section_mode = true;
            self.load_section(0);
            self.clock.reset();
        } else if self.room_loaded {
            let room = self.room.clone();
            self.load_room(room);
        } else {
            self.player.reset(0.0, 0.0);
            self.camera = CameraState::new(0.0, 0.0);
            self.pickups.clear();
            self.sword = Sword::unarmed(0.0, 0.0);
            self.slashes.clear();
            self.enemies.clear();
            self.shrines.clear();
            self.coins.clear();
            self.telegraphs.clear();
            self.spears.clear();
            self.currency = 0;
            self.rng = Rng::new(self.seed);
        }
        self.events.clear();
        self.paused = false;
    }

    #[flutter_rust_bridge::frb(sync)]
    pub fn seed(&self) -> u64 {
        self.seed
    }
}

impl RoomDefinition {
    fn empty() -> Self {
        Self {
            name: "empty".to_owned(),
            spawn_x: 0.0,
            spawn_y: 0.0,
            tiles: Vec::new(),
            dash_pickups: Vec::new(),
            sword: SwordDefinition {
                x: 0.0,
                y: 0.0,
                pickup_radius: 5.0,
            },
            shrines: Vec::new(),
            shrine_interaction: ShrineInteraction {
                offset_x: 0.0,
                offset_y: 15.0,
                radius: 27.0,
            },
            enemies: Vec::new(),
        }
    }
}

fn default_enemy_definition() -> EnemyDefinition {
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
    fn info_describes_the_phase_two_core() {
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
            sword: SwordDefinition {
                x: 0.0,
                y: 0.0,
                pickup_radius: 5.0,
            },
            shrines: vec![ShrineDefinition { x: 0.0, y: 0.0 }],
            shrine_interaction: ShrineInteraction {
                offset_x: 0.0,
                offset_y: 15.0,
                radius: 27.0,
            },
            enemies: Vec::new(),
        }
    }

    fn move_right() -> InputFrame {
        InputFrame {
            move_x: 1.0,
            move_y: 0.0,
            dash_pressed: false,
            aim_x: 0.0,
            aim_y: 0.0,
            attack_pressed: false,
            attack_held: false,
            cleanse_pressed: false,
            return_sword_pressed: false,
        }
    }

    fn combat_room() -> RoomDefinition {
        let mut room = test_room();
        room.sword = SwordDefinition {
            x: 0.0,
            y: 0.0,
            pickup_radius: 5.0,
        };
        room.enemies = vec![EnemyDefinition {
            kind: "mumford".to_owned(),
            x: 45.0,
            y: 0.0,
            max_health: 5.0,
            body_offset_x: 5.0,
            body_offset_y: 10.0,
            body_radius: 3.0,
            hurt_offset_x: 5.0,
            hurt_offset_y: 3.0,
            hurt_radius: 7.0,
        }];
        room
    }

    fn cleanse_room() -> RoomDefinition {
        let mut room = test_room();
        room.sword = SwordDefinition {
            x: 0.0,
            y: 0.0,
            pickup_radius: 5.0,
        };
        room.shrines = vec![ShrineDefinition { x: 0.0, y: 0.0 }];
        room
    }

    fn attack_right() -> InputFrame {
        InputFrame {
            aim_x: 1.0,
            attack_pressed: true,
            attack_held: true,
            ..InputFrame::default()
        }
    }

    fn advance(core: &mut GameCore, input: InputFrame, seconds: f64) -> GameSnapshot {
        let steps = (seconds * 60.0).round() as usize;
        let mut snapshot = core.game_snapshot();
        for _ in 0..steps {
            snapshot = core.tick(input, 1.0 / 60.0).expect("valid tick");
        }
        snapshot
    }

    #[test]
    fn sword_pickup_and_first_slash_damage_the_real_mumford_hurtbox() {
        let mut core = GameCore::new(1).expect("valid core");
        core.load_room(combat_room());
        let picked = core
            .tick(InputFrame::default(), 1.0 / 60.0)
            .expect("valid tick");
        assert!(picked.sword.owned);

        let attacked = core.tick(attack_right(), 1.0 / 60.0).expect("valid tick");
        assert_eq!(attacked.sword.state, SwordState::Attacking);
        assert_eq!(attacked.sword.combo_index, 0);
        assert!(!attacked.slashes.is_empty());
        assert!((attacked.enemies[0].health - 4.0).abs() < 1e-9);
        assert!(attacked.enemies[0].hit_flash);
        assert!(attacked.camera.shake_strength > 0.0);
    }

    #[test]
    fn falling_off_the_floor_damages_once_and_plays_awaken() {
        let mut core = GameCore::new(12).expect("valid core");
        core.load_room(test_room());
        let left = InputFrame {
            move_x: -1.0,
            ..InputFrame::default()
        };

        let mut snapshot = core.game_snapshot();
        for _ in 0..240 {
            snapshot = core.tick(left, 1.0 / 60.0).expect("valid tick");
            if snapshot.player.falls > 0 {
                break;
            }
        }
        assert_eq!(snapshot.player.falls, 1);
        assert_eq!(snapshot.player.health, 2);
        assert_eq!(snapshot.player.animation, PlayerAnimation::Awaken);
        assert!(snapshot.hud.hit_stop);
        assert!(snapshot.camera.shake_strength > 0.0);

        let recovered = advance(&mut core, InputFrame::default(), 0.8);
        assert!(!recovered.player.falling);
        assert_eq!(recovered.player.animation, PlayerAnimation::Idle);
        assert_eq!(recovered.player.health, 2);
    }

    #[test]
    fn player_damage_uses_invulnerability_and_hit_stop_and_can_kill() {
        let mut core = GameCore::new(1).expect("valid core");
        core.load_room(test_room());

        assert!(core.damage_player(1));
        let hit = core.game_snapshot();
        assert_eq!(hit.player.health, 2);
        assert!(hit.player.invulnerable);
        assert!(hit.hud.hit_stop);

        assert!(!core.damage_player(1));
        assert_eq!(core.game_snapshot().player.health, 2);

        advance(&mut core, InputFrame::default(), 0.25);
        assert!(!core.damage_player(1));
        advance(&mut core, InputFrame::default(), 2.0);
        assert!(core.damage_player(2));
        let dead = core.game_snapshot();
        assert_eq!(dead.player.health, 0);
        assert!(dead.player.dead);
        assert!(dead.hud.dead);
    }

    #[test]
    fn cleansing_spawns_one_coin_and_increments_currency() {
        let mut core = GameCore::new(1).expect("valid core");
        core.load_room(cleanse_room());
        core.tick(InputFrame::default(), 1.0 / 60.0)
            .expect("valid tick");

        let cleanse = InputFrame {
            cleanse_pressed: true,
            ..InputFrame::default()
        };
        let started = core.tick(cleanse, 1.0 / 60.0).expect("valid tick");
        assert!(started.sword.cleansing);
        assert!(started.player.can_cleanse);

        let plunge = advance(&mut core, InputFrame::default(), 1.1);
        assert!(plunge.sword.cleanse_effect);
        assert!(plunge.shrines[0].progress > 0.0);

        let completed = advance(&mut core, InputFrame::default(), 22.0);
        assert!(completed.shrines[0].state == ShrineState::Cleansed);
        assert!(completed.coins.iter().any(|coin| coin.collected));
        assert_eq!(completed.hud.currency, 1);
        assert_eq!(completed.hud.cleanse_progress, 2000.0);
    }

    fn hazard_room(enemy_count: usize) -> RoomDefinition {
        let mut room = test_room();
        room.tiles = (-2..=6)
            .flat_map(|x| {
                (-4..=4).map(move |y| RoomTile {
                    x: f64::from(x) * 32.0,
                    y: f64::from(y) * 16.0,
                })
            })
            .collect();
        room.enemies = (0..enemy_count)
            .map(|index| EnemyDefinition {
                kind: "mumford".to_owned(),
                x: if index == 0 { 45.0 } else { -45.0 },
                y: 0.0,
                max_health: 5.0,
                body_offset_x: 5.0,
                body_offset_y: 10.0,
                body_radius: 3.0,
                hurt_offset_x: 5.0,
                hurt_offset_y: 3.0,
                hurt_radius: 7.0,
            })
            .collect();
        room
    }

    #[test]
    fn mumford_telegraphs_and_three_spears_damage_the_player() {
        let mut core = GameCore::new(3).expect("valid core");
        core.load_room(hazard_room(1));

        let attacking = advance(&mut core, InputFrame::default(), 0.5);
        assert_eq!(attacking.enemies[0].state, EnemyState::Attacking);

        let warning = advance(&mut core, InputFrame::default(), 0.6);
        assert_eq!(warning.telegraphs.len(), 3);
        assert!(warning.spears.is_empty());

        let launched = advance(&mut core, InputFrame::default(), 0.9);
        assert_eq!(launched.spears.len(), 3);
        assert!(launched
            .spears
            .iter()
            .all(|spear| spear.state == SpearState::Falling));

        let landed = advance(&mut core, InputFrame::default(), 1.3);
        assert_eq!(landed.player.health, 2);
        assert!(landed.player.invulnerable);
        assert!(landed
            .spears
            .iter()
            .any(|spear| spear.state == SpearState::Landed));
    }

    #[test]
    fn two_mumfords_produce_six_independent_spears() {
        let mut core = GameCore::new(4).expect("valid core");
        core.load_room(hazard_room(2));
        advance(&mut core, InputFrame::default(), 0.5);
        advance(&mut core, InputFrame::default(), 1.6);
        let snapshot = core.game_snapshot();
        assert_eq!(snapshot.spears.len(), 6);
        assert_eq!(snapshot.enemies.len(), 2);
    }

    #[test]
    fn spear_damage_does_not_repeat_during_invulnerability() {
        let mut core = GameCore::new(5).expect("valid core");
        core.load_room(hazard_room(1));
        advance(&mut core, InputFrame::default(), 2.0);
        let target = core.spears[0].snapshot();
        core.player.position = Vec2::new(target.x, target.y);
        let snapshot = advance(&mut core, InputFrame::default(), 1.1);
        assert_eq!(snapshot.player.health, 2);
        let after_hit_stop = advance(&mut core, InputFrame::default(), 0.5);
        assert_eq!(after_hit_stop.player.health, 2);
    }

    #[test]
    fn hazard_ids_and_snapshots_are_stable_across_reset() {
        let mut core = GameCore::new(6).expect("valid core");
        core.load_room(hazard_room(1));
        let snapshot = advance(&mut core, InputFrame::default(), 2.0);
        assert!(!snapshot.spears.is_empty());
        core.reset(6);
        let reset = core.game_snapshot();
        assert!(reset.spears.is_empty());
        assert!(reset.telegraphs.is_empty());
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
        assert!(snapshot
            .events
            .iter()
            .any(|event| event.kind == GameEventKind::Dash));
    }

    #[test]
    fn pickup_swing_and_hit_events_are_delivered_once() {
        let mut core = GameCore::new(1).expect("valid core");
        core.load_room(combat_room());

        let picked = core
            .tick(InputFrame::default(), 1.0 / 60.0)
            .expect("valid tick");
        assert!(picked
            .events
            .iter()
            .any(|event| event.kind == GameEventKind::SwordPickup));
        assert!(picked.events.iter().all(|event| event.id > 0));

        let attacked = core.tick(attack_right(), 1.0 / 60.0).expect("valid tick");
        assert!(attacked
            .events
            .iter()
            .any(|event| event.kind == GameEventKind::SwordSwing));
        assert!(attacked
            .events
            .iter()
            .any(|event| event.kind == GameEventKind::SwordHit));

        let repeated = core.game_snapshot();
        assert!(repeated.events.is_empty());
        let idle = core
            .tick(InputFrame::default(), 1.0 / 60.0)
            .expect("valid tick");
        assert!(idle
            .events
            .iter()
            .all(|event| event.kind != GameEventKind::SwordSwing));
    }

    #[test]
    fn damage_and_death_events_are_emitted_by_the_core() {
        let mut core = GameCore::new(1).expect("valid core");
        core.load_room(test_room());

        assert!(core.damage_player(1));
        let damaged = core
            .tick(InputFrame::default(), 1.0 / 60.0)
            .expect("valid tick");
        assert!(damaged
            .events
            .iter()
            .any(|event| event.kind == GameEventKind::PlayerDamaged));

        advance(&mut core, InputFrame::default(), 2.5);
        assert!(core.damage_player(3));
        let dead = core
            .tick(InputFrame::default(), 1.0 / 60.0)
            .expect("valid tick");
        assert!(dead.player.dead);
        assert!(dead
            .events
            .iter()
            .any(|event| event.kind == GameEventKind::GameOver));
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

    fn section(
        name: &str,
        spawn: (f64, f64),
        gate: GateDefinition,
        shops: Vec<ShopDefinition>,
        wave: WaveDefinition,
    ) -> SectionDefinition {
        SectionDefinition {
            name: name.to_owned(),
            spawn_x: spawn.0,
            spawn_y: spawn.1,
            tiles: vec![RoomTile {
                x: spawn.0,
                y: spawn.1,
            }],
            dash_pickups: Vec::new(),
            sword: None,
            shrines: Vec::new(),
            shops,
            gate,
            wave,
            gate_enemies: Vec::new(),
            camera_zoom: 0.55,
            canvas_color: SectionColor {
                r: 0.2,
                g: 0.4,
                b: 0.6,
                a: 1.0,
            },
            background_color: SectionColor {
                r: 0.9,
                g: 0.8,
                b: 0.7,
                a: 1.0,
            },
            audio_mutes: vec![false, true, false, true, false, true, false],
        }
    }

    fn gate(x: f64, y: f64, cost: u32, next_index: u32, exit: (f64, f64)) -> GateDefinition {
        GateDefinition {
            x,
            y,
            cost,
            next_index,
            exit_x: exit.0,
            exit_y: exit.1,
            exit_radius: 32.0,
        }
    }

    fn wave(enabled: bool, max_enemies: u32) -> WaveDefinition {
        WaveDefinition {
            enabled,
            max_enemies,
            base_spawn_amount: 2,
            max_iterations: 6,
            interval_seconds: 16.0,
            spawn_positions: vec![RoomTile { x: 80.0, y: 0.0 }],
        }
    }

    fn section_data(sections: Vec<SectionDefinition>) -> SectionsDefinition {
        SectionsDefinition {
            sections,
            enemy_template: default_enemy_definition(),
        }
    }

    #[test]
    fn loading_sections_replaces_the_room_and_exposes_its_mood() {
        let mut core = GameCore::new(1).expect("valid core");
        let data = section_data(vec![section(
            "intro_section",
            (0.0, 0.0),
            gate(1000.0, 1000.0, 0, 0, (2000.0, 2000.0)),
            Vec::new(),
            wave(false, 0),
        )]);

        core.load_sections(data, 0).expect("valid sections");
        let snapshot = core.game_snapshot();

        assert_eq!(snapshot.section.name, "intro_section");
        assert_eq!(snapshot.section.camera_zoom, 0.55);
        assert_eq!(snapshot.section.canvas_color.g, 0.4);
        assert_eq!(snapshot.camera.zoom, 0.55);
        assert_eq!(snapshot.player.x, 0.0);
        assert!(snapshot.room_loaded);
    }

    #[test]
    fn a_free_gate_pays_heals_and_forces_the_original_dash() {
        let mut core = GameCore::new(1).expect("valid core");
        let data = section_data(vec![section(
            "intro_section",
            (0.0, 0.0),
            gate(0.0, 0.0, 0, 0, (500.0, 500.0)),
            Vec::new(),
            wave(false, 0),
        )]);
        core.load_sections(data, 0).expect("valid sections");
        core.player.health = 1;
        core.player.max_dashes = 1;
        core.player.dash_charges = 1;

        let snapshot = core.tick(InputFrame::default(), 1.0 / 60.0).expect("tick");
        assert!(snapshot.section.gate.paid);
        assert_eq!(snapshot.hud.health, snapshot.hud.max_health);
        assert_eq!(snapshot.player.dash_charges, 0);
        assert!(snapshot.player.dashing);
    }

    #[test]
    fn a_gate_waits_for_enough_coins() {
        let mut core = GameCore::new(1).expect("valid core");
        let data = section_data(vec![section(
            "intro_section",
            (0.0, 0.0),
            gate(0.0, 0.0, 3, 0, (500.0, 500.0)),
            Vec::new(),
            wave(false, 0),
        )]);
        core.load_sections(data, 0).expect("valid sections");

        let snapshot = core.tick(InputFrame::default(), 1.0 / 60.0).expect("tick");
        assert!(!snapshot.section.gate.paid);
        assert!(!snapshot.section.gate.can_pay);
        assert!(snapshot.section.gate.near);
    }

    #[test]
    fn reaching_the_exit_loads_the_next_section() {
        let mut core = GameCore::new(1).expect("valid core");
        let data = section_data(vec![
            section(
                "intro_section",
                (0.0, 0.0),
                gate(0.0, 0.0, 0, 1, (0.0, 0.0)),
                Vec::new(),
                wave(false, 0),
            ),
            section(
                "combat_section_1",
                (40.0, 0.0),
                gate(1000.0, 1000.0, 0, 0, (2000.0, 2000.0)),
                Vec::new(),
                wave(false, 0),
            ),
        ]);
        core.load_sections(data, 0).expect("valid sections");

        let snapshot = core.tick(InputFrame::default(), 1.0 / 60.0).expect("tick");
        assert_eq!(snapshot.section.index, 1);
        assert_eq!(snapshot.section.name, "combat_section_1");
        assert_eq!(snapshot.player.x, 40.0);
        assert!(snapshot.section.transition_seconds > 0.0);
    }

    #[test]
    fn a_shop_opens_on_contact_and_sells_persistent_upgrades() {
        let mut core = GameCore::new(1).expect("valid core");
        let data = section_data(vec![section(
            "hall_section",
            (0.0, 0.0),
            gate(1000.0, 1000.0, 0, 0, (2000.0, 2000.0)),
            vec![ShopDefinition {
                x: 0.0,
                y: 0.0,
                radius: 14.0,
            }],
            wave(false, 0),
        )]);
        core.load_sections(data, 0).expect("valid sections");
        core.currency = 10;

        let snapshot = core.tick(InputFrame::default(), 1.0 / 60.0).expect("tick");
        assert_eq!(snapshot.section.active_shop, 0);
        assert!(snapshot.section.shops[0].open);
        assert_eq!(snapshot.section.shops[0].items.len(), 4);

        assert!(core.buy_upgrade(UpgradeKind::Health));
        let after = core.game_snapshot();
        assert_eq!(after.hud.max_health, 4);
        assert_eq!(after.hud.health, 3);
        assert_eq!(after.hud.currency, 9);
        assert_eq!(after.hud.health_price, 2);
        assert!(core.buy_upgrade(UpgradeKind::Damage));
        let damage = core.game_snapshot();
        assert_eq!(damage.hud.currency, 8);
        assert_eq!(damage.hud.damage_price, 2);
        assert!(damage.hud.damage_power > 1.0);
    }

    #[test]
    fn waves_stop_at_the_enemy_cap() {
        let mut core = GameCore::new(1).expect("valid core");
        let data = section_data(vec![section(
            "combat_section_1",
            (0.0, 0.0),
            gate(1000.0, 1000.0, 0, 0, (2000.0, 2000.0)),
            Vec::new(),
            wave(true, 2),
        )]);
        core.load_sections(data, 0).expect("valid sections");
        let initial = core.game_snapshot();
        assert_eq!(initial.section.wave.active_enemies, 2);
        assert_eq!(initial.section.wave.iterations, 1);

        let later = core.tick(InputFrame::default(), 16.0).expect("tick");
        assert_eq!(later.section.wave.active_enemies, 2);
        assert_eq!(later.section.wave.iterations, 1);
    }

    #[test]
    fn gate_enemies_spawn_when_the_player_approaches_the_gate() {
        let mut core = GameCore::new(2).expect("valid core");
        let mut first = section(
            "intro_section",
            (10.0, 0.0),
            gate(0.0, 0.0, 0, 0, (500.0, 500.0)),
            Vec::new(),
            wave(false, 0),
        );
        first.gate_enemies = vec![RoomTile { x: 5.0, y: 0.0 }];
        core.load_sections(section_data(vec![first]), 0)
            .expect("valid sections");

        let snapshot = core.tick(InputFrame::default(), 1.0 / 60.0).expect("tick");
        assert_eq!(snapshot.enemies.len(), 1);
    }

    #[test]
    fn a_gate_with_a_missing_next_section_never_softlocks() {
        let mut core = GameCore::new(1).expect("valid core");
        let data = section_data(vec![section(
            "intro_section",
            (0.0, 0.0),
            gate(0.0, 0.0, 0, 9, (500.0, 500.0)),
            Vec::new(),
            wave(false, 0),
        )]);
        core.load_sections(data, 0).expect("valid sections");

        let snapshot = core.tick(InputFrame::default(), 1.0 / 60.0).expect("tick");
        assert!(!snapshot.section.gate.paid);
        assert!(!snapshot.section.gate.can_pay);
        assert_eq!(snapshot.section.index, 0);
    }

    #[test]
    fn loading_an_out_of_range_section_is_rejected() {
        let mut core = GameCore::new(1).expect("valid core");
        let data = section_data(vec![section(
            "intro_section",
            (0.0, 0.0),
            gate(1000.0, 1000.0, 0, 0, (2000.0, 2000.0)),
            Vec::new(),
            wave(false, 0),
        )]);
        assert!(core.load_sections(data, 3).is_err());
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
