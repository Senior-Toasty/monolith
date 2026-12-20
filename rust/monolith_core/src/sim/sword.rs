use crate::api::core::{InputFrame, SlashSnapshot, SwordAnimation, SwordSnapshot, SwordState};
use crate::sim::collision::circle_intersects_polygon;
use crate::sim::enemy::Mumford;
use crate::sim::math::Vec2;
use crate::sim::player::Player;
use crate::sim::shrine::Shrine;

const ATTACK_DURATIONS: [f64; 3] = [0.30, 0.40, 0.60];
const ATTACK_LUNGE_SPEEDS: [f64; 3] = [50.0, 60.0, 100.0];
const SLASH_DURATIONS: [f64; 3] = [6.0 / 16.0, 7.0 / 16.0, 7.0 / 16.0];
const CLEANSE_FLIGHT_SECONDS: f64 = 1.0;
const PI: f64 = std::f64::consts::PI;

const SLASH_0: &[(f64, f64)] = &[
    (-11.0, -23.0),
    (15.0, -20.0),
    (27.0, -8.0),
    (20.0, 13.0),
    (7.0, 20.0),
    (-21.0, 20.0),
    (-19.0, 11.0),
    (-19.0, 8.0),
    (-20.0, 2.0),
    (-21.0, -9.0),
    (-26.0, -21.0),
];
const SLASH_1: &[(f64, f64)] = &[
    (-24.0, -6.0),
    (-25.0, -27.0),
    (-4.0, -28.0),
    (10.0, -27.0),
    (17.0, -14.0),
    (16.0, 2.0),
    (9.0, 13.0),
    (-27.0, 17.0),
];
const SLASH_2: &[(f64, f64)] = &[
    (-18.0, -15.0),
    (-16.0, -5.0),
    (-20.0, 4.0),
    (82.0, -2.0),
    (82.0, -7.0),
];

#[derive(Debug, Clone)]
pub(crate) struct Slash {
    variant: u32,
    position: Vec2,
    rotation: f64,
    animation_time: f64,
    duration: f64,
    damage: f64,
    hit_enemies: Vec<u32>,
    active: bool,
}

impl Slash {
    pub fn new(variant: u32, position: Vec2, rotation: f64, damage: f64) -> Self {
        Self {
            variant,
            position,
            rotation,
            animation_time: 0.0,
            duration: SLASH_DURATIONS[variant as usize],
            damage,
            hit_enemies: Vec::new(),
            active: true,
        }
    }

    pub fn variant(&self) -> u32 {
        self.variant
    }

    pub fn active(&self) -> bool {
        self.active
    }

    pub fn step(&mut self, dt: f64) {
        self.animation_time += dt;
        self.active = self.animation_time < self.duration;
    }

    pub fn try_hit(&mut self, enemy: &mut Mumford) -> bool {
        if !self.active || self.hit_enemies.contains(&enemy.id()) || enemy.dead() {
            return false;
        }
        let hurt = enemy.hurt_center();
        let local = (hurt - self.position).rotate(-self.rotation);
        if circle_intersects_polygon(local, enemy.hurt_radius(), polygon(self.variant)) {
            self.hit_enemies.push(enemy.id());
            enemy.take_damage(self.damage);
            true
        } else {
            false
        }
    }

    pub fn snapshot(&self) -> SlashSnapshot {
        SlashSnapshot {
            active: self.active,
            variant: self.variant,
            x: self.position.x,
            y: self.position.y,
            rotation: self.rotation,
            animation_time: self.animation_time,
        }
    }
}

fn polygon(variant: u32) -> &'static [(f64, f64)] {
    match variant {
        0 => SLASH_0,
        1 => SLASH_1,
        _ => SLASH_2,
    }
}

