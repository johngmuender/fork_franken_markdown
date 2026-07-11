//! CLI contract test: drive the REAL compiled binary and assert on its actual
//! stdout / stderr / exit codes. This is the agent-facing contract verified
//! against the shipped artifact, not an in-process shim.
//!
//! `env!("CARGO_BIN_EXE_@bin_name@")` is set by Cargo for integration tests and
//! points at the freshly built binary.
//!
//! Tests are allowed to `expect`/`unwrap`/`panic` — that is how assertions
//! report failure. The `deny` lints in Cargo.toml target production code.
#![allow(clippy::unwrap_used, clippy::expect_used, clippy::panic)]

use std::process::Command;

fn bin() -> Command {
    Command::new(env!("CARGO_BIN_EXE_@bin_name@"))
}

#[test]
fn bare_invocation_prints_help_and_succeeds() {
    let out = bin().output().expect("run @bin_name@");
    assert!(out.status.success(), "bare invocation should exit 0");
    let stdout = String::from_utf8_lossy(&out.stdout);
    assert!(stdout.contains("USAGE"), "help should go to stdout");
}

#[test]
fn capabilities_json_is_data_on_stdout() {
    let out = bin().args(["capabilities", "--json"]).output().expect("run");
    assert!(out.status.success());
    let stdout = String::from_utf8_lossy(&out.stdout);
    assert!(stdout.contains("\"features\""));
    assert!(stdout.contains("\"core\""));
    // stdout is data: it must be valid-looking JSON, nothing else mixed in.
    assert!(stdout.trim_start().starts_with('{'));
}

#[test]
fn doctor_json_reports_checks() {
    let out = bin().args(["doctor", "--json"]).output().expect("run");
    assert!(out.status.success());
    assert!(String::from_utf8_lossy(&out.stdout).contains("\"checks\""));
}

#[test]
fn unknown_command_is_usage_error_on_stderr() {
    let out = bin().arg("bogus-command").output().expect("run");
    assert_eq!(out.status.code(), Some(64), "usage error is exit 64");
    let stderr = String::from_utf8_lossy(&out.stderr);
    assert!(stderr.contains("unknown command"));
    // Diagnostics go to stderr, not stdout.
    assert!(out.stdout.is_empty(), "no data on stdout for an error");
}

#[test]
fn hello_engine_call_round_trips() {
    let out = bin().args(["hello", "Ada"]).output().expect("run");
    assert!(out.status.success());
    assert!(String::from_utf8_lossy(&out.stdout).contains("Hello, Ada!"));
}
