use crate::api::core::RoomDefinition;

pub(crate) const TILE_HALF_WIDTH: f64 = 32.0;
pub(crate) const TILE_HALF_HEIGHT: f64 = 16.0;
// The original floor Area2D is a capsule at y+10, so a point test needs a
// small margin to match its footprint at tile seams and on spawn.
pub(crate) const FLOOR_MARGIN_X: f64 = 6.0;
pub(crate) const FLOOR_MARGIN_Y: f64 = 6.0;

impl RoomDefinition {
    pub fn contains_floor(&self, x: f64, y: f64) -> bool {
        self.tiles.iter().any(|tile| {
            let dx = (x - tile.x).abs() / (TILE_HALF_WIDTH + FLOOR_MARGIN_X);
            let dy = (y - tile.y).abs() / (TILE_HALF_HEIGHT + FLOOR_MARGIN_Y);
            dx + dy <= 1.0
        })
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::api::core::RoomTile;

    #[test]
    fn diamond_floor_contains_center_and_rejects_outside() {
        let room = RoomDefinition {
            name: "test".to_owned(),
            spawn_x: 0.0,
            spawn_y: 0.0,
            tiles: vec![RoomTile { x: 0.0, y: 0.0 }],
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
        };

        assert!(room.contains_floor(0.0, 0.0));
        assert!(room.contains_floor(31.0, 0.0));
        assert!(room.contains_floor(0.0, 15.0));
        assert!(!room.contains_floor(32.0, 16.0));
        assert!(!room.contains_floor(40.0, 0.0));
    }
}
