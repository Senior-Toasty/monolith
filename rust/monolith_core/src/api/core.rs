use crate::error::CoreError;
use crate::sim::clock::{ClockSnapshot, FixedStepClock, TickReport, DEFAULT_STEP_HZ};

pub const API_VERSION: u32 = 1;
pub const CORE_NAME: &str = "monolith_core";
pub const MAX_SELF_TEST_ITERATIONS: u32 = 100_000;

#[derive(Debug, Clone)]
pub struct CoreInfo {
    pub name: String,
    pub version: String,
    pub api_version: u32,
    pub fixed_step_hz: u32,
    pub target: String,
    pub build_profile: String,
}

#[derive(Debug, Clone)]
pub struct CoreHealth {
    pub healthy: bool,
    pub api_version: u32,
    pub tick: u64,
    pub simulated_seconds: f64,
    pub step_seconds: f64,
    pub dropped_seconds: f64,
}

#[derive(Debug, Clone)]
pub struct CoreSnapshot {
    pub api_version: u32,
    pub seed: u64,
    pub clock: ClockSnapshot,
}

#[derive(Debug, Clone)]
pub struct EchoReply {
    pub message: String,
    pub byte_len: u32,
}

#[derive(Debug, Clone)]
pub struct SelfTestReport {
    pub iterations: u32,
    pub ticks: u64,
    pub simulated_seconds: f64,
    pub checksum: u64,
    pub passed: bool,
}

#[flutter_rust_bridge::frb(init)]
pub fn init_app() {
    flutter_rust_bridge::setup_default_user_utils();
}

#[flutter_rust_bridge::frb(sync)]
pub fn core_info() -> CoreInfo {
    CoreInfo {
        name: CORE_NAME.to_owned(),
        version: env!("CARGO_PKG_VERSION").to_owned(),
        api_version: API_VERSION,
        fixed_step_hz: DEFAULT_STEP_HZ,
        target: format!("{}-{}", std::env::consts::OS, std::env::consts::ARCH),
        build_profile: if cfg!(debug_assertions) {
            "debug".to_owned()
        } else {
            "release".to_owned()
        },
    }
}

#[flutter_rust_bridge::frb(sync)]
pub fn echo(message: String) -> EchoReply {
    EchoReply {
        byte_len: message.len() as u32,
        message,
    }
}

#[flutter_rust_bridge::frb(sync)]
pub fn self_test(iterations: u32) -> anyhow::Result<SelfTestReport> {
    if iterations == 0 || iterations > MAX_SELF_TEST_ITERATIONS {
        return Err(CoreError::InvalidIterations {
            requested: iterations,
            maximum: MAX_SELF_TEST_ITERATIONS,
        }
        .into());
    }

    let mut clock = FixedStepClock::new(DEFAULT_STEP_HZ)?;
    let step_seconds = clock.step_seconds();

    for _ in 0..iterations {
        clock.advance(step_seconds)?;
    }

    let snapshot = clock.snapshot();
    let checksum = checksum(snapshot.tick, snapshot.simulated_seconds);

    Ok(SelfTestReport {
        iterations,
        ticks: snapshot.tick,
        simulated_seconds: snapshot.simulated_seconds,
        checksum,
        passed: snapshot.tick == u64::from(iterations),
    })
}

/// Opaque simulation handle owned by Rust and driven by Dart.
///
/// Phase 1 intentionally contains only the fixed-step clock and deterministic
/// seed. Gameplay entities will be added in later phases; this object is the
/// real foundation they will live in.
#[flutter_rust_bridge::frb(opaque)]
pub struct GameCore {
    seed: u64,
    clock: FixedStepClock,
}

impl GameCore {
    #[flutter_rust_bridge::frb(sync)]
    pub fn new(seed: u64) -> anyhow::Result<Self> {
        Ok(Self {
            seed,
            clock: FixedStepClock::new(DEFAULT_STEP_HZ)?,
        })
    }

    #[flutter_rust_bridge::frb(sync)]
    pub fn advance(&mut self, delta_seconds: f64) -> anyhow::Result<TickReport> {
        self.clock.advance(delta_seconds).map_err(Into::into)
    }

    #[flutter_rust_bridge::frb(sync)]
    pub fn health(&self) -> CoreHealth {
        let snapshot = self.clock.snapshot();
        CoreHealth {
            healthy: true,
            api_version: API_VERSION,
            tick: snapshot.tick,
            simulated_seconds: snapshot.simulated_seconds,
            step_seconds: snapshot.step_seconds,
            dropped_seconds: snapshot.dropped_seconds,
        }
    }