#[derive(Debug, Clone)]
pub(crate) struct Sword {
    owned: bool,
    state: SwordState,
    position: Vec2,
    rotation: f64,
    animation: SwordAnimation,
    animation_time: f64,
    attack_iteration: i32,
    currently_attacking: bool,
    queue_attack: bool,
    attack_timer: f64,
    attack_timeout_timer: f64,
    aim_angle: f64,
    resting_x: f64,
    bob_time: f64,
    cleanse_target: Option<u32>,
    cleanse_phase: u8,
    cleanse_timer: f64,
    cleanse_progress: f64,
    shake: f64,
    damage_power: f64,
}

impl Sword {
    pub fn unarmed(x: f64, y: f64) -> Self {
        Self {
            owned: false,
            state: SwordState::Unarmed,
            position: Vec2::new(x, y),
            rotation: 0.0,
            animation: SwordAnimation::Idle,
            animation_time: 0.0,
            attack_iteration: -1,
            currently_attacking: false,
            queue_attack: false,
            attack_timer: 0.0,
            attack_timeout_timer: 0.0,
            aim_angle: 0.0,
            resting_x: 10.0,
            bob_time: 0.0,
            cleanse_target: None,
            cleanse_phase: 0,
            cleanse_timer: 0.0,
            cleanse_progress: 0.0,
            shake: 0.0,
            damage_power: 1.0,
        }
    }

    pub fn owned(&self) -> bool {
        self.owned
    }

    pub fn set_damage_power(&mut self, damage_power: f64) {
        self.damage_power = damage_power.max(0.0);
    }

    pub fn place_at(&mut self, x: f64, y: f64) {
        self.position = Vec2::new(x, y);
        self.animation_time = 0.0;
        self.attack_iteration = -1;
        self.currently_attacking = false;
        self.queue_attack = false;
        if self.owned {
            self.state = SwordState::Idle;
            self.animation = SwordAnimation::Idle;
        }
    }

    pub fn pickup(&mut self, x: f64, y: f64) {
        self.owned = true;
        self.state = SwordState::Idle;
        self.position = Vec2::new(x, y);
        self.rotation = 0.0;
        self.animation = SwordAnimation::Idle;
        self.animation_time = 0.0;
        self.attack_iteration = -1;
        self.bob_time = 0.0;
        self.resting_x = 10.0;
    }

    pub fn handle_input(
        &mut self,
        input: InputFrame,
        player: &mut Player,
        shrines: &mut [Shrine],
    ) -> Option<Slash> {
        if !self.owned {
            return None;
        }

        if input.return_sword_pressed && self.state == SwordState::Cleansing {
            self.return_sword(shrines);
            return None;
        }

        if input.cleanse_pressed
            && self.state == SwordState::Idle
            && player.can_cleanse
            && !player.dashing
            && !player.falling
        {
            if let Some(target) = player.cleanse_target {
                self.start_cleanse(target);
            }
            return None;
        }

        if input.attack_pressed && !player.dashing && !player.falling {
            if self.state == SwordState::Attacking {
                self.queue_attack = true;
            } else if self.state == SwordState::Idle {
                return self.start_attack(input.aim_x, input.aim_y, player, self.damage_power);
            }
        }
        None
    }

    pub fn step(
        &mut self,
        dt: f64,
        input: InputFrame,
        player: &mut Player,
        shrines: &mut [Shrine],
    ) -> Option<Slash> {
        self.animation_time += dt;

        match self.state {
            SwordState::Unarmed => None,
            SwordState::Idle => {
                self.update_idle(dt, input, player);
                None
            }
            SwordState::Attacking => {
                player.swinging = true;
                self.update_attack_placement(player);
                self.attack_timer -= dt;
                if self.attack_timer <= 0.0 && self.currently_attacking {
                    self.currently_attacking = false;
                    if input.attack_held {
                        self.queue_attack = false;
                        return self.start_attack_from_state(
                            input.aim_x,
                            input.aim_y,
                            player,
                            self.damage_power,
                        );
                    }
                }
                self.attack_timeout_timer -= dt;
                if self.attack_timeout_timer <= 0.0 {
                    self.enter_idle(player);
                }
                None
            }
            SwordState::Cleansing => {
                player.swinging = false;
                self.queue_attack = false;
                self.attack_iteration = -1;
                self.update_cleanse(dt, shrines);
                None
            }
        }
    }

