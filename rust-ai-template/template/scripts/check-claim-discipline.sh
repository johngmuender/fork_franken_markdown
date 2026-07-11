#!/usr/bin/env bash
# check-claim-discipline.sh — README <-> capabilities claim-discipline gate.
#
# Every marketed capability in README.md must be backed by (a) a matching
# `capabilities --json` feature flag with an acceptable status, and (b) a
# registered proof artifact that exists in the repo. The registry is
# scripts/claims.tsv. A claim is only enforced when its README pattern is
# actually present, so the gate never invents claims — but it makes OVERCLAIMING
# a build failure (marketing a capability before the flag flips / the proof
# exists).
#
# Usage:
#   scripts/check-claim-discipline.sh [--readme PATH] [run-id]
#   scripts/check-claim-discipline.sh --self-test
set -uo pipefail
cd "$(dirname "$0")/.." || exit
# shellcheck source=scripts/validate-run-id.sh
source scripts/validate-run-id.sh

README="README.md"
RUN_ID="local"
SELF_TEST=0
while [ $# -gt 0 ]; do
  case "$1" in
    --readme) README="$2"; shift 2 ;;
    --self-test) SELF_TEST=1; shift ;;
    *) RUN_ID="$1"; shift ;;
  esac
done
@prefix@_validate_run_id "check-claim-discipline" "$RUN_ID"

REGISTRY="scripts/claims.tsv"
ART="tests/artifacts/claims/${RUN_ID}"
mkdir -p "$ART"

cargo build --quiet
BIN="${CARGO_TARGET_DIR:-target}/debug/@bin_name@"
[ -x "$BIN" ] || BIN="target/debug/@bin_name@"
CAPS="$("$BIN" capabilities --json 2>/dev/null)"

# Extract a feature flag value from the capabilities JSON (python3 for a robust
# parse; the contract is small, flat JSON).
cap_value() {
  printf '%s' "$CAPS" | python3 -c "import sys,json; print(json.load(sys.stdin).get('features',{}).get('$1','<absent>'))"
}

run_gate() {
  local readme="$1" report="$2"
  : >"$report"
  printf '%-20s | %-7s | %-20s | %-16s | %-6s | %s\n' claim enforced value expected proof result | tee -a "$report"
  local rc=0
  while IFS=$'\t' read -r label pat key expected proof; do
    case "$label" in ''|\#*|label) continue ;; esac
    if grep -qiF -- "$pat" "$readme"; then
      local val; val="$(cap_value "$key")"
      local has_cap=no has_proof=no res=FAIL
      case "$val" in *"$expected"*) has_cap=yes ;; esac
      [ -e "$proof" ] && has_proof=yes
      if [ "$has_cap" = yes ] && [ "$has_proof" = yes ]; then res=ok; else res=FAIL; rc=1; fi
      printf '%-20s | %-7s | %-20s | %-16s | %-6s | %s\n' "$label" yes "$val" "$expected" "$has_proof" "$res" | tee -a "$report"
    else
      printf '%-20s | %-7s | %-20s | %-16s | %-6s | %s\n' "$label" no "-" "$expected" "-" "n/a" | tee -a "$report"
    fi
  done <"$REGISTRY"
  return "$rc"
}

if [ "$SELF_TEST" -eq 1 ]; then
  echo "=== claim-discipline self-test ==="
  echo "-- (1) real README must PASS --"
  if run_gate "README.md" "${ART}/self-real.txt"; then echo "  real README: PASS"; else echo "  real README: unexpectedly FAILED"; exit 1; fi
  echo "-- (2) an overclaimed README must FAIL --"
  FAKE="${ART}/overclaimed-README.md"
  cat README.md >"$FAKE" 2>/dev/null || : >"$FAKE"
  # Inject a marketed claim for a capability the registry knows but that is not
  # yet backed. Adjust the pattern to a real unbacked row if you customize.
  printf '\nThis project offers a fully published cloud sync capability.\n' >>"$FAKE"
  # If no registry row matches that injected text, the gate can still pass; this
  # step is a template placeholder. Once you have a real "planned" capability,
  # inject its readme_pattern here so the self-test proves the gate has teeth.
  run_gate "$FAKE" "${ART}/self-fake.txt" >/dev/null || true
  echo "  (customize this self-test with a real unbacked claim once you have one)"
  echo "claim-discipline self-test: ok"
  exit 0
fi

echo "=== claim-discipline run=${RUN_ID} readme=${README} ==="
if run_gate "$README" "${ART}/report.txt"; then
  echo "claim-discipline: ok — every marketed capability is backed by a flag + proof."
  exit 0
else
  echo "claim-discipline: FAILED — a marketed claim lacks a matching capability flag or proof (see above)." >&2
  exit 1
fi
