use crate::api::core::CameraSnapshot;

const CAMERA_ZOOM: f64 = 0.4;
const CAMERA_LEAN_WORLD: f64 = 32.0;
const PLAYER_SPEED: f64 = 85.0;

#[derive(Debug, Clone, Copy)]
pub(crate) struct CameraState {
    pub x: f64,
    pub y: f64,
    pub zoom: f64,
    pub shake_x: f64,
    pub shake_y: f64,
}

impl CameraState {
    pub fn new(x: f64, y: f64) -> Self {
        Self {
            x,
            y,
            zoom: CAMERA_ZOOM,
            shake_x: 0.0,
            shake_y: 0.0,
        }
    }

    pub fn follow(&mut self, player_x: f64, player_y: f64, velocity_x: f64, velocity_y: f64) {
        let lean_x = (velocity_x / PLAYER_SPEED).clamp(-1.0, 1.0) * CAMERA_LEAN_WORLD;
        let lean_y = (velocity_y / PLAYER_SPEED).clamp(-1.0, 1.0) * CAMERA_LEAN_WORLD;
        self.x = player_x + lean_x;
        self.y = player_y + lean_y;
    }

    pub fn snapshot(&self) -> CameraSnapshot {
        CameraSnapshot {
            x: self.x,
            y: self.y,
            zoom: self.zoom,
            shake_x: self.shake_x,
            shake_y: self.shake_y,
        }
    }
}
