use std::fmt;

/// Errors returned across the Dart-Rust boundary.
///
/// The variants are intentionally small and actionable. Dart receives the
/// display message through the generated bridge and can present it without
/// needing to understand Rust internals.
#[derive(Debug, Clone, PartialEq, Eq)]
pub enum CoreError {
    /// A frame delta was negative, NaN, or infinite.
    InvalidDelta,
    /// A self-test asked for zero or an unreasonable number of iterations.
    InvalidIterations { requested: u32, maximum: u32 },
    /// The fixed-step clock could not advance because its configuration is invalid.
    InvalidClockConfiguration,
    /// A section load referenced an empty chain or an out-of-range index.
    InvalidSection { index: u32, count: u32 },
}

impl CoreError {
    pub fn code(&self) -> &'static str {
        match self {
            Self::InvalidDelta => "invalid_delta",
            Self::InvalidIterations { .. } => "invalid_iterations",
            Self::InvalidClockConfiguration => "invalid_clock_configuration",
            Self::InvalidSection { .. } => "invalid_section",
        }
    }
}

impl fmt::Display for CoreError {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::InvalidDelta => {
                write!(formatter, "frame delta must be finite and non-negative")
            }
            Self::InvalidIterations { requested, maximum } => write!(
                formatter,
                "self-test iterations must be between 1 and {maximum} (requested {requested})"
            ),
            Self::InvalidClockConfiguration => {
                write!(formatter, "fixed-step clock configuration is invalid")
            }
            Self::InvalidSection { index, count } => write!(
                formatter,
                "section index {index} is outside the loaded chain of {count} sections"
            ),
        }
    }
}

impl std::error::Error for CoreError {}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn error_codes_are_stable() {
        assert_eq!(CoreError::InvalidDelta.code(), "invalid_delta");
        assert_eq!(
            CoreError::InvalidIterations {
                requested: 0,
                maximum: 10
            }
            .code(),
            "invalid_iterations"
        );
    }

    #[test]
    fn display_messages_are_actionable() {
        assert_eq!(
            CoreError::InvalidDelta.to_string(),
            "frame delta must be finite and non-negative"
        );
        assert_eq!(
            CoreError::InvalidSection { index: 2, count: 1 }.code(),
            "invalid_section"
        );
        assert!(CoreError::InvalidIterations {
            requested: 0,
            maximum: 10
        }
        .to_string()
        .contains("between 1 and 10"));
    }
}
