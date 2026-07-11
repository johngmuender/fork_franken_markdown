#!/usr/bin/env bash
# check-policy.sh — dependency & safety policy gate.
#
# Enforces the architecture doctrine from AGENTS.md:
#   1. the root package is what we expect,
#   2. the core library builds with --no-default-features (portability gate),
#   3. no banned crate appears anywhere in the all-features dependency graph,
#   4. `unsafe` is forbidden (Cargo.toml lint + src/lib.rs attribute),
#   5. no unreviewed native build script.
#
# Extend BANNED with the heavy frameworks this project refuses to wrap. The
# point is not to ban dependencies wholesale — it is to make an *unreviewed*
# reintroduction of a forest you deliberately avoided a build failure.
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$repo_root"
export CARGO_TARGET_DIR="${@PREFIX@_TARGET_DIR:-$repo_root/target/policy-checks}"

fail() {
  printf 'policy check: %s\n' "$*" >&2
  exit 1
}

root_name="$(cargo metadata --no-deps --format-version 1 \
  | tr -d '\n' \
  | sed -n 's/.*"packages":\[{"name":"\([^"]*\)".*/\1/p')"

if [ "$root_name" != "@crate_name@" ]; then
  fail "unexpected root package '$root_name' (expected @crate_name@)"
fi

echo "policy check: core builds with --no-default-features"
cargo check --no-default-features --lib >/dev/null

# Banned dependency forest scan. Populate with the crates this project has
# decided to own rather than depend on. Empty by default; add your own.
echo "policy check: banned dependency forest scan"
banned=(
  # examples — delete/replace with the forests YOUR project refuses:
  # openssl
  # tokio
  # reqwest
)
if [ "${#banned[@]}" -gt 0 ]; then
  all_feature_crates="$(cargo tree --all-features --prefix none --edges normal \
    | awk '{print $1}' | sort -u)"
  for crate in "${banned[@]}"; do
    if printf '%s\n' "$all_feature_crates" | grep -Fxq "$crate"; then
      fail "banned crate '$crate' is present in the all-features dependency graph"
    fi
  done
fi

echo "policy check: no native build script"
if [ -e build.rs ]; then
  fail "build.rs is not allowed without an explicit architecture decision"
fi

echo "policy check: unsafe policy is enforced by Rust lints"
grep -q 'unsafe_code = "forbid"' Cargo.toml \
  || fail 'Cargo.toml must keep [lints.rust] unsafe_code = "forbid"'
grep -q '#!\[forbid(unsafe_code)\]' src/lib.rs \
  || fail 'src/lib.rs must keep #![forbid(unsafe_code)]'

echo "policy check: ok"