    fn start_attack(
        &mut self,
        aim_x: f64,
        aim_y: f64,
        player: &mut Player,
        damage_power: f64,
    ) -> Option<Slash> {
        self.attack_iteration = -1;
        self.start_attack_from_state(aim_x, aim_y, player, damage_power)
    }

    fn start_attack_from_state(
        &mut self,
        aim_x: f64,
        aim_y: f64,
        player: &mut Player,
        damage_power: f64,
    ) -> Option<Slash> {
        let variant = if self.attack_iteration < 2 {
            self.attack_iteration + 1
        } else {
            0
        };
        self.attack_iteration = variant;
        let aim = Vec2::new(aim_x, aim_y);
        let angle = if aim.length() > 0.01 {
            aim.y.atan2(aim.x)
        } else if player.facing < 0.0 {
            PI
        } else {
            0.0
        };
        self.aim_angle = angle;
        self.state = SwordState::Attacking;
        self.currently_attacking = true;
        self.attack_timer = ATTACK_DURATIONS[variant as usize];
        self.attack_timeout_timer = ATTACK_DURATIONS[variant as usize] + 0.05;
        self.animation = match variant {
            0 => SwordAnimation::Attack0,
            1 => SwordAnimation::Attack1,
            _ => SwordAnimation::Attack2,
        };
        self.animation_time = 0.0;
        let direction = Vec2::new(angle.cos(), angle.sin());
        player.start_swing(direction, ATTACK_LUNGE_SPEEDS[variant as usize]);
        let damage = match variant {
            0 => 1.0,
            1 => 1.5 * damage_power,
            _ => 2.0,
        };
        Some(Slash::new(
            variant as u32,
            player.position + Vec2::new(26.0, 0.0).rotate(angle),
            angle,
            damage,
        ))
    }

    fn update_idle(&mut self, dt: f64, input: InputFrame, player: &mut Player) {
        if input.move_x > 0.0 {
            self.resting_x = -10.0;
        } else if input.move_x < 0.0 {
            self.resting_x = 10.0;
        }
        self.bob_time += dt;
        let bob = sword_bob(self.bob_time);
        let target = player.position + Vec2::new(self.resting_x, -6.0 + bob);
        self.position = lerp_vec(self.position, target, 0.05);
        let target_rotation = if input.move_x > 0.0 {
            -20.0_f64.to_radians()
        } else if input.move_x < 0.0 {
            20.0_f64.to_radians()
        } else {
            0.0
        };
        self.rotation = lerp(self.rotation, target_rotation, 0.02);
        self.animation = SwordAnimation::Idle;
        player.swinging = false;
    }

    fn update_attack_placement(&mut self, player: &Player) {
        let offset = match self.attack_iteration {
            0 => Vec2::new(6.0, -15.0),
            1 => Vec2::new(6.0, 12.0),
            _ => Vec2::new(28.0, 0.0),
        };
        let target = player.position + offset.rotate(self.aim_angle);
        self.position = lerp_vec(self.position, target, 0.4);
        let rotation_offset = match self.attack_iteration {
            0 => -45.0_f64.to_radians(),
            1 => 95.0_f64.to_radians(),
            _ => 90.0_f64.to_radians(),
        };
        self.rotation = lerp(self.rotation, self.aim_angle + rotation_offset, 0.4);
    }

    fn start_cleanse(&mut self, target: u32) {
        self.state = SwordState::Cleansing;
        self.cleanse_target = Some(target);
        self.cleanse_phase = 0;
        self.cleanse_timer = 0.0;
        self.cleanse_progress = 0.0;
        self.animation = SwordAnimation::Idle;
        self.animation_time = 0.0;
        self.queue_attack = false;
        self.attack_iteration = -1;
    }