    #[flutter_rust_bridge::frb(sync)]
    pub fn snapshot(&self) -> CoreSnapshot {
        CoreSnapshot {
            api_version: API_VERSION,
            seed: self.seed,
            clock: self.clock.snapshot(),
        }
    }

    #[flutter_rust_bridge::frb(sync)]
    pub fn reset(&mut self, seed: u64) {
        self.seed = seed;
        self.clock.reset();
    }

    #[flutter_rust_bridge::frb(sync)]
    pub fn seed(&self) -> u64 {
        self.seed
    }
}

fn checksum(tick: u64, simulated_seconds: f64) -> u64 {
    const FNV_OFFSET: u64 = 0xcbf2_9ce4_8422_2325;
    const FNV_PRIME: u64 = 0x0000_0100_0000_01b3;

    let mut hash = FNV_OFFSET;
    for byte in tick
        .to_le_bytes()
        .iter()
        .chain(simulated_seconds.to_bits().to_le_bytes().iter())
    {
        hash ^= u64::from(*byte);
        hash = hash.wrapping_mul(FNV_PRIME);
    }
    hash
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn info_describes_the_phase_one_core() {
        let info = core_info();

        assert_eq!(info.name, CORE_NAME);
        assert_eq!(info.api_version, API_VERSION);
        assert_eq!(info.fixed_step_hz, DEFAULT_STEP_HZ);
        assert!(!info.version.is_empty());
        assert!(!info.target.is_empty());
        assert!(info.build_profile == "debug" || info.build_profile == "release");
    }

    #[test]
    fn echo_preserves_text_and_counts_utf8_bytes() {
        let reply = echo("Monolith ✓".to_owned());

        assert_eq!(reply.message, "Monolith ✓");
        assert_eq!(reply.byte_len, "Monolith ✓".len() as u32);
        assert!(reply.byte_len > reply.message.chars().count() as u32);
    }

    #[test]
    fn self_test_runs_the_requested_fixed_steps() {
        let report = self_test(600).expect("600 ticks is valid");

        assert!(report.passed);
        assert_eq!(report.ticks, 600);
        assert!((report.simulated_seconds - 10.0).abs() < 1e-9);
        assert_ne!(report.checksum, 0);
    }

    #[test]
    fn self_test_rejects_invalid_iteration_counts() {
        let error = self_test(0).expect_err("zero iterations must fail");
        assert_eq!(
            error.downcast_ref::<CoreError>(),
            Some(&CoreError::InvalidIterations {
                requested: 0,
                maximum: MAX_SELF_TEST_ITERATIONS,
            })
        );

        let error =
            self_test(MAX_SELF_TEST_ITERATIONS + 1).expect_err("too many iterations must fail");
        assert_eq!(
            error.downcast_ref::<CoreError>(),
            Some(&CoreError::InvalidIterations {
                requested: MAX_SELF_TEST_ITERATIONS + 1,
                maximum: MAX_SELF_TEST_ITERATIONS,
            })
        );
    }

    #[test]
    fn self_test_checksum_is_deterministic() {
        let first = self_test(120).expect("valid");
        let second = self_test(120).expect("valid");

        assert_eq!(first.checksum, second.checksum);
        assert_eq!(first.ticks, second.ticks);
    }

    #[test]
    fn game_core_advances_and_reports_health() {
        let mut core = GameCore::new(42).expect("valid core");

        let report = core.advance(1.0 / 60.0).expect("valid delta");
        assert_eq!(report.steps, 1);

        let health = core.health();
        assert!(health.healthy);
        assert_eq!(health.tick, 1);
        assert_eq!(health.api_version, API_VERSION);
        assert_eq!(core.seed(), 42);
    }

    #[test]
    fn game_core_rejects_invalid_delta() {
        let mut core = GameCore::new(7).expect("valid core");
        let error = core.advance(-1.0).expect_err("negative delta must fail");
        assert_eq!(
            error.downcast_ref::<CoreError>(),
            Some(&CoreError::InvalidDelta)
        );
    }

    #[test]
    fn game_core_reset_changes_seed_and_clock() {
        let mut core = GameCore::new(1).expect("valid core");
        core.advance(1.0 / 60.0).expect("valid delta");
        core.reset(99);

        let snapshot = core.snapshot();
        assert_eq!(snapshot.seed, 99);
        assert_eq!(snapshot.clock.tick, 0);
        assert_eq!(snapshot.clock.simulated_seconds, 0.0);
    }
}
