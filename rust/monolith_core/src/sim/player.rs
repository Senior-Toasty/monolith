use crate::api::core::{DashPickupSnapshot, InputFrame, PlayerAnimation, PlayerSnapshot};
use crate::sim::math::Vec2;

const PLAYER_SPEED: f64 = 85.0;
const PLAYER_ACCELERATION: f64 = PLAYER_SPEED * 10.0;
const PLAYER_FRICTION: f64 = PLAYER_SPEED * 10.0;
const DASH_SPEED: f64 = PLAYER_SPEED * 3.75;
const DASH_DECAY: f64 = PLAYER_SPEED * 6.5;
const DASH_DURATION: f64 = 0.5;
const DASH_RECHARGE_SECONDS: f64 = 2.0;
const DASH_PICKUP_RADIUS: f64 = 12.0;
const FALL_RESPAWN_SECONDS: f64 = 0.2;
const AWAKEN_SECONDS: f64 = 5.0 / 14.0;
const FOOT_OFFSET_Y: f64 = 10.0;
const MAX_HEALTH: i32 = 3;
const INVULNERABLE_SECONDS: f64 = 2.0;
const SWING_DECAY: f64 = 500.0;

#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub(crate) struct PickupState {
    pub id: u32,
    pub x_milli: i32,
    pub y_milli: i32,
    pub collected: bool,
}

impl PickupState {
    pub fn new(id: u32, x: f64, y: f64) -> Self {
        Self {
            id,
            x_milli: (x * 1000.0).round() as i32,
            y_milli: (y * 1000.0).round() as i32,
            collected: false,
        }
    }

    fn position(self) -> Vec2 {
        Vec2::new(
            f64::from(self.x_milli) / 1000.0,
            f64::from(self.y_milli) / 1000.0,
        )
    }

    pub fn snapshot(self) -> DashPickupSnapshot {
        DashPickupSnapshot {
            id: self.id,
            x: f64::from(self.x_milli) / 1000.0,
            y: f64::from(self.y_milli) / 1000.0,
            collected: self.collected,
        }
    }
}

#[derive(Debug, Clone)]
pub(crate) struct Player {
    pub position: Vec2,
    pub velocity: Vec2,
    pub facing: f64,
    pub dashing: bool,
    pub dash_charges: u32,
    pub max_dashes: u32,
    pub on_floor: bool,
    pub falling: bool,
    pub falls: u32,
    pub health: i32,
    pub max_health: i32,
    pub invulnerable_seconds: f64,
    pub dead: bool,
    pub can_cleanse: bool,
    pub cleanse_target: Option<u32>,
    pub swinging: bool,
    pub swing_direction: Vec2,
    pub swing_speed: f64,
    animation: PlayerAnimation,
    animation_time: f64,
    dash_time: f64,
    dash_direction: Vec2,
    dash_speed: f64,
    recharging: Vec<f64>,
    last_safe: Vec2,
}

impl Player {
    pub fn new(spawn_x: f64, spawn_y: f64) -> Self {
        let spawn = Vec2::new(spawn_x, spawn_y);
        Self {
            position: spawn,
            velocity: Vec2::ZERO,
            facing: 1.0,
            dashing: false,
            dash_charges: 0,
            max_dashes: 0,
            on_floor: true,
            falling: false,
            falls: 0,
            health: MAX_HEALTH,
            max_health: MAX_HEALTH,
            invulnerable_seconds: 0.0,
            dead: false,
            can_cleanse: false,
            cleanse_target: None,
            swinging: false,
            swing_direction: Vec2::ZERO,
            swing_speed: 0.0,
            animation: PlayerAnimation::Idle,
            animation_time: 0.0,
            dash_time: 0.0,
            dash_direction: Vec2::ZERO,
            dash_speed: 0.0,
            recharging: Vec::new(),
            last_safe: spawn,
        }
    }

    pub fn reset(&mut self, spawn_x: f64, spawn_y: f64) {
        *self = Self::new(spawn_x, spawn_y);
    }

    /// Moves a surviving run into a new section without resetting upgrades.
    pub fn place_at(&mut self, x: f64, y: f64) {
        self.position = Vec2::new(x, y);
        self.velocity = Vec2::ZERO;
        self.dashing = false;
        self.dash_time = 0.0;
        self.dash_direction = Vec2::ZERO;
        self.dash_speed = 0.0;
        self.falling = false;
        self.on_floor = true;
        self.swinging = false;
        self.swing_speed = 0.0;
        self.swing_direction = Vec2::ZERO;
        self.invulnerable_seconds = 0.0;
        self.animation = PlayerAnimation::Idle;
        self.animation_time = 0.0;
        self.last_safe = self.position;
        self.health = self.health.clamp(0, self.max_health);
    }