    fn update_cleanse(&mut self, dt: f64, shrines: &mut [Shrine]) {
        let Some(target) = self.cleanse_target else {
            self.state = SwordState::Idle;
            return;
        };
        let Some(shrine) = shrines.get_mut(target as usize) else {
            self.state = SwordState::Idle;
            return;
        };
        if shrine.is_cleansed() {
            self.cleanse_progress = shrine.progress();
            shrine.set_cleansing(false);
            self.state = SwordState::Idle;
            return;
        }

        if self.cleanse_phase == 0 {
            let target_position = shrine.sword_position() - Vec2::new(0.0, 30.0);
            self.position = lerp_vec(self.position, target_position, 0.05);
            self.rotation = lerp(self.rotation, 1260.0_f64.to_radians(), 0.1);
            self.cleanse_timer += dt;
            if self.cleanse_timer >= CLEANSE_FLIGHT_SECONDS {
                self.cleanse_phase = 1;
                self.animation = SwordAnimation::Cleanse;
                self.animation_time = 0.0;
                self.shake = 10.0;
                shrine.set_cleansing(true);
            }
        } else {
            self.position = lerp_vec(self.position, shrine.sword_position(), 0.5);
            self.rotation = lerp(self.rotation, 1080.0_f64.to_radians(), 1.0);
            self.animation = SwordAnimation::Cleanse;
            shrine.set_cleansing(true);
            self.cleanse_progress = shrine.progress();
        }
    }

    fn return_sword(&mut self, shrines: &mut [Shrine]) {
        if let Some(target) = self.cleanse_target {
            if let Some(shrine) = shrines.get_mut(target as usize) {
                shrine.set_cleansing(false);
            }
        }
        self.state = SwordState::Idle;
        self.cleanse_target = None;
        self.cleanse_phase = 0;
        self.cleanse_progress = 0.0;
    }

    fn enter_idle(&mut self, player: &mut Player) {
        self.state = SwordState::Idle;
        self.currently_attacking = false;
        self.queue_attack = false;
        self.attack_iteration = -1;
        self.animation = SwordAnimation::Idle;
        player.swinging = false;
    }

    pub fn take_shake(&mut self) -> f64 {
        std::mem::take(&mut self.shake)
    }

    pub fn snapshot(&self) -> SwordSnapshot {
        SwordSnapshot {
            owned: self.owned,
            state: self.state,
            x: self.position.x,
            y: self.position.y,
            rotation: self.rotation,
            animation: self.animation,
            animation_time: self.animation_time,
            combo_index: self.attack_iteration,
            currently_attacking: self.currently_attacking,
            queue_attack: self.queue_attack,
            cleansing: self.state == SwordState::Cleansing,
            cleanse_effect: self.state == SwordState::Cleansing && self.cleanse_phase == 1,
            cleanse_progress: self.cleanse_progress,
            cleanse_max: 2000.0,
        }
    }
}

fn sword_bob(time: f64) -> f64 {
    let phase = time % 2.6;
    if phase < 0.6 {
        0.0
    } else if phase < 1.4 {
        -3.0 * (phase - 0.6) / 0.8
    } else if phase < 1.8 {
        -3.0
    } else {
        -3.0 + 3.0 * (phase - 1.8) / 0.8
    }
}

fn lerp(from: f64, to: f64, alpha: f64) -> f64 {
    from + (to - from) * alpha
}

