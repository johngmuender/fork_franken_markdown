#!/usr/bin/env bash
# check-test-doubles.sh — gate against new, undocumented test doubles.
#
# Testing doctrine (docs/TESTING.md): tests exercise the REAL system with REAL
# inputs. Mocks/stubs/fakes of the system under test are banned by default,
# because a passing test should mean the product works — not that a mock of the
# product agrees with another mock.
#
# This gate scans src/ and tests/ for type-level test doubles (struct/enum/trait/
# type names containing Stub/Mock/Fake/Dummy) and fails if any appear that are
# not on the allowlist. A genuine algorithm-isolation ORACLE (a controlled input
# that makes an expected value hand-computable, not a mock of the code under
# test) may be allowlisted here WITH a one-line justification and a note in
# docs/TESTING.md.
#
# Usage:
#   scripts/check-test-doubles.sh              # scan + enforce
#   scripts/check-test-doubles.sh --self-test  # verify the detector itself (CI)
#
# Exit codes: 0 ok · 1 a non-allowlisted double was found · 2 usage/env error.
set -uo pipefail
cd "$(dirname "$0")/.." || exit

# Allowlist of sanctioned doubles (by type name). Keep this SHORT and justified.
#   <TypeName>    one-line justification
ALLOWLIST_NAMES=(
  # "StubMetrics"   # example: algorithm-isolation oracle; see docs/TESTING.md
)

DOUBLE_RE='(struct|enum|trait|type)[[:space:]]+[A-Za-z0-9_]*(Stub|Mock|Fake|Dummy)[A-Za-z0-9_]*'

scan_doubles() {
  local root="$1"
  [ -d "$root" ] || return 0
  grep -rnE --include='*.rs' "$DOUBLE_RE" "$root" 2>/dev/null | while IFS= read -r line; do
    local loc="${line%%:*}"
    local rest="${line#*:}"
    local lineno="${rest%%:*}"
    local name
    name="$(printf '%s\n' "$line" | sed -nE "s/.*(struct|enum|trait|type)[[:space:]]+([A-Za-z0-9_]*(Stub|Mock|Fake|Dummy)[A-Za-z0-9_]*).*/\2/p")"
    [ -n "$name" ] && printf '%s:%s:%s\n' "$loc" "$lineno" "$name"
  done
}

is_allowlisted() {
  local name="$1" a
  for a in "${ALLOWLIST_NAMES[@]}"; do
    [ "$name" = "$a" ] && return 0
  done
  return 1
}

enforce() {
  local root="$1" found violations=0
  found="$(scan_doubles "$root")"
  [ -z "$found" ] && return 0
  local entry name
  while IFS= read -r entry; do
    [ -z "$entry" ] && continue
    name="${entry##*:}"
    if is_allowlisted "$name"; then
      printf 'check-test-doubles: allowlisted double %s (%s)\n' "$name" "$entry"
    else
      printf 'check-test-doubles: VIOLATION — undocumented test double %s at %s\n' "$name" "$entry" >&2
      violations=$((violations + 1))
    fi
  done <<EOF
$found
EOF
  [ "$violations" -eq 0 ]
}

if [ "${1:-}" = "--self-test" ]; then
  tmp="$(mktemp -d)"
  trap 'rm -rf "$tmp"' EXIT
  printf 'struct EvilMock;\n' >"$tmp/bad.rs"
  if enforce "$tmp" >/dev/null 2>&1; then
    echo "check-test-doubles: self-test FAILED — planted EvilMock was not detected" >&2
    exit 1
  fi
  : >"$tmp/bad.rs"
  echo "check-test-doubles: self-test ok (detects planted doubles; tree scanned)"
  # Also assert the live tree is clean.
  if ! enforce "src" >/dev/null 2>&1 || ! enforce "tests" >/dev/null 2>&1; then
    echo "check-test-doubles: self-test FAILED — the live tree has a non-allowlisted double" >&2
    exit 1
  fi
  exit 0
elif [ -n "${1:-}" ]; then
  echo "check-test-doubles: unknown argument '$1' (use --self-test or no args)" >&2
  exit 2
fi

echo "check-test-doubles: scanning src/ and tests/ for type-level test doubles"
ok=0
enforce "src" || ok=1
enforce "tests" || ok=1
if [ "$ok" -ne 0 ]; then
  echo "check-test-doubles: FAILED — add a real-input test instead, or allowlist a genuine oracle in this script + docs/TESTING.md." >&2
  exit 1
fi
echo "check-test-doubles: ok — every test double is on the justified allowlist."
