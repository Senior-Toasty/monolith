use crate::error::CoreError;

/// The simulation advances in fixed 60 Hz steps, matching the original game's
/// intended cadence. Rendering may run faster and interpolate between snapshots.
pub const DEFAULT_STEP_HZ: u32 = 60;
pub const DEFAULT_MAX_FRAME_SECONDS: f64 = 0.25;
pub const DEFAULT_MAX_STEPS_PER_ADVANCE: u32 = 15;

const ACCUMULATOR_EPSILON: f64 = 1e-9;

#[derive(Debug, Clone, Copy, PartialEq)]
pub struct TickReport {
    pub steps: u32,
    pub tick: u64,
    pub simulated_seconds: f64,
    pub clamped: bool,
    pub dropped_seconds: f64,
}

#[derive(Debug, Clone, Copy, PartialEq)]
pub struct ClockSnapshot {
    pub tick: u64,
    pub simulated_seconds: f64,
    pub step_seconds: f64,
    pub accumulator_seconds: f64,
    pub dropped_seconds: f64,
}

/// Deterministic fixed-step clock.
///
/// Dart supplies display-frame deltas. The clock accumulates them, runs whole
/// simulation steps, and reports any time it had to drop. Gameplay systems will
/// consume only whole steps; they never see display-refresh timing.
#[derive(Debug, Clone)]
pub struct FixedStepClock {
    step_seconds: f64,
    max_frame_seconds: f64,
    max_steps_per_advance: u32,
    accumulator_seconds: f64,
    tick: u64,
    dropped_seconds: f64,
}

impl FixedStepClock {
    pub fn new(step_hz: u32) -> Result<Self, CoreError> {
        if step_hz == 0 {
            return Err(CoreError::InvalidClockConfiguration);
        }

        Ok(Self {
            step_seconds: 1.0 / f64::from(step_hz),
            max_frame_seconds: DEFAULT_MAX_FRAME_SECONDS,
            max_steps_per_advance: DEFAULT_MAX_STEPS_PER_ADVANCE,
            accumulator_seconds: 0.0,
            tick: 0,
            dropped_seconds: 0.0,
        })
    }

    pub fn advance(&mut self, delta_seconds: f64) -> Result<TickReport, CoreError> {
        self.advance_with(delta_seconds, |_| {})
    }

    /// Advances the clock and invokes `on_step` once per whole simulation step.
    ///
    /// Gameplay uses this instead of `advance` so every entity sees exactly one
    /// fixed step, never a display-frame delta.
    pub fn advance_with<F>(
        &mut self,
        delta_seconds: f64,
        mut on_step: F,
    ) -> Result<TickReport, CoreError>
    where
        F: FnMut(f64),
    {
        if !delta_seconds.is_finite() || delta_seconds < 0.0 {
            return Err(CoreError::InvalidDelta);
        }

        let clamped = delta_seconds > self.max_frame_seconds;
        let accepted_seconds = delta_seconds.min(self.max_frame_seconds);
        let mut dropped_seconds = delta_seconds - accepted_seconds;

        self.accumulator_seconds += accepted_seconds;

        let mut steps = 0;
        while self.accumulator_seconds + ACCUMULATOR_EPSILON >= self.step_seconds
            && steps < self.max_steps_per_advance
        {
            self.accumulator_seconds -= self.step_seconds;
            if self.accumulator_seconds < 0.0 {
                self.accumulator_seconds = 0.0;
            }
            self.tick += 1;
            steps += 1;
            on_step(self.step_seconds);
        }

        if self.accumulator_seconds + ACCUMULATOR_EPSILON >= self.step_seconds {
            dropped_seconds += self.accumulator_seconds;
            self.accumulator_seconds = 0.0;
        }

        self.dropped_seconds += dropped_seconds;

        Ok(TickReport {
            steps,
            tick: self.tick,
            simulated_seconds: self.simulated_seconds(),
            clamped,
            dropped_seconds,
        })
    }

    pub fn reset(&mut self) {
        self.accumulator_seconds = 0.0;
        self.tick = 0;
        self.dropped_seconds = 0.0;
    }

