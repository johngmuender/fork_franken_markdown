#!/usr/bin/env bash
# scripts/e2e/run-all.sh — drive the real @bin_name@ binary through its CLI
# contract and record a machine-readable summary. Extend with your own workflows.
set -uo pipefail
cd "$(dirname "$0")/../.." || exit
# shellcheck source=scripts/e2e/lib.sh
source scripts/e2e/lib.sh

RUN_ID="${1:-local}"

e2e_init "$RUN_ID"
e2e_build_bin || { _e2e_warn "could not build binary"; exit 66; }

# --- the agent-facing contract ----------------------------------------------
e2e_run "capabilities json" -- "$E2E_BIN" capabilities --json
e2e_expect_exit 0
e2e_expect_stdout_contains '"features"'
e2e_expect_stdout_contains '"core"'

e2e_run "doctor json" -- "$E2E_BIN" doctor --json
e2e_expect_exit 0
e2e_expect_stdout_contains '"checks"'

e2e_run "robot-docs guide" -- "$E2E_BIN" robot-docs guide
e2e_expect_exit 0
e2e_expect_stdout_contains "agent guide"

# --- exit-code discipline ----------------------------------------------------
e2e_run "bare invocation prints help" -- "$E2E_BIN"
e2e_expect_exit 0
e2e_expect_stdout_contains "USAGE"

e2e_run "unknown command is usage error" -- "$E2E_BIN" bogus-command
e2e_expect_exit 64
e2e_expect_stderr_contains "unknown command"

# --- the engine --------------------------------------------------------------
e2e_run "hello engine call" -- "$E2E_BIN" hello Ada
e2e_expect_exit 0
e2e_expect_stdout_contains "Hello, Ada!"

e2e_finish
