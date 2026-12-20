use crate::api::core::{
    EnemyAnimation, EnemyDefinition, EnemySnapshot, EnemyState, RoomDefinition,
};
use crate::sim::math::Vec2;
use crate::sim::rng::Rng;

const HIT_FLASH_SECONDS: f64 = 0.2;
const DEATH_FADE_SECONDS: f64 = 0.3;
const SPAWN_SECONDS: f64 = 0.16 + 0.3;
const IDLE_SECONDS: f64 = 1.0;
const WALK_SECONDS: f64 = 3.0;
const ATTACK_SECONDS: f64 = 1.5;
const ATTACK_ANIMATION_SECONDS: f64 = 7.0 / 12.0;
const SPEED: f64 = 20.0;
const ACCELERATION: f64 = 600.0;
const ATTACK_RADIUS: f64 = 241.002;
const PLAYER_BODY_OFFSET: Vec2 = Vec2::new(0.0, 10.0);
const PLAYER_BODY_RADIUS: f64 = 2.0;
const GROUND_OFFSETS: [Vec2; 3] = [
    Vec2::new(-17.0, 6.0),
    Vec2::new(-2.0, 18.0),
    Vec2::new(17.0, 11.0),
];

#[derive(Debug, Clone, Copy)]
pub(crate) enum EnemyAction {
    Telegraphs([Vec2; 3]),
    Spears([Vec2; 3]),
}

#[derive(Debug, Clone)]
pub(crate) struct Mumford {
    id: u32,
    position: Vec2,
    velocity: Vec2,
    direction: Vec2,
    health: f64,
    max_health: f64,
    body_offset: Vec2,
    hurt_offset: Vec2,
    hurt_radius: f64,
    state: EnemyState,
    animation: EnemyAnimation,
    animation_time: f64,
    facing: f64,
    spawn_seconds: f64,
    idle_seconds: f64,
    walk_seconds: f64,
    attack_seconds: f64,
    attack_animation_fired: bool,
    attack_area_enabled: bool,
    hit_flash_seconds: f64,
    death_seconds: f64,
}

impl Mumford {
    pub fn new(id: u32, definition: &EnemyDefinition) -> Self {
        Self {
            id,
            position: Vec2::new(definition.x, definition.y),
            velocity: Vec2::ZERO,
            direction: Vec2::ZERO,
            health: definition.max_health,
            max_health: definition.max_health,
            body_offset: Vec2::new(definition.body_offset_x, definition.body_offset_y),
            hurt_offset: Vec2::new(definition.hurt_offset_x, definition.hurt_offset_y),
            hurt_radius: definition.hurt_radius,
            state: EnemyState::Idle,
            animation: EnemyAnimation::Idle,
            animation_time: 0.0,
            facing: -1.0,
            spawn_seconds: SPAWN_SECONDS,
            idle_seconds: IDLE_SECONDS,
            walk_seconds: 0.0,
            attack_seconds: 0.0,
            attack_animation_fired: false,
            attack_area_enabled: true,
            hit_flash_seconds: 0.0,
            death_seconds: 0.0,
        }
    }

    pub fn id(&self) -> u32 {
        self.id
    }

    pub fn hurt_center(&self) -> Vec2 {
        self.position + self.hurt_offset
    }

    pub fn hurt_radius(&self) -> f64 {
        self.hurt_radius
    }

    pub fn dead(&self) -> bool {
        matches!(self.state, EnemyState::Dying | EnemyState::Dead)
    }

    pub fn finished(&self) -> bool {
        self.state == EnemyState::Dead
    }

    pub fn take_damage(&mut self, amount: f64) -> bool {
        if self.dead() {
            return false;
        }
        self.health = (self.health - amount).max(0.0);
        self.hit_flash_seconds = HIT_FLASH_SECONDS;
        if self.health <= 0.0 {
            self.state = EnemyState::Dying;
            self.death_seconds = DEATH_FADE_SECONDS;
            self.velocity = Vec2::ZERO;
        }
        true
    }