    pub fn heal_full(&mut self) {
        self.health = self.max_health;
    }

    pub fn force_dash(&mut self, direction: Vec2) -> bool {
        if self.dash_charges == 0 || self.falling || self.dead {
            return false;
        }
        self.dash_charges -= 1;
        self.recharging.push(DASH_RECHARGE_SECONDS);
        self.dashing = true;
        self.dash_time = 0.0;
        self.dash_direction = direction.normalized();
        self.dash_speed = DASH_SPEED;
        self.last_safe = self.position;
        self.set_animation(PlayerAnimation::Dash);
        true
    }

    pub fn animation(&self) -> PlayerAnimation {
        self.animation
    }

    pub fn animation_time(&self) -> f64 {
        self.animation_time
    }

    pub fn tick_status(&mut self, dt: f64) {
        self.invulnerable_seconds = (self.invulnerable_seconds - dt).max(0.0);
    }

    pub fn take_damage(&mut self, amount: i32) -> bool {
        if self.dead || self.invulnerable_seconds > 0.0 || self.dashing {
            return false;
        }
        self.health = (self.health - amount.max(0)).max(0);
        self.invulnerable_seconds = INVULNERABLE_SECONDS;
        if self.health == 0 {
            self.dead = true;
            self.velocity = Vec2::ZERO;
            self.dashing = false;
            self.swinging = false;
            self.set_animation(PlayerAnimation::Idle);
        }
        true
    }

    pub fn take_fall_damage(&mut self, amount: i32) -> bool {
        if self.dead {
            return false;
        }
        self.health = (self.health - amount.max(0)).max(0);
        if self.health == 0 {
            self.dead = true;
            self.velocity = Vec2::ZERO;
            self.dashing = false;
            self.swinging = false;
            self.set_animation(PlayerAnimation::Idle);
        }
        true
    }

    pub fn start_swing(&mut self, direction: Vec2, speed: f64) {
        self.swinging = true;
        self.swing_direction = direction.normalized();
        self.swing_speed = speed;
    }

    pub fn step(
        &mut self,
        input: InputFrame,
        dt: f64,
        contains_floor: impl Fn(f64, f64) -> bool,
        pickups: &mut [PickupState],
    ) {
        self.tick_status(dt);

        if self.dead {
            self.velocity = Vec2::ZERO;
            self.set_animation(PlayerAnimation::Idle);
            return;
        }

        self.recharge(dt);

        if self.falling {
            self.animation_time += dt;
            if self.animation == PlayerAnimation::Awaken {
                if self.animation_time >= AWAKEN_SECONDS {
                    self.falling = false;
                    self.on_floor = true;
                    self.set_animation(PlayerAnimation::Idle);
                }
                return;
            }
            if self.animation_time >= FALL_RESPAWN_SECONDS {
                self.position = self.last_safe;
                self.velocity = Vec2::ZERO;
                self.on_floor = true;
                self.falls = self.falls.saturating_add(1);
                self.animation = PlayerAnimation::Awaken;
                self.animation_time = 0.0;
            }
            return;
        }

        if self.swinging {
            self.velocity = self
                .velocity
                .move_toward(self.swing_direction * self.swing_speed, 100.0);
            self.position = self.position + self.velocity * dt;
            self.swing_speed = (self.swing_speed - SWING_DECAY * dt).max(0.0);
            self.on_floor = contains_floor(self.position.x, self.position.y + FOOT_OFFSET_Y);
            if self.on_floor {
                self.last_safe = self.position;
            }
            self.set_animation(PlayerAnimation::Idle);
            return;
        }

        let mut movement = Vec2::new(input.move_x, input.move_y / 2.0).normalized();
        if movement.length() <= f64::EPSILON {
            movement = Vec2::ZERO;
        }

        if movement.x > 0.0 {
            self.facing = 1.0;
        } else if movement.x < 0.0 {
            self.facing = -1.0;
        }

        if input.dash_pressed
            && !self.dashing
            && self.dash_charges > 0
            && movement.length() > f64::EPSILON
        {
            self.start_dash(movement);
        }

        if self.dashing {
            self.dash_time += dt;
            self.dash_speed = (self.dash_speed - DASH_DECAY * dt).max(0.0);
            let target = self.dash_direction * self.dash_speed;
            self.velocity = self.velocity.move_toward(target, 100.0);
            self.position = self.position + self.velocity * dt;
            self.set_animation(PlayerAnimation::Dash);
            if self.dash_time >= DASH_DURATION {
                self.dashing = false;
                self.dash_time = 0.0;
            }
        } else {
            let target = if movement.length() > f64::EPSILON {
                movement * PLAYER_SPEED
            } else {
                Vec2::ZERO
            };
            let rate = if movement.length() > f64::EPSILON {
                PLAYER_ACCELERATION
            } else {
                PLAYER_FRICTION
            };
            self.velocity = self.velocity.move_toward(target, rate * dt);
            self.position = self.position + self.velocity * dt;
            if movement.length() > f64::EPSILON {
                self.set_animation(PlayerAnimation::Walk);
            } else {
                self.set_animation(PlayerAnimation::Idle);
            }
        }

        self.on_floor = contains_floor(self.position.x, self.position.y + FOOT_OFFSET_Y);
        if self.on_floor {
            self.last_safe = self.position;
        } else if !self.dashing {
            self.falling = true;
            self.velocity = Vec2::ZERO;
            self.animation = PlayerAnimation::Fallen;
            self.animation_time = 0.0;
        }

        self.collect_pickups(pickups);
    }

