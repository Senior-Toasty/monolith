use crate::api::core::{ShrineDefinition, ShrineInteraction, ShrineSnapshot, ShrineState};
use crate::sim::math::Vec2;

const MAX_PROGRESS: f64 = 2000.0;

#[derive(Debug, Clone)]
pub(crate) struct Shrine {
    id: u32,
    position: Vec2,
    interaction_offset: Vec2,
    interaction_radius: f64,
    progress: f64,
    cleansed: bool,
    cleansing: bool,
    can_cleanse: bool,
    reward_pending: bool,
}

impl Shrine {
    pub fn new(id: u32, definition: &ShrineDefinition, interaction: ShrineInteraction) -> Self {
        Self {
            id,
            position: Vec2::new(definition.x, definition.y),
            interaction_offset: Vec2::new(interaction.offset_x, interaction.offset_y),
            interaction_radius: interaction.radius,
            progress: 0.0,
            cleansed: false,
            cleansing: false,
            can_cleanse: false,
            reward_pending: false,
        }
    }

    pub fn id(&self) -> u32 {
        self.id
    }

    pub fn position(&self) -> Vec2 {
        self.position
    }

    pub fn sword_position(&self) -> Vec2 {
        self.position + Vec2::new(0.0, 10.0)
    }

    pub fn reward_position(&self) -> Vec2 {
        self.position + Vec2::new(0.0, 25.0)
    }

    pub fn progress(&self) -> f64 {
        self.progress
    }

    pub fn is_cleansed(&self) -> bool {
        self.cleansed
    }

    #[cfg(test)]
    pub fn is_cleansing(&self) -> bool {
        self.cleansing
    }

    pub fn can_cleanse(&self) -> bool {
        self.can_cleanse && !self.cleansed && !self.cleansing
    }

    pub fn set_cleansing(&mut self, cleansing: bool) {
        if !self.cleansed {
            self.cleansing = cleansing;
        }
    }

    pub fn update_can_cleanse(&mut self, player_position: Vec2, sword_owned: bool) {
        let player_hurt_center = player_position + Vec2::new(0.0, 10.0);
        let shrine_center = self.position + self.interaction_offset;
        self.can_cleanse = sword_owned
            && !self.cleansed
            && (player_hurt_center - shrine_center).length() <= self.interaction_radius;
    }

    /// Advances cleansing and returns true when the shrine completes this step.
    pub fn step(&mut self, dt: f64, cleanse_power: f64) -> bool {
        if !self.cleansing || self.cleansed {
            return false;
        }
        // The original added cleanse_power once per rendered frame at 60 Hz,
        // plus one unit per second from the shrine timer.
        self.progress += (cleanse_power * 60.0 + 1.0) * dt;
        if self.progress >= MAX_PROGRESS {
            self.progress = MAX_PROGRESS;
            self.cleansed = true;
            self.cleansing = false;
            self.can_cleanse = false;
            self.reward_pending = true;
            true
        } else {
            false
        }
    }

    pub fn take_reward(&mut self) -> bool {
        if self.reward_pending {
            self.reward_pending = false;
            true
        } else {
            false
        }
    }

    pub fn snapshot(&self) -> ShrineSnapshot {
        ShrineSnapshot {
            id: self.id,
            x: self.position.x,
            y: self.position.y,
            progress: self.progress,
            max_progress: MAX_PROGRESS,
            state: if self.cleansed {
                ShrineState::Cleansed
            } else if self.cleansing {
                ShrineState::Cleansing
            } else {
                ShrineState::Idle
            },
            can_cleanse: self.can_cleanse(),
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn shrine() -> Shrine {
        Shrine::new(
            0,
            &ShrineDefinition { x: 0.0, y: 0.0 },
            ShrineInteraction {
                offset_x: 0.0,
                offset_y: 15.0,
                radius: 27.0,
            },
        )
    }

    #[test]
    fn interaction_uses_the_original_area_offset_and_radius() {
        let mut shrine = shrine();
        shrine.update_can_cleanse(Vec2::new(0.0, 5.0), true);
        assert!(shrine.can_cleanse());

        shrine.update_can_cleanse(Vec2::new(0.0, 40.0), true);
        assert!(!shrine.can_cleanse());

        shrine.update_can_cleanse(Vec2::new(0.0, 5.0), false);
        assert!(!shrine.can_cleanse());
    }

    #[test]
    fn cleansing_uses_the_normalized_ninety_one_units_per_second() {
        let mut shrine = shrine();
        shrine.set_cleansing(true);
        for _ in 0..60 {
            shrine.step(1.0 / 60.0, 1.5);
        }
        assert!((shrine.progress() - 91.0).abs() < 1e-9);
    }

    #[test]
    fn completion_marks_cleansed_and_pends_exactly_one_reward() {
        let mut shrine = shrine();
        shrine.set_cleansing(true);
        let mut completed = false;
        for _ in 0..2000 {
            completed |= shrine.step(1.0 / 60.0, 1.5);
        }
        assert!(completed);
        assert!(shrine.is_cleansed());
        assert!(!shrine.is_cleansing());
        assert!(shrine.take_reward());
        assert!(!shrine.take_reward());
        assert_eq!(shrine.snapshot().state, ShrineState::Cleansed);
    }

    #[test]
    fn returning_the_sword_stops_progress_without_erasing_it() {
        let mut shrine = shrine();
        shrine.set_cleansing(true);
        for _ in 0..60 {
            shrine.step(1.0 / 60.0, 1.5);
        }
        let progress = shrine.progress();
        shrine.set_cleansing(false);
        for _ in 0..60 {
            shrine.step(1.0 / 60.0, 1.5);
        }
        assert_eq!(shrine.progress(), progress);
    }
}
