use crate::api::core::{BeamStartSnapshot, SpearSnapshot, SpearState};
use crate::sim::math::Vec2;

pub(crate) const SPEAR_TRAVEL_SECONDS: f64 = 1.0;
pub(crate) const SPEAR_DAMAGE_SECONDS: f64 = 6.0 / 16.0;
pub(crate) const SPEAR_FADE_DELAY_SECONDS: f64 = 3.0;
pub(crate) const SPEAR_FADE_SECONDS: f64 = 0.2;
const SPEAR_DAMAGE_RADIUS: f64 = 2.98;
const PLAYER_HURT_OFFSET: Vec2 = Vec2::new(0.0, 2.0);
const PLAYER_HURT_RADIUS: f64 = 5.0;
const BEAM_START_SECONDS: f64 = 8.0 / 16.0;

#[derive(Debug, Clone)]
pub(crate) struct BeamStart {
    id: u32,
    position: Vec2,
    animation_time: f64,
}

impl BeamStart {
    pub fn new(id: u32, x: f64, y: f64) -> Self {
        Self {
            id,
            position: Vec2::new(x, y),
            animation_time: 0.0,
        }
    }

    pub fn step(&mut self, dt: f64) {
        self.animation_time += dt;
    }

    pub fn active(&self) -> bool {
        self.animation_time < BEAM_START_SECONDS
    }

    pub fn snapshot(&self) -> BeamStartSnapshot {
        BeamStartSnapshot {
            id: self.id,
            x: self.position.x,
            y: self.position.y,
            animation_time: self.animation_time,
            alpha: 1.0,
        }
    }
}

#[derive(Debug, Clone)]
pub(crate) struct Spear {
    id: u32,
    position: Vec2,
    state: SpearState,
    travel_time: f64,
    animation_time: f64,
    fade_delay: f64,
    alpha: f64,
    landed_variant: u32,
    resolved: bool,
}

impl Spear {
    pub fn new(id: u32, x: f64, y: f64, landed_variant: u32) -> Self {
        Self {
            id,
            position: Vec2::new(x, y),
            state: SpearState::Falling,
            travel_time: 0.0,
            animation_time: 0.0,
            fade_delay: 0.0,
            alpha: 1.0,
            landed_variant: landed_variant.clamp(1, 4),
            resolved: false,
        }
    }

    pub fn step(&mut self, dt: f64) {
        self.animation_time += dt;
        match self.state {
            SpearState::Falling => {
                self.travel_time += dt;
                if self.travel_time >= SPEAR_TRAVEL_SECONDS {
                    self.state = SpearState::Landed;
                    self.animation_time = 0.0;
                }
            }
            SpearState::Landed => {
                if self.animation_time >= SPEAR_DAMAGE_SECONDS {
                    self.state = SpearState::Fading;
                    self.fade_delay = SPEAR_FADE_DELAY_SECONDS;
                }
            }
            SpearState::Fading => {
                if self.fade_delay > 0.0 {
                    self.fade_delay = (self.fade_delay - dt).max(0.0);
                } else {
                    self.alpha = (self.alpha - dt / SPEAR_FADE_SECONDS).max(0.0);
                }
            }
        }
    }

    /// Applies one spear hit when the player hurt circle overlaps the landed
    /// spear. The original Area2D fires once, so a miss during invulnerability
    /// still resolves the spear.
    pub fn try_hit(&mut self, player_position: Vec2, can_be_hurt: bool) -> bool {
        if self.state != SpearState::Landed || self.resolved {
            return false;
        }
        let damage_center = self.position + Vec2::new(-1.0, 8.0);
        let distance = ((player_position + PLAYER_HURT_OFFSET) - damage_center).length();
        if distance > SPEAR_DAMAGE_RADIUS + PLAYER_HURT_RADIUS {
            return false;
        }
        self.resolved = true;
        can_be_hurt
    }

    pub fn active(&self) -> bool {
        self.alpha > 0.0 || self.state != SpearState::Fading
    }

    pub fn snapshot(&self) -> SpearSnapshot {
        let (travel_y, shadow_y, shadow_alpha, shadow_scale) = match self.state {
            SpearState::Falling => {
                let progress = (self.travel_time / SPEAR_TRAVEL_SECONDS).clamp(0.0, 1.0);
                (
                    self.position.y - 2000.0 + 2003.0 * progress,
                    self.position.y + 3.0 - 10.0 + 10.0 * progress,
                    (self.travel_time / 0.5).clamp(0.0, 1.0),
                    2.0 - progress,
                )
            }
            _ => (self.position.y + 3.0, self.position.y + 3.0, 0.0, 1.0),
        };
        let alpha = match self.state {
            SpearState::Falling => (self.travel_time / 0.8).clamp(0.0, 1.0),
            _ => self.alpha,
        };
        SpearSnapshot {
            id: self.id,
            x: self.position.x,
            y: self.position.y,
            state: self.state,
            travel_time: self.travel_time,
            travel_y,
            shadow_y,
            shadow_alpha,
            shadow_scale,
            animation_time: self.animation_time,
            landed_variant: self.landed_variant,
            alpha,
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn beam_start_lives_for_half_a_second() {
        let mut beam = BeamStart::new(0, 10.0, 20.0);
        assert!(beam.active());
        for _ in 0..31 {
            beam.step(1.0 / 60.0);
        }
        assert!(!beam.active());
        assert_eq!(beam.snapshot().x, 10.0);
    }

    #[test]
    fn spear_falls_lands_hits_once_and_fades() {
        let mut spear = Spear::new(0, 0.0, 0.0, 2);
        let player = Vec2::new(0.0, 0.0);
        for _ in 0..60 {
            spear.step(1.0 / 60.0);
        }
        assert_eq!(spear.snapshot().state, SpearState::Landed);
        assert!(spear.snapshot().alpha > 0.99);
        assert!(spear.try_hit(player, true));
        assert!(!spear.try_hit(player, true));
        for _ in 0..23 {
            spear.step(1.0 / 60.0);
        }
        assert_eq!(spear.snapshot().state, SpearState::Fading);
        assert_eq!(spear.snapshot().landed_variant, 2);
        for _ in 0..250 {
            spear.step(1.0 / 60.0);
        }
        assert!(!spear.active());
    }

    #[test]
    fn invulnerable_player_resolves_the_spear_without_damage() {
        let mut spear = Spear::new(0, 0.0, 0.0, 1);
        for _ in 0..60 {
            spear.step(1.0 / 60.0);
        }
        assert!(!spear.try_hit(Vec2::new(0.0, 0.0), false));
        assert!(!spear.try_hit(Vec2::new(0.0, 0.0), true));
    }

    #[test]
    fn spear_misses_when_the_player_has_moved_away() {
        let mut spear = Spear::new(0, 0.0, 0.0, 1);
        for _ in 0..60 {
            spear.step(1.0 / 60.0);
        }
        assert!(!spear.try_hit(Vec2::new(40.0, 0.0), true));
        assert!(spear.try_hit(Vec2::new(0.0, 0.0), true));
    }
}