fn lerp_vec(from: Vec2, to: Vec2, alpha: f64) -> Vec2 {
    Vec2::new(lerp(from.x, to.x, alpha), lerp(from.y, to.y, alpha))
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::api::core::{ShrineDefinition, ShrineInteraction};

    fn player() -> Player {
        Player::new(0.0, 0.0)
    }

    fn shrine() -> Shrine {
        Shrine::new(
            0,
            &ShrineDefinition { x: 10.0, y: 0.0 },
            ShrineInteraction {
                offset_x: 0.0,
                offset_y: 15.0,
                radius: 27.0,
            },
        )
    }

    fn input(aim_x: f64, aim_y: f64) -> InputFrame {
        InputFrame {
            move_x: 0.0,
            move_y: 0.0,
            dash_pressed: false,
            aim_x,
            aim_y,
            attack_pressed: false,
            attack_held: false,
            cleanse_pressed: false,
            return_sword_pressed: false,
        }
    }

    #[test]
    fn pickup_enables_idle_follow() {
        let mut sword = Sword::unarmed(0.0, 0.0);
        let mut player = player();
        assert!(!sword.owned());
        sword.pickup(5.0, 5.0);
        assert!(sword.owned());

        let mut input = input(0.0, 0.0);
        input.move_x = 1.0;
        for _ in 0..60 {
            sword.step(1.0 / 60.0, input, &mut player, &mut []);
        }
        let snapshot = sword.snapshot();
        assert_eq!(snapshot.state, SwordState::Idle);
        assert!(snapshot.x < 10.0);
        assert!(snapshot.y < 5.0);
    }

    #[test]
    fn combo_advances_through_all_three_variants_and_resets() {
        let mut sword = Sword::unarmed(0.0, 0.0);
        sword.pickup(0.0, 0.0);
        let mut player = player();
        let mut attack = input(1.0, 0.0);
        attack.attack_pressed = true;
        attack.attack_held = true;

        let slash0 = sword
            .handle_input(attack, &mut player, &mut [])
            .expect("first attack spawns slash");
        assert_eq!(slash0.variant(), 0);
        assert_eq!(sword.snapshot().combo_index, 0);

        let mut slash1 = None;
        for _ in 0..25 {
            if let Some(slash) = sword.step(1.0 / 60.0, attack, &mut player, &mut []) {
                slash1 = Some(slash);
            }
        }
        assert_eq!(slash1.expect("queued second attack").variant(), 1);

        let mut slash2 = None;
        for _ in 0..30 {
            if let Some(slash) = sword.step(1.0 / 60.0, attack, &mut player, &mut []) {
                slash2 = Some(slash);
            }
        }
        assert_eq!(slash2.expect("queued third attack").variant(), 2);
        attack.attack_held = false;

        for _ in 0..40 {
            sword.step(1.0 / 60.0, attack, &mut player, &mut []);
        }
        assert_eq!(sword.snapshot().state, SwordState::Idle);
        assert_eq!(sword.snapshot().combo_index, -1);
    }

    #[test]
    fn attack_is_blocked_while_dashing_or_falling() {
        let mut sword = Sword::unarmed(0.0, 0.0);
        sword.pickup(0.0, 0.0);
        let mut player = player();
        let mut attack = input(1.0, 0.0);
        attack.attack_pressed = true;

        player.dashing = true;
        assert!(sword.handle_input(attack, &mut player, &mut []).is_none());
        player.dashing = false;
        player.falling = true;
        assert!(sword.handle_input(attack, &mut player, &mut []).is_none());
    }

    #[test]
    fn cleanse_starts_flight_then_plunge_and_progress() {
        let mut sword = Sword::unarmed(0.0, 0.0);
        sword.pickup(0.0, 0.0);
        let mut player = player();
        player.can_cleanse = true;
        player.cleanse_target = Some(0);
        let mut shrines = [shrine()];
        let mut cleanse = input(0.0, 0.0);
        cleanse.cleanse_pressed = true;

        assert!(sword
            .handle_input(cleanse, &mut player, &mut shrines)
            .is_none());
        assert!(sword.snapshot().cleansing);
        for _ in 0..61 {
            sword.step(1.0 / 60.0, cleanse, &mut player, &mut shrines);
        }
        assert!(shrines[0].is_cleansing());
        assert_eq!(sword.snapshot().animation, SwordAnimation::Cleanse);
    }
}
