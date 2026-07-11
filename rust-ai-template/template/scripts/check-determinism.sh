#!/usr/bin/env bash
# check-determinism.sh — prove byte-identical output across identical runs.
#
# Given fixed input and options, the tool must produce the same bytes every
# time. This scaffold checks the deterministic agent surfaces; extend
# `compare_stdout` / `compare_file_output` with your real output paths (rendered
# documents, generated files, etc.). If your output legitimately embeds a
# timestamp, gate it behind SOURCE_DATE_EPOCH and pin it here.
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$repo_root"
export CARGO_TARGET_DIR="${@PREFIX@_TARGET_DIR:-$repo_root/target/policy-checks}"

work_dir="$CARGO_TARGET_DIR/determinism"
mkdir -p "$work_dir"

run_bin() {
  cargo run --quiet --bin @bin_name@ -- "$@"
}

compare_stdout() {
  local name="$1"; shift
  local a="$work_dir/$name.a"
  local b="$work_dir/$name.b"
  run_bin "$@" >"$a"
  run_bin "$@" >"$b"
  if ! cmp -s "$a" "$b"; then
    printf 'determinism check: %s stdout changed across identical runs\n' "$name" >&2
    diff -u "$a" "$b" >&2 || true
    exit 1
  fi
}

echo "determinism check: agent JSON surfaces"
compare_stdout capabilities capabilities --json
compare_stdout doctor doctor --json

echo "determinism check: engine output"
compare_stdout hello hello Ada

echo "determinism check: ok"
