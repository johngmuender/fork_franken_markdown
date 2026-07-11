//! The machine-readable contract: stable exit codes plus the deterministic JSON
//! surfaces (`capabilities`, `doctor`) that agents and CI rely on. Everything
//! here is pure and dependency-free so it works in any build configuration.
//!
//! Claim discipline (see AGENTS.md + scripts/check-claim-discipline.sh): each
//! feature flag emitted by `capabilities_json` is what backs a marketed README
//! claim. Do not flip a flag to `available` before the proof artifact exists.

/// Semantic version of the crate, sourced from Cargo at build time.
pub const VERSION: &str = env!("CARGO_PKG_VERSION");

/// Stable, documented process exit codes. Keep these in sync with README and
/// AGENTS.md; scripts and agents branch on them.
pub mod exit {
    /// Success.
    pub const OK: i32 = 0;
    /// Usage error: bad flags or an unsupported combination.
    pub const USAGE: i32 = 64;
    /// Input error: missing file, oversized input, bad config read.
    pub const INPUT: i32 = 66;
    /// Operation unavailable or failed.
    pub const UNAVAILABLE: i32 = 70;
    /// Output / stdout write error.
    pub const WRITE: i32 = 74;
}

/// JSON-escape a string value (deterministic, no allocations beyond the result).
fn json_escape(s: &str) -> String {
    let mut out = String::with_capacity(s.len() + 2);
    for c in s.chars() {
        match c {
            '"' => out.push_str("\\\""),
            '\\' => out.push_str("\\\\"),
            '\n' => out.push_str("\\n"),
            '\r' => out.push_str("\\r"),
            '\t' => out.push_str("\\t"),
            c if (c as u32) < 0x20 => out.push_str(&format!("\\u{:04x}", c as u32)),
            c => out.push(c),
        }
    }
    out
}

/// The capability contract: one flag per marketed capability. The
/// claim-discipline gate reads `.features.<key>` and requires the value to match
/// what the README markets. Statuses are conventionally `available`, `planned`,
/// or `unavailable`.
///
/// Deterministic by construction: no clock, no environment, fixed key order.
pub fn capabilities_json() -> String {
    // (feature_key, status) — extend as the project grows a real surface.
    let features: &[(&str, &str)] = &[
        ("core", "available"),
        ("cli", "available"),
        // ("your_capability", "planned"),
    ];
    let mut feats = String::new();
    for (i, (k, v)) in features.iter().enumerate() {
        if i > 0 {
            feats.push(',');
        }
        feats.push_str(&format!("\"{}\":\"{}\"", json_escape(k), json_escape(v)));
    }
    format!(
        "{{\"schema\":\"@prefix@-capabilities-v1\",\"version\":\"{}\",\"features\":{{{}}}}}\n",
        json_escape(VERSION),
        feats
    )
}

/// The doctor contract: subsystem health and posture. Deterministic; no I/O.
pub fn doctor_json() -> String {
    let checks: &[(&str, &str)] = &[
        ("engine", "ok"),
        ("cli", "ok"),
        ("unsafe_code", "forbidden"),
    ];
    let mut body = String::new();
    for (i, (k, v)) in checks.iter().enumerate() {
        if i > 0 {
            body.push(',');
        }
        body.push_str(&format!("\"{}\":\"{}\"", json_escape(k), json_escape(v)));
    }
    format!(
        "{{\"schema\":\"@prefix@-doctor-v1\",\"version\":\"{}\",\"checks\":{{{}}}}}\n",
        json_escape(VERSION),
        body
    )
}

/// A short, in-tool guide for coding agents. Plain text to stdout.
pub fn robot_docs_guide() -> String {
    format!(
        "@bin_name@ {version} — agent guide\n\
         \n\
         Rules:\n\
         - stdout is data; stderr is diagnostics/status.\n\
         - discovery is JSON: `@bin_name@ capabilities --json`, `@bin_name@ doctor --json`.\n\
         - exit codes are stable: 0 ok, 64 usage, 66 input, 70 unavailable, 74 write.\n\
         - a bare `@bin_name@` prints help and exits; it never opens a TUI.\n",
        version = VERSION
    )
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn contracts_are_deterministic() {
        assert_eq!(capabilities_json(), capabilities_json());
        assert_eq!(doctor_json(), doctor_json());
    }

    #[test]
    fn capabilities_reports_version_and_core_flag() {
        let caps = capabilities_json();
        assert!(caps.contains("@prefix@-capabilities-v1"));
        assert!(caps.contains(VERSION));
        assert!(caps.contains("\"core\":\"available\""));
    }

    #[test]
    fn json_escape_handles_control_chars() {
        assert_eq!(json_escape("a\"b\\c\n"), "a\\\"b\\\\c\\n");
    }
}