    fn start_dash(&mut self, direction: Vec2) {
        self.dash_charges -= 1;
        self.recharging.push(DASH_RECHARGE_SECONDS);
        self.dashing = true;
        self.dash_time = 0.0;
        self.dash_direction = direction;
        self.dash_speed = DASH_SPEED;
        self.facing = if direction.x < 0.0 { -1.0 } else { 1.0 };
        self.set_animation(PlayerAnimation::Dash);
    }

    fn recharge(&mut self, dt: f64) {
        for timer in &mut self.recharging {
            *timer -= dt;
        }
        let mut recharged = 0;
        self.recharging.retain(|timer| {
            if *timer <= 0.0 {
                recharged += 1;
                false
            } else {
                true
            }
        });
        if recharged > 0 {
            self.dash_charges = (self.dash_charges + recharged).min(self.max_dashes);
        }
    }

    fn collect_pickups(&mut self, pickups: &mut [PickupState]) {
        for pickup in pickups.iter_mut() {
            if pickup.collected {
                continue;
            }
            let distance = (pickup.position() - self.position).length();
            if distance <= DASH_PICKUP_RADIUS {
                pickup.collected = true;
                self.max_dashes += 1;
                self.dash_charges = self.max_dashes;
            }
        }
    }

    fn set_animation(&mut self, animation: PlayerAnimation) {
        if self.animation != animation {
            self.animation = animation;
            self.animation_time = 0.0;
        } else {
            self.animation_time += 1.0 / 60.0;
        }
    }

