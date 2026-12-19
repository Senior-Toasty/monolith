use crate::api::core::CoinSnapshot;
use crate::sim::math::Vec2;

const COIN_SPEED: f64 = 120.0;
const PICKUP_RADIUS: f64 = 8.0;
const FADE_SECONDS: f64 = 0.3;

#[derive(Debug, Clone)]
pub(crate) struct Coin {
    id: u32,
    position: Vec2,
    collected: bool,
    fade_seconds: f64,
    bob_time: f64,
}

impl Coin {
    pub fn new(id: u32, x: f64, y: f64) -> Self {
        Self {
            id,
            position: Vec2::new(x, y),
            collected: false,
            fade_seconds: FADE_SECONDS,
            bob_time: 0.0,
        }
    }

    pub fn active(&self) -> bool {
        !self.collected || self.fade_seconds > 0.0
    }

    /// Moves toward the player and returns true on the frame it is collected.
    pub fn step(&mut self, dt: f64, player_position: Vec2) -> bool {
        self.bob_time += dt;
        if self.collected {
            self.fade_seconds = (self.fade_seconds - dt).max(0.0);
            return false;
        }

        let target = player_position + Vec2::new(0.0, 10.0);
        let delta = target - self.position;
        if delta.length() > f64::EPSILON {
            self.position = self.position + delta.normalized() * (COIN_SPEED * dt);
        }
        if delta.length() <= PICKUP_RADIUS {
            self.collected = true;
            self.fade_seconds = FADE_SECONDS;
            return true;
        }
        false
    }

    pub fn snapshot(&self) -> CoinSnapshot {
        CoinSnapshot {
            id: self.id,
            x: self.position.x,
            y: self.position.y,
            collected: self.collected,
            alpha: if self.collected {
                (self.fade_seconds / FADE_SECONDS).clamp(0.0, 1.0)
            } else {
                1.0
            },
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn coin_homes_at_120_pixels_per_second_and_is_collected_once() {
        let mut coin = Coin::new(0, 100.0, 0.0);
        let player = Vec2::new(0.0, 0.0);

        let mut picked = false;
        for _ in 0..120 {
            picked |= coin.step(1.0 / 60.0, player);
        }
        assert!(picked);
        assert!(coin.snapshot().collected);
        assert!(!coin.step(1.0 / 60.0, player));
    }

    #[test]
    fn collected_coin_fades_and_is_removed_without_a_sound_wait() {
        let mut coin = Coin::new(0, 0.0, 0.0);
        let mut picked = false;
        for _ in 0..2 {
            picked |= coin.step(1.0 / 60.0, Vec2::new(0.0, 0.0));
        }
        assert!(picked);
        for _ in 0..19 {
            coin.step(1.0 / 60.0, Vec2::new(0.0, 0.0));
        }
        assert!(!coin.active());
    }
}