    /// Advances Mumford and returns at most one world event for the core.
    ///
    /// This follows the recovered `mumford.gd` state machine: a 0.46 s spawn,
    /// a one-second idle, a three-second walk/wander window, a 1.5 s attack,
    /// and three ground telegraphs followed by three target spears.
    pub fn step(
        &mut self,
        dt: f64,
        player_position: Vec2,
        room: &RoomDefinition,
        rng: &mut Rng,
    ) -> Option<EnemyAction> {
        self.animation_time += dt;
        self.hit_flash_seconds = (self.hit_flash_seconds - dt).max(0.0);

        if self.state == EnemyState::Dying {
            self.death_seconds = (self.death_seconds - dt).max(0.0);
            if self.death_seconds <= 0.0 {
                self.state = EnemyState::Dead;
            }
            return None;
        }

        if self.spawn_seconds > 0.0 {
            self.spawn_seconds = (self.spawn_seconds - dt).max(0.0);
            if self.spawn_seconds == 0.0 {
                self.idle_seconds = IDLE_SECONDS;
            }
            return None;
        }
        if self.state == EnemyState::Dead {
            return None;
        }

        if self.attack_area_enabled
            && self.state != EnemyState::Attacking
            && self.attack_area_contains(player_position)
        {
            self.start_attack(player_position);
            return None;
        }

        match self.state {
            EnemyState::Idle => {
                self.set_animation(EnemyAnimation::Idle);
                self.idle_seconds -= dt;
                if self.idle_seconds <= 0.0 {
                    self.begin_move(player_position, rng);
                }
                None
            }
            EnemyState::WalkingToPlayer | EnemyState::Wandering => {
                self.set_animation(EnemyAnimation::Walk);
                if self.state == EnemyState::WalkingToPlayer {
                    self.direction = (player_position - self.position).normalized();
                }
                self.update_facing(self.direction);
                self.velocity = self
                    .velocity
                    .move_toward(self.direction * SPEED, ACCELERATION * dt);
                self.move_with_floor(dt, room);
                self.walk_seconds -= dt;
                if self.walk_seconds <= 0.0 {
                    self.enter_idle();
                }
                None
            }
            EnemyState::Attacking => {
                self.set_animation(EnemyAnimation::Attack);
                self.velocity = Vec2::ZERO;
                self.attack_seconds -= dt;
                if !self.attack_animation_fired && self.animation_time >= ATTACK_ANIMATION_SECONDS {
                    self.attack_animation_fired = true;
                    return Some(EnemyAction::Telegraphs(
                        GROUND_OFFSETS.map(|offset| self.position + offset),
                    ));
                }
                if self.attack_seconds <= 0.0 {
                    let targets = std::array::from_fn(|_| {
                        player_position + Vec2::new(rng.range(-45.0, 45.0), rng.range(-40.0, 40.0))
                    });
                    self.begin_move(player_position, rng);
                    return Some(EnemyAction::Spears(targets));
                }
                None
            }
            EnemyState::Stunned => {
                self.set_animation(EnemyAnimation::Stun);
                None
            }
            EnemyState::Dying | EnemyState::Dead => None,
        }
    }

    fn attack_area_contains(&self, player_position: Vec2) -> bool {
        let player_body = player_position + PLAYER_BODY_OFFSET;
        let enemy_body = self.position + self.body_offset;
        (player_body - enemy_body).length() <= ATTACK_RADIUS + PLAYER_BODY_RADIUS
    }

    fn start_attack(&mut self, player_position: Vec2) {
        self.state = EnemyState::Attacking;
        self.animation = EnemyAnimation::Attack;
        self.animation_time = 0.0;
        self.attack_seconds = ATTACK_SECONDS;
        self.attack_animation_fired = false;
        self.attack_area_enabled = false;
        self.velocity = Vec2::ZERO;
        self.update_facing(Vec2::new(player_position.x - self.position.x, 0.0));
    }

    fn begin_move(&mut self, player_position: Vec2, rng: &mut Rng) {
        self.walk_seconds = WALK_SECONDS;
        self.direction = (player_position - self.position).normalized();
        self.update_facing(self.direction);
        if rng.range(0.0, 3.0) >= 2.0 {
            self.state = EnemyState::WalkingToPlayer;
        } else {
            self.state = EnemyState::Wandering;
        }
        self.animation = EnemyAnimation::Walk;
        self.animation_time = 0.0;
    }