    pub fn snapshot(&self) -> ClockSnapshot {
        ClockSnapshot {
            tick: self.tick,
            simulated_seconds: self.simulated_seconds(),
            step_seconds: self.step_seconds,
            accumulator_seconds: self.accumulator_seconds,
            dropped_seconds: self.dropped_seconds,
        }
    }

    pub fn simulated_seconds(&self) -> f64 {
        self.tick as f64 * self.step_seconds
    }

    pub fn tick(&self) -> u64 {
        self.tick
    }

    pub fn step_seconds(&self) -> f64 {
        self.step_seconds
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn clock() -> FixedStepClock {
        FixedStepClock::new(DEFAULT_STEP_HZ).expect("60 Hz clock")
    }

    #[test]
    fn one_sixtieth_advances_one_tick() {
        let mut clock = clock();
        let report = clock.advance(1.0 / 60.0).expect("valid delta");

        assert_eq!(report.steps, 1);
        assert_eq!(report.tick, 1);
        assert!(!report.clamped);
        assert!(report.dropped_seconds.abs() < 1e-12);
    }

    #[test]
    fn sixty_steps_advance_one_simulated_second() {
        let mut clock = clock();
        for _ in 0..60 {
            clock.advance(1.0 / 60.0).expect("valid delta");
        }

        let snapshot = clock.snapshot();
        assert_eq!(snapshot.tick, 60);
        assert!((snapshot.simulated_seconds - 1.0).abs() < 1e-9);
    }

    #[test]
    fn zero_delta_does_not_advance() {
        let mut clock = clock();
        let report = clock.advance(0.0).expect("zero is valid");

        assert_eq!(report.steps, 0);
        assert_eq!(report.tick, 0);
    }

    #[test]
    fn a_long_frame_is_clamped_and_reports_dropped_time() {
        let mut clock = clock();
        let report = clock.advance(0.5).expect("clamped frame");

        assert!(report.clamped);
        assert_eq!(report.steps, DEFAULT_MAX_STEPS_PER_ADVANCE);
        assert!(report.dropped_seconds >= 0.25);
        assert_eq!(clock.tick(), u64::from(DEFAULT_MAX_STEPS_PER_ADVANCE));
    }

    #[test]
    fn partial_frames_accumulate() {
        let mut clock = clock();
        let report = clock.advance(1.0 / 120.0).expect("half step");
        assert_eq!(report.steps, 0);

        let report = clock.advance(1.0 / 120.0).expect("second half step");
        assert_eq!(report.steps, 1);
        assert_eq!(report.tick, 1);
    }

    #[test]
    fn negative_and_non_finite_deltas_are_rejected() {
        let mut clock = clock();

        assert_eq!(clock.advance(-0.1), Err(CoreError::InvalidDelta));
        assert_eq!(clock.advance(f64::NAN), Err(CoreError::InvalidDelta));
        assert_eq!(clock.advance(f64::INFINITY), Err(CoreError::InvalidDelta));
    }

    #[test]
    fn reset_returns_to_zero_without_changing_configuration() {
        let mut clock = clock();
        clock.advance(1.0 / 60.0).expect("valid delta");
        clock.reset();

        let snapshot = clock.snapshot();
        assert_eq!(snapshot.tick, 0);
        assert_eq!(snapshot.simulated_seconds, 0.0);
        assert_eq!(snapshot.accumulator_seconds, 0.0);
        assert_eq!(snapshot.dropped_seconds, 0.0);
        assert!((snapshot.step_seconds - 1.0 / 60.0).abs() < 1e-12);
    }

    #[test]
    fn zero_hz_is_rejected() {
        assert_eq!(
            FixedStepClock::new(0).expect_err("zero Hz must fail"),
            CoreError::InvalidClockConfiguration
        );
    }

    #[test]
    fn ticks_are_deterministic() {
        let mut first = clock();
        let mut second = clock();

        for _ in 0..600 {
            let a = first.advance(1.0 / 60.0).expect("valid delta");
            let b = second.advance(1.0 / 60.0).expect("valid delta");
            assert_eq!(a, b);
        }

        assert_eq!(first.snapshot(), second.snapshot());
    }
}