    pub fn snapshot(&self) -> PlayerSnapshot {
        PlayerSnapshot {
            x: self.position.x,
            y: self.position.y,
            velocity_x: self.velocity.x,
            velocity_y: self.velocity.y,
            facing: self.facing,
            animation: self.animation(),
            animation_time: self.animation_time(),
            dashing: self.dashing,
            dash_charges: self.dash_charges,
            max_dashes: self.max_dashes,
            on_floor: self.on_floor,
            falling: self.falling,
            falls: self.falls,
            health: self.health,
            max_health: self.max_health,
            invulnerable: self.invulnerable_seconds > 0.0,
            dead: self.dead,
            can_cleanse: self.can_cleanse,
            swinging: self.swinging,
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn flat_room(_x: f64, _y: f64) -> bool {
        true
    }

    fn input(x: f64, y: f64) -> InputFrame {
        InputFrame {
            move_x: x,
            move_y: y,
            dash_pressed: false,
            aim_x: 0.0,
            aim_y: 0.0,
            attack_pressed: false,
            attack_held: false,
            cleanse_pressed: false,
            return_sword_pressed: false,
        }
    }

    #[test]
    fn vertical_input_is_halved_before_normalizing() {
        let mut player = Player::new(0.0, 0.0);
        for _ in 0..60 {
            player.step(input(1.0, 1.0), 1.0 / 60.0, flat_room, &mut []);
        }

        assert!((player.velocity.x - 76.03).abs() < 0.1);
        assert!((player.velocity.y - 38.01).abs() < 0.1);
        assert!((player.velocity.x / player.velocity.y - 2.0).abs() < 1e-6);
    }

    #[test]
    fn movement_accelerates_to_the_original_speed_and_friction_stops_it() {
        let mut player = Player::new(0.0, 0.0);
        for _ in 0..60 {
            player.step(input(1.0, 0.0), 1.0 / 60.0, flat_room, &mut []);
        }
        assert!((player.velocity.x - PLAYER_SPEED).abs() < 1e-6);

        for _ in 0..60 {
            player.step(input(0.0, 0.0), 1.0 / 60.0, flat_room, &mut []);
        }
        assert!(player.velocity.x.abs() < 1e-6);
    }

    #[test]
    fn dash_requires_a_charge_and_starts_at_the_original_speed() {
        let mut player = Player::new(0.0, 0.0);
        let mut dash = input(1.0, 0.0);
        dash.dash_pressed = true;

        player.step(dash, 1.0 / 60.0, flat_room, &mut []);
        assert!(!player.dashing);
        assert_eq!(player.dash_charges, 0);

        player.dash_charges = 1;
        player.max_dashes = 1;
        player.step(dash, 1.0 / 60.0, flat_room, &mut []);
        assert!(player.dashing);
        assert_eq!(player.dash_charges, 0);
        assert!((player.dash_speed - (DASH_SPEED - DASH_DECAY / 60.0)).abs() < 1e-9);
        assert_eq!(player.animation(), PlayerAnimation::Dash);
    }

    #[test]
    fn dash_ends_after_the_original_animation_duration() {
        let mut player = Player::new(0.0, 0.0);
        player.dash_charges = 1;
        player.max_dashes = 1;
        let mut dash = input(1.0, 0.0);
        dash.dash_pressed = true;
        player.step(dash, 1.0 / 60.0, flat_room, &mut []);

        for _ in 0..29 {
            player.step(input(1.0, 0.0), 1.0 / 60.0, flat_room, &mut []);
        }
        assert!(player.dashing);
        player.step(input(1.0, 0.0), 1.0 / 60.0, flat_room, &mut []);
        assert!(!player.dashing);
    }

    #[test]
    fn dash_charge_recharges_after_two_seconds() {
        let mut player = Player::new(0.0, 0.0);
        player.dash_charges = 1;
        player.max_dashes = 1;
        let mut dash = input(1.0, 0.0);
        dash.dash_pressed = true;
        player.step(dash, 1.0 / 60.0, flat_room, &mut []);

        for _ in 0..119 {
            player.step(input(0.0, 0.0), 1.0 / 60.0, flat_room, &mut []);
        }
        assert_eq!(player.dash_charges, 0);
        player.step(input(0.0, 0.0), 1.0 / 60.0, flat_room, &mut []);
        assert_eq!(player.dash_charges, 0);
        player.step(input(0.0, 0.0), 1.0 / 60.0, flat_room, &mut []);
        assert_eq!(player.dash_charges, 1);
    }

    #[test]
    fn pickup_increases_max_dash_and_refills_charges() {
        let mut player = Player::new(0.0, 0.0);
        let mut pickups = [PickupState::new(0, 4.0, 0.0)];

        player.step(input(0.0, 0.0), 1.0 / 60.0, flat_room, &mut pickups);

        assert!(pickups[0].collected);
        assert_eq!(player.max_dashes, 1);
        assert_eq!(player.dash_charges, 1);
    }

    #[test]
    fn walking_off_the_floor_respawns_at_the_last_safe_position() {
        let mut player = Player::new(0.0, 0.0);
        player.step(input(1.0, 0.0), 1.0 / 60.0, |_x, _y| false, &mut []);
        assert!(player.falling);

        for _ in 0..13 {
            player.step(input(0.0, 0.0), 1.0 / 60.0, |_x, _y| false, &mut []);
        }
        assert_eq!(player.falls, 1);
        assert_eq!(player.animation(), PlayerAnimation::Awaken);
        assert_eq!(player.position, Vec2::ZERO);

        for _ in 0..22 {
            player.step(input(0.0, 0.0), 1.0 / 60.0, |_x, _y| false, &mut []);
        }
        assert!(!player.falling);
        assert_eq!(player.animation(), PlayerAnimation::Idle);
    }

    #[test]
    fn health_starts_at_three_and_invulnerability_blocks_repeated_hits() {
        let mut player = Player::new(0.0, 0.0);
        assert_eq!(player.health, 3);

        assert!(player.take_damage(1));
        assert_eq!(player.health, 2);
        assert!(!player.take_damage(1));
        assert_eq!(player.health, 2);

        for _ in 0..121 {
            player.tick_status(1.0 / 60.0);
        }
        assert!(player.take_damage(1));
        assert_eq!(player.health, 1);
    }

    #[test]
    fn death_stops_the_player_and_reports_it_in_the_snapshot() {
        let mut player = Player::new(0.0, 0.0);
        player.take_damage(3);
        assert!(player.dead);
        assert_eq!(player.health, 0);

        player.step(input(1.0, 0.0), 1.0 / 60.0, flat_room, &mut []);
        assert_eq!(player.velocity, Vec2::ZERO);
        assert!(player.snapshot().dead);
    }

    #[test]
    fn dash_blocks_damage_and_swing_uses_the_original_lunge_decay() {
        let mut player = Player::new(0.0, 0.0);
        player.dashing = true;
        assert!(!player.take_damage(1));
        player.dashing = false;

        player.start_swing(Vec2::new(1.0, 0.0), 50.0);
        player.step(input(0.0, 0.0), 1.0 / 60.0, flat_room, &mut []);
        assert!(player.swinging);
        assert!(player.velocity.x > 0.0);
        assert!(player.swing_speed < 50.0);
    }
}
