//! @crate_name@ — @description@
//!
//! The engine library. See AGENTS.md for the architecture doctrine. This crate
//! forbids `unsafe`, stays dependency-lean, and compiles with
//! `--no-default-features` (the portability gate). CLI-only concerns live behind
//! the `cli` feature and never leak into this core.
#![forbid(unsafe_code)]

pub mod contract;

#[cfg(feature = "cli")]
pub mod cli;

/// The one thing this crate does, reduced to a placeholder so the scaffold
/// builds and its tests pass. Replace with your real engine API.
///
/// Keep the core pure and deterministic: given the same input it returns the
/// same output, with no I/O, clock, or environment reads.
pub fn greeting(name: &str) -> String {
    let name = name.trim();
    if name.is_empty() {
        "Hello, world!".to_string()
    } else {
        format!("Hello, {name}!")
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn greeting_is_deterministic_and_trims() {
        assert_eq!(greeting("world"), "Hello, world!");
        assert_eq!(greeting("  Ada  "), "Hello, Ada!");
        assert_eq!(greeting(""), "Hello, world!");
        // Determinism: same input -> byte-identical output.
        assert_eq!(greeting("Ada"), greeting("Ada"));
    }
}