    fn enter_idle(&mut self) {
        self.state = EnemyState::Idle;
        self.animation = EnemyAnimation::Idle;
        self.animation_time = 0.0;
        self.idle_seconds = IDLE_SECONDS;
        self.velocity = Vec2::ZERO;
        self.attack_area_enabled = true;
    }

    fn move_with_floor(&mut self, dt: f64, room: &RoomDefinition) {
        let next = self.position + self.velocity * dt;
        if room.contains_floor(next.x + self.body_offset.x, next.y + self.body_offset.y) {
            self.position = next;
            return;
        }
        self.velocity = Vec2::ZERO;
        if self.state == EnemyState::Wandering {
            self.direction = Vec2::new(-self.direction.x, -self.direction.y);
        }
    }

    fn update_facing(&mut self, direction: Vec2) {
        if direction.x > 0.0 {
            self.facing = 1.0;
        } else if direction.x < 0.0 {
            self.facing = -1.0;
        }
    }

    fn set_animation(&mut self, animation: EnemyAnimation) {
        if self.animation != animation {
            self.animation = animation;
            self.animation_time = 0.0;
        }
    }

    pub fn snapshot(&self) -> EnemySnapshot {
        let spawn_progress = if self.spawn_seconds > 0.0 {
            1.0 - (self.spawn_seconds / SPAWN_SECONDS).clamp(0.0, 1.0)
        } else {
            1.0
        };
        let scale = if self.spawn_seconds > 0.0 {
            1.0 + 0.2 * (spawn_progress * std::f64::consts::PI).sin()
        } else {
            1.0
        };
        let alpha = if self.state == EnemyState::Dying {
            (self.death_seconds / DEATH_FADE_SECONDS).clamp(0.0, 1.0)
        } else if self.state == EnemyState::Dead {
            0.0
        } else if self.spawn_seconds > 0.0 {
            (spawn_progress / 0.35).clamp(0.0, 1.0)
        } else {
            1.0
        };
        EnemySnapshot {
            id: self.id,
            x: self.position.x,
            y: self.position.y,
            health: self.health,
            max_health: self.max_health,
            state: self.state,
            animation: self.animation,
            animation_time: self.animation_time,
            facing: self.facing,
            hit_flash: self.hit_flash_seconds > 0.0,
            alpha,
            scale,
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::api::core::RoomTile;

    fn room() -> RoomDefinition {
        let mut tiles = Vec::new();
        for x in -20..=20 {
            for y in -20..=20 {
                tiles.push(RoomTile {
                    x: f64::from(x) * 32.0,
                    y: f64::from(y) * 16.0,
                });
            }
        }
        RoomDefinition {
            name: "enemy-test".to_owned(),
            spawn_x: 0.0,
            spawn_y: 0.0,
            tiles,
            dash_pickups: Vec::new(),
            sword: crate::api::core::SwordDefinition {
                x: 0.0,
                y: 0.0,
                pickup_radius: 5.0,
            },
            shrines: Vec::new(),
            shrine_interaction: crate::api::core::ShrineInteraction {
                offset_x: 0.0,
                offset_y: 15.0,
                radius: 27.0,
            },
            enemies: Vec::new(),
        }
    }

    fn mumford(x: f64, y: f64) -> Mumford {
        Mumford::new(
            0,
            &EnemyDefinition {
                kind: "mumford".to_owned(),
                x,
                y,
                max_health: 5.0,
                body_offset_x: 5.0,
                body_offset_y: 10.0,
                body_radius: 3.0,
                hurt_offset_x: 5.0,
                hurt_offset_y: 3.0,
                hurt_radius: 7.0,
            },
        )
    }

    fn step_for(
        enemy: &mut Mumford,
        seconds: f64,
        player: Vec2,
        rng: &mut Rng,
    ) -> Vec<EnemyAction> {
        let room = room();
        let mut actions = Vec::new();
        for _ in 0..(seconds * 60.0).round() as u32 {
            if let Some(action) = enemy.step(1.0 / 60.0, player, &room, rng) {
                actions.push(action);
            }
        }
        actions
    }

    #[test]
    fn damage_uses_the_original_five_health_and_flashes() {
        let mut enemy = mumford(0.0, 0.0);
        assert!(enemy.take_damage(1.5));
        assert_eq!(enemy.snapshot().health, 3.5);
        assert!(enemy.snapshot().hit_flash);
        assert!(enemy.take_damage(2.0));
        assert_eq!(enemy.snapshot().health, 1.5);
        assert!(!enemy.dead());
    }

    #[test]
    fn death_fades_for_three_tenths_of_a_second_then_disappears() {
        let mut enemy = mumford(0.0, 0.0);
        assert!(enemy.take_damage(5.0));
        assert!(enemy.dead());
        assert_eq!(enemy.snapshot().state, EnemyState::Dying);
        assert!(enemy.snapshot().alpha > 0.9);

        for _ in 0..19 {
            enemy.step(1.0 / 60.0, Vec2::ZERO, &room(), &mut Rng::new(1));
        }
        assert_eq!(enemy.snapshot().state, EnemyState::Dead);
        assert_eq!(enemy.snapshot().alpha, 0.0);
    }

    #[test]
    fn dying_enemies_cannot_be_hit_again() {
        let mut enemy = mumford(0.0, 0.0);
        enemy.take_damage(5.0);
        assert!(!enemy.take_damage(1.0));
    }

    #[test]
    fn spawn_is_followed_by_idle_and_then_movement() {
        let mut enemy = mumford(0.0, 0.0);
        let mut rng = Rng::new(3);
        let player = Vec2::new(500.0, 0.0);
        let actions = step_for(&mut enemy, 0.4, player, &mut rng);
        assert!(actions.is_empty());
        assert_eq!(enemy.snapshot().state, EnemyState::Idle);
        assert!(enemy.snapshot().scale > 1.0);

        step_for(&mut enemy, 1.1, player, &mut rng);
        assert!(matches!(
            enemy.snapshot().state,
            EnemyState::WalkingToPlayer | EnemyState::Wandering
        ));
        let start = enemy.position;
        step_for(&mut enemy, 1.0, player, &mut rng);
        assert!(enemy.position.x > start.x);
    }

    #[test]
    fn attack_telegraphs_then_spawns_three_spears_at_the_player() {
        let mut enemy = mumford(0.0, 0.0);
        let mut rng = Rng::new(4);
        let player = Vec2::new(100.0, 0.0);
        let actions = step_for(&mut enemy, 0.5, player, &mut rng);
        assert!(actions.is_empty());
        assert_eq!(enemy.snapshot().state, EnemyState::Attacking);
        assert_eq!(enemy.snapshot().animation, EnemyAnimation::Attack);

        let actions = step_for(&mut enemy, 0.6, player, &mut rng);
        assert!(matches!(actions.first(), Some(EnemyAction::Telegraphs(_))));
        let actions = step_for(&mut enemy, 0.9, player, &mut rng);
        assert!(matches!(actions.first(), Some(EnemyAction::Spears(_))));
        if let Some(EnemyAction::Spears(targets)) = actions.first() {
            assert_eq!(targets.len(), 3);
            for target in targets {
                assert!((target.x - player.x).abs() <= 45.0);
                assert!((target.y - player.y).abs() <= 40.0);
            }
        }
        assert!(matches!(
            enemy.snapshot().state,
            EnemyState::WalkingToPlayer | EnemyState::Wandering
        ));

        step_for(&mut enemy, 3.1, player, &mut rng);
        assert_eq!(enemy.snapshot().state, EnemyState::Attacking);
    }

    #[test]
    fn enemy_does_not_attack_from_outside_the_recovered_radius() {
        let mut enemy = mumford(0.0, 0.0);
        let mut rng = Rng::new(5);
        let player = Vec2::new(400.0, 0.0);
        step_for(&mut enemy, 1.2, player, &mut rng);
        assert_ne!(enemy.snapshot().state, EnemyState::Attacking);
    }
}
