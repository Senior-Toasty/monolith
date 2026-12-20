use crate::api::core::{RoomTile, WaveDefinition, WaveSnapshot};
use crate::sim::rng::Rng;

const BASE_SPAWN_AMOUNT: u32 = 2;
const MAX_ITERATIONS: u32 = 6;
const SPAWN_INTERVAL_SECONDS: f64 = 16.0;

#[derive(Debug, Clone)]
pub(crate) struct WaveSpawner {
    enabled: bool,
    max_enemies: u32,
    base_spawn_amount: u32,
    max_iterations: u32,
    interval_seconds: f64,
    spawn_positions: Vec<RoomTile>,
    iterations: u32,
    seconds_until_spawn: f64,
}

impl WaveSpawner {
    pub fn new(definition: &WaveDefinition) -> Self {
        Self {
            enabled: definition.enabled,
            max_enemies: definition.max_enemies,
            base_spawn_amount: definition.base_spawn_amount.max(1),
            max_iterations: definition.max_iterations.max(1),
            interval_seconds: definition.interval_seconds.max(0.001),
            spawn_positions: definition.spawn_positions.clone(),
            iterations: 0,
            seconds_until_spawn: definition.interval_seconds.max(0.001),
        }
    }

    pub fn disabled() -> Self {
        Self {
            enabled: false,
            max_enemies: 0,
            base_spawn_amount: BASE_SPAWN_AMOUNT,
            max_iterations: MAX_ITERATIONS,
            interval_seconds: SPAWN_INTERVAL_SECONDS,
            spawn_positions: Vec::new(),
            iterations: 0,
            seconds_until_spawn: SPAWN_INTERVAL_SECONDS,
        }
    }

    pub fn start(&mut self, active_enemies: u32, rng: &mut Rng) -> Vec<RoomTile> {
        self.seconds_until_spawn = self.interval_seconds;
        self.spawn_wave(active_enemies, rng)
    }

    pub fn step(&mut self, dt: f64, active_enemies: u32, rng: &mut Rng) -> Vec<RoomTile> {
        if !self.enabled || self.spawn_positions.is_empty() {
            return Vec::new();
        }
        self.seconds_until_spawn = (self.seconds_until_spawn - dt).max(0.0);
        if self.seconds_until_spawn > 0.0 {
            return Vec::new();
        }
        self.seconds_until_spawn = self.interval_seconds;
        self.spawn_wave(active_enemies, rng)
    }

    fn spawn_wave(&mut self, active_enemies: u32, rng: &mut Rng) -> Vec<RoomTile> {
        if !self.enabled || self.spawn_positions.is_empty() {
            return Vec::new();
        }
        if active_enemies >= self.max_enemies {
            // The original returns before incrementing iterations at the cap.
            return Vec::new();
        }

        let mut positions = self.spawn_positions.clone();
        shuffle(&mut positions, rng);
        let requested = self.base_spawn_amount.saturating_add(self.iterations);
        let mut spawned = Vec::new();
        let mut index = 0usize;
        for _ in 0..requested {
            if active_enemies + spawned.len() as u32 >= self.max_enemies {
                break;
            }
            spawned.push(positions[index]);
            index += 1;
            if index >= positions.len() {
                index = 0;
            }
        }
        if self.iterations < self.max_iterations {
            self.iterations += 1;
        }
        spawned
    }

    pub fn snapshot(&self, active_enemies: u32) -> WaveSnapshot {
        WaveSnapshot {
            enabled: self.enabled,
            active_enemies,
            max_enemies: self.max_enemies,
            iterations: self.iterations,
            seconds_until_spawn: if self.enabled {
                self.seconds_until_spawn
            } else {
                0.0
            },
        }
    }

    #[cfg(test)]
    pub fn iterations(&self) -> u32 {
        self.iterations
    }
}

fn shuffle(positions: &mut [RoomTile], rng: &mut Rng) {
    for index in (1..positions.len()).rev() {
        let swap = (rng.next_f64() * (index as f64 + 1.0)).floor() as usize;
        positions.swap(index, swap.min(index));
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn definition(max_enemies: u32) -> WaveDefinition {
        WaveDefinition {
            enabled: true,
            max_enemies,
            base_spawn_amount: BASE_SPAWN_AMOUNT,
            max_iterations: MAX_ITERATIONS,
            interval_seconds: SPAWN_INTERVAL_SECONDS,
            spawn_positions: (0..10)
                .map(|index| RoomTile {
                    x: f64::from(index) * 10.0,
                    y: 0.0,
                })
                .collect(),
        }
    }

    #[test]
    fn the_first_wave_spawns_two_and_then_grows_with_iterations() {
        let mut rng = Rng::new(3);
        let mut wave = WaveSpawner::new(&definition(25));

        assert_eq!(wave.start(0, &mut rng).len(), 2);
        assert_eq!(wave.iterations(), 1);
        assert_eq!(wave.step(15.9, 2, &mut rng).len(), 0);
        assert_eq!(wave.step(0.1, 2, &mut rng).len(), 3);
        assert_eq!(wave.iterations(), 2);
    }

    #[test]
    fn the_enemy_cap_limits_spawns_and_does_not_advance_difficulty() {
        let mut rng = Rng::new(4);
        let mut wave = WaveSpawner::new(&definition(2));

        assert_eq!(wave.start(0, &mut rng).len(), 2);
        assert_eq!(wave.iterations(), 1);
        assert_eq!(wave.step(16.0, 2, &mut rng).len(), 0);
        assert_eq!(wave.iterations(), 1);
        assert_eq!(wave.step(16.0, 0, &mut rng).len(), 2);
        assert_eq!(wave.iterations(), 2);
    }

    #[test]
    fn spawn_selection_is_deterministic_for_a_seed() {
        let mut first = Rng::new(9);
        let mut second = Rng::new(9);
        let mut wave_a = WaveSpawner::new(&definition(25));
        let mut wave_b = WaveSpawner::new(&definition(25));

        assert_eq!(wave_a.start(0, &mut first), wave_b.start(0, &mut second));
    }

    #[test]
    fn a_disabled_spawner_never_spawns() {
        let mut rng = Rng::new(5);
        let mut wave = WaveSpawner::disabled();
        assert!(wave.start(0, &mut rng).is_empty());
        assert!(wave.step(60.0, 0, &mut rng).is_empty());
        assert!(!wave.snapshot(0).enabled);
    }
}
