use crate::api::core::{EnemyDefinition, EnemySnapshot, EnemyState};
use crate::sim::math::Vec2;

const HIT_FLASH_SECONDS: f64 = 0.2;
const DEATH_FADE_SECONDS: f64 = 0.3;

#[derive(Debug, Clone)]
pub(crate) struct Mumford {
    id: u32,
    position: Vec2,
    health: f64,
    max_health: f64,
    hurt_offset: Vec2,
    hurt_radius: f64,
    hit_flash_seconds: f64,
    death_seconds: f64,
    state: EnemyState,
    animation_time: f64,
}

impl Mumford {
    pub fn new(id: u32, definition: &EnemyDefinition) -> Self {
        Self {
            id,
            position: Vec2::new(definition.x, definition.y),
            health: definition.max_health,
            max_health: definition.max_health,
            hurt_offset: Vec2::new(definition.hurt_offset_x, definition.hurt_offset_y),
            hurt_radius: definition.hurt_radius,
            hit_flash_seconds: 0.0,
            death_seconds: 0.0,
            state: EnemyState::Idle,
            animation_time: 0.0,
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
        self.state != EnemyState::Idle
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
        }
        true
    }

    pub fn step(&mut self, dt: f64) {
        self.animation_time += dt;
        self.hit_flash_seconds = (self.hit_flash_seconds - dt).max(0.0);
        if self.state == EnemyState::Dying {
            self.death_seconds = (self.death_seconds - dt).max(0.0);
            if self.death_seconds <= 0.0 {
                self.state = EnemyState::Dead;
            }
        }
    }

    pub fn snapshot(&self) -> EnemySnapshot {
        EnemySnapshot {
            id: self.id,
            x: self.position.x,
            y: self.position.y,
            health: self.health,
            max_health: self.max_health,
            state: self.state,
            animation_time: self.animation_time,
            hit_flash: self.hit_flash_seconds > 0.0,
            alpha: if self.state == EnemyState::Dying {
                (self.death_seconds / DEATH_FADE_SECONDS).clamp(0.0, 1.0)
            } else if self.state == EnemyState::Dead {
                0.0
            } else {
                1.0
            },
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn mumford() -> Mumford {
        Mumford::new(
            0,
            &EnemyDefinition {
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
            },
        )
    }

    #[test]
    fn damage_uses_the_original_five_health_and_flashes() {
        let mut enemy = mumford();
        assert!(enemy.take_damage(1.5));
        assert_eq!(enemy.snapshot().health, 3.5);
        assert!(enemy.snapshot().hit_flash);
        assert!(enemy.take_damage(2.0));
        assert_eq!(enemy.snapshot().health, 1.5);
        assert!(!enemy.dead());
    }

    #[test]
    fn death_fades_for_three_tenths_of_a_second_then_disappears() {
        let mut enemy = mumford();
        assert!(enemy.take_damage(5.0));
        assert!(enemy.dead());
        assert_eq!(enemy.snapshot().state, EnemyState::Dying);
        assert!(enemy.snapshot().alpha > 0.9);

        for _ in 0..19 {
            enemy.step(1.0 / 60.0);
        }
        assert_eq!(enemy.snapshot().state, EnemyState::Dead);
        assert_eq!(enemy.snapshot().alpha, 0.0);
    }

    #[test]
    fn dying_enemies_cannot_be_hit_again() {
        let mut enemy = mumford();
        enemy.take_damage(5.0);
        assert!(!enemy.take_damage(1.0));
    }
}
