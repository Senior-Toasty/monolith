use crate::api::core::CameraSnapshot;
use crate::sim::player::Player;

const CAMERA_ZOOM: f64 = 0.4;
const CAMERA_LEAN_WORLD: f64 = 32.0;
const PLAYER_SPEED: f64 = 85.0;
const SHAKE_DECAY: f64 = 10.0;

#[derive(Debug, Clone, Copy)]
pub(crate) struct CameraState {
    pub x: f64,
    pub y: f64,
    pub zoom: f64,
    pub shake_strength: f64,
    pub shake_x: f64,
    pub shake_y: f64,
    rng: u64,
}

impl CameraState {
    pub fn new(x: f64, y: f64) -> Self {
        Self {
            x,
            y,
            zoom: CAMERA_ZOOM,
            shake_strength: 0.0,
            shake_x: 0.0,
            shake_y: 0.0,
            rng: 0x9e37_79b9_7f4a_7c15,
        }
    }

    pub fn add_shake(&mut self, amount: f64) {
        self.shake_strength = self.shake_strength.max(amount);
    }

    pub fn step(&mut self, dt: f64, player: &Player) {
        let lean_x = (player.velocity.x / PLAYER_SPEED).clamp(-1.0, 1.0) * CAMERA_LEAN_WORLD;
        let lean_y = (player.velocity.y / PLAYER_SPEED).clamp(-1.0, 1.0) * CAMERA_LEAN_WORLD;
        self.x = player.position.x + lean_x;
        self.y = player.position.y + lean_y;

        self.shake_strength = (self.shake_strength * (1.0 - SHAKE_DECAY * dt).max(0.0)).max(0.0);
        if self.shake_strength > 0.01 {
            self.shake_x = self.next_random() * self.shake_strength;
            self.shake_y = self.next_random() * self.shake_strength;
        } else {
            self.shake_strength = 0.0;
            self.shake_x = 0.0;
            self.shake_y = 0.0;
        }
    }

    fn next_random(&mut self) -> f64 {
        self.rng = self
            .rng
            .wrapping_mul(6_364_136_223_846_793_005)
            .wrapping_add(1);
        ((self.rng >> 33) as f64 / f64::from(u32::MAX)) * 2.0 - 1.0
    }

    pub fn snapshot(&self) -> CameraSnapshot {
        CameraSnapshot {
            x: self.x,
            y: self.y,
            zoom: self.zoom,
            shake_x: self.shake_x,
            shake_y: self.shake_y,
            shake_strength: self.shake_strength,
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::api::core::InputFrame;

    fn player() -> Player {
        Player::new(0.0, 0.0)
    }

    #[test]
    fn follow_leans_in_the_direction_of_travel() {
        let mut camera = CameraState::new(0.0, 0.0);
        let mut player = player();
        player.velocity.x = 85.0;
        camera.step(1.0 / 60.0, &player);
        assert!((camera.x - 32.0).abs() < 1e-9);
        assert_eq!(camera.y, 0.0);
    }

    #[test]
    fn shake_decays_and_returns_to_zero() {
        let mut camera = CameraState::new(0.0, 0.0);
        let player = player();
        camera.add_shake(9.0);
        camera.step(1.0 / 60.0, &player);
        assert!(camera.shake_strength > 0.0);
        assert!(camera.shake_x.abs() <= 9.0);

        for _ in 0..120 {
            camera.step(1.0 / 60.0, &player);
        }
        assert_eq!(camera.shake_strength, 0.0);
        assert_eq!(camera.shake_x, 0.0);
        assert_eq!(camera.shake_y, 0.0);
    }

    #[test]
    fn unused_input_frame_remains_default_constructible() {
        let input = InputFrame::default();
        assert_eq!(input.move_x, 0.0);
    }
}
