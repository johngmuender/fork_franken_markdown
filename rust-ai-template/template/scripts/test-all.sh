#!/usr/bin/env bash
# scripts/test-all.sh — run the whole verification gauntlet and report.
#
# One command that runs every test tier and prints a single combined pass/fail
# report with per-gate timing. CI runs the same gates split across parallel jobs.
#
# Usage:
#   scripts/test-all.sh           # full gauntlet
#   scripts/test-all.sh --fast    # skip the heavy gates (e2e run-all)
#   scripts/test-all.sh --help
#
# Exit: 0 all gates passed · 70 one or more gates failed · 2 usage error.
set -uo pipefail
cd "$(dirname "$0")/.." || exit
export CARGO_TARGET_DIR="${@PREFIX@_TARGET_DIR:-$PWD/target/policy-checks}"

FAST=0
case "${1:-}" in
  --fast) FAST=1 ;;
  --help|-h) sed -n '2,15p' "$0"; exit 0 ;;
  "") ;;
  *) echo "test-all: unknown argument '$1' (try --help)" >&2; exit 2 ;;
esac

RESULTS=()
FAILED=0

run_gate() {
  local name="$1"; shift
  printf '\n──▶ %s\n' "$name"
  local start end rc
  start=$(date +%s 2>/dev/null || echo 0)
  if "$@"; then rc=0; else rc=$?; fi
  end=$(date +%s 2>/dev/null || echo 0)
  local secs=$((end - start))
  if [ "$rc" -eq 0 ]; then
    RESULTS+=("ok    ${secs}s  ${name}")
    printf '   ✓ %s (%ss)\n' "$name" "$secs"
  else
    RESULTS+=("FAIL  ${secs}s  ${name} (rc=$rc)")
    FAILED=$((FAILED + 1))
    printf '   ✗ %s FAILED (rc=%s, %ss)\n' "$name" "$rc" "$secs"
  fi
}

discover_helper_shell_scripts() {
  find scripts -type f -name '*.sh' | LC_ALL=C sort
}

check_helper_shell_syntax() {
  local script
  while IFS= read -r script; do
    bash -n "$script" || return "$?"
  done < <(discover_helper_shell_scripts)
}

check_helper_shellcheck() {
  if ! command -v shellcheck >/dev/null 2>&1; then
    echo "helper-shellcheck: shellcheck not installed; skipping" >&2
    return 0
  fi
  local -a scripts
  mapfile -t scripts < <(discover_helper_shell_scripts)
  shellcheck --severity=warning "${scripts[@]}"
}

echo "test-all: running the verification gauntlet ($([ "$FAST" = 1 ] && echo "fast" || echo "full"))"

# --- static + unit gates (always) -------------------------------------------
run_gate "fmt"                cargo fmt --check
run_gate "check-all-targets"  cargo check --all-targets
run_gate "check-no-default"   cargo check --no-default-features --lib
run_gate "clippy"             cargo clippy --all-targets -- -D warnings
run_gate "helper shell syntax" check_helper_shell_syntax
run_gate "helper shellcheck (optional)" check_helper_shellcheck
run_gate "unit+integration (cargo test)" cargo test

# --- policy / determinism / contract checks ---------------------------------
run_gate "policy"             scripts/check-policy.sh
run_gate "determinism"        scripts/check-determinism.sh
run_gate "test-doubles gate"  scripts/check-test-doubles.sh
run_gate "claim discipline"   scripts/check-claim-discipline.sh --self-test
run_gate "e2e harness self-test" scripts/e2e/lib.sh --self-test

# --- heavy gates (skipped under --fast) -------------------------------------
if [ "$FAST" = 1 ]; then
  RESULTS+=("skip  --    e2e run-all (--fast)")
else
  run_gate "e2e run-all" scripts/e2e/run-all.sh test-all
fi

# --- combined report --------------------------------------------------------
echo ""
echo "════════════════════════ test-all summary ════════════════════════"
for r in "${RESULTS[@]}"; do printf '  %s\n' "$r"; done
echo "═══════════════════════════════════════════════════════════════════"
if [ "$FAILED" -ne 0 ]; then
  echo "test-all: FAILED — $FAILED gate(s) did not pass."
  exit 70
fi
echo "test-all: ok — every gate passed."
exit 0
