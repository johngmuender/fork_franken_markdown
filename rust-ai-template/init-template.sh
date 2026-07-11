#!/usr/bin/env bash
# init-template.sh — instantiate the Rust AI-project template.
#
# Copies template/ to a destination and substitutes the @placeholder@ tokens with
# your project's real names. Run once when starting a new project.
#
# Usage:
#   ./init-template.sh --dest ../my_project \
#       --crate my_project --bin myp \
#       --author "Your Name" --maintainer "Your Name" \
#       --repo https://github.com/you/my_project \
#       --desc "One-line description of the project."
#
#   ./init-template.sh --self-test     # verify the substitution machinery (hermetic)
#
# Required: --crate and --bin. Everything else has a sensible default.
# Placeholders substituted (see PLACEHOLDERS.md):
#   @crate_name@ @bin_name@ @PREFIX@ @prefix@ @author@ @maintainer@
#   @repo_url@ @description@ @year@
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TEMPLATE_DIR="${SCRIPT_DIR}/template"

die() { printf 'init-template: %s\n' "$*" >&2; exit 1; }

# Derive a lowercase, identifier-safe prefix from a name.
derive_prefix() {
  printf '%s' "$1" | tr '[:upper:]' '[:lower:]' | tr -c 'a-z0-9' '_' \
    | sed 's/^_*//; s/_*$//' | cut -c1-8
}

# Substitute placeholders across every text file under a directory, in place.
# Uses python3 for exact-token replacement (no sed delimiter hazards).
substitute() {
  local root="$1"; shift
  # shellcheck disable=SC2016  # tokens are literal, not shell expansions
  CRATE="$CRATE" BIN="$BIN" PREFIX="$PREFIX" LPREFIX="$LPREFIX" \
  AUTHOR="$AUTHOR" MAINTAINER="$MAINTAINER" REPO="$REPO" DESC="$DESC" YEAR="$YEAR" \
  python3 - "$root" <<'PY'
import os, sys
root = sys.argv[1]
repl = {
    "@crate_name@": os.environ["CRATE"],
    "@bin_name@":   os.environ["BIN"],
    "@PREFIX@":     os.environ["PREFIX"],
    "@prefix@":     os.environ["LPREFIX"],
    "@author@":     os.environ["AUTHOR"],
    "@maintainer@": os.environ["MAINTAINER"],
    "@repo_url@":   os.environ["REPO"],
    "@description@":os.environ["DESC"],
    "@year@":       os.environ["YEAR"],
}
skip_ext = {".png", ".jpg", ".jpeg", ".webp", ".ico", ".pdf", ".woff", ".woff2", ".ttf"}
for dirpath, _dirs, files in os.walk(root):
    for name in files:
        path = os.path.join(dirpath, name)
        if os.path.splitext(name)[1].lower() in skip_ext:
            continue
        try:
            with open(path, "r", encoding="utf-8") as fh:
                data = fh.read()
        except (UnicodeDecodeError, IsADirectoryError):
            continue
        new = data
        for k, v in repl.items():
            new = new.replace(k, v)
        if new != data:
            with open(path, "w", encoding="utf-8") as fh:
                fh.write(new)
PY
}

# Rename any path component containing a placeholder token.
rename_placeholder_paths() {
  local root="$1"
  # Longest paths first so we rename children before parents.
  find "$root" -depth -name '*@bin_name@*' | while IFS= read -r p; do
    local np="${p//@bin_name@/$BIN}"
    [ "$p" != "$np" ] && mv "$p" "$np"
  done
}

# Fail if any placeholder token survived substitution.
assert_no_placeholders() {
  local root="$1"
  if grep -rlE '@(crate_name|bin_name|PREFIX|prefix|author|maintainer|repo_url|description|year)@' "$root" 2>/dev/null; then
    die "placeholders survived substitution in the files listed above"
  fi
}

run_init() {
  [ -n "$CRATE" ] || die "--crate is required (a snake_case crate name)"
  [ -n "$BIN" ] || die "--bin is required (the CLI binary name)"
  [ -d "$DEST" ] && [ -n "$(ls -A "$DEST" 2>/dev/null)" ] && die "destination '$DEST' exists and is not empty"
  LPREFIX="${LPREFIX:-$(derive_prefix "$BIN")}"
  PREFIX="$(printf '%s' "$LPREFIX" | tr '[:lower:]' '[:upper:]')"
  AUTHOR="${AUTHOR:-Your Name}"
  MAINTAINER="${MAINTAINER:-$AUTHOR}"
  REPO="${REPO:-https://github.com/you/$CRATE}"
  DESC="${DESC:-A focused Rust project.}"
  YEAR="${YEAR:-2025}"

  mkdir -p "$DEST"
  cp -R "$TEMPLATE_DIR/." "$DEST/"
  substitute "$DEST"
  rename_placeholder_paths "$DEST"
  assert_no_placeholders "$DEST"
  chmod +x "$DEST"/scripts/*.sh "$DEST"/scripts/e2e/*.sh 2>/dev/null || true

  # Normalize formatting: placeholder name lengths vary, so a rustfmt pass on the
  # generated tree guarantees `cargo fmt --check` is green from the first commit.
  if command -v cargo >/dev/null 2>&1; then
    ( cd "$DEST" && cargo fmt 2>/dev/null ) || \
      printf 'init-template: note — `cargo fmt` unavailable/failed; run it before committing\n' >&2
  fi

  printf 'init-template: created %s\n' "$DEST"
  printf '  crate=%s bin=%s prefix=%s\n' "$CRATE" "$BIN" "$LPREFIX"
  printf '\nNext:\n  cd %s && cargo test && scripts/test-all.sh --fast\n' "$DEST"
}

_TPL_TMP=""
_tpl_cleanup() { [ -n "${_TPL_TMP:-}" ] && rm -rf "$_TPL_TMP"; }

self_test() {
  echo "=== init-template self-test ==="
  local tmp; tmp="$(mktemp -d)"; _TPL_TMP="$tmp"
  trap _tpl_cleanup EXIT
  DEST="$tmp/out" CRATE="my_tool" BIN="mytool" LPREFIX="" \
    AUTHOR="Test Author" MAINTAINER="Test Author" \
    REPO="https://example.com/my_tool" DESC="A test project." YEAR="2025"
  run_init >/dev/null

  local fails=0
  # (1) key files exist, with the binary shim renamed.
  for f in Cargo.toml AGENTS.md CLAUDE.md src/lib.rs src/bin/mytool.rs \
           scripts/check-policy.sh scripts/e2e/lib.sh .github/workflows/ci.yml; do
    [ -f "$tmp/out/$f" ] || { echo "  MISSING: $f" >&2; fails=1; }
  done
  # (2) no placeholder tokens remain (run_init already asserts, but double-check).
  if grep -rqE '@(crate_name|bin_name|PREFIX|prefix|author)@' "$tmp/out" 2>/dev/null; then
    echo "  placeholders survived" >&2; fails=1
  fi
  # (3) substitution actually happened with the right values.
  grep -q 'name = "my_tool"' "$tmp/out/Cargo.toml" || { echo "  Cargo.toml crate name wrong" >&2; fails=1; }
  grep -q 'mytool_validate_run_id' "$tmp/out/scripts/validate-run-id.sh" || { echo "  prefix fn not substituted" >&2; fails=1; }
  grep -q 'MYTOOL_RUN_ID_PATTERN' "$tmp/out/scripts/validate-run-id.sh" || { echo "  PREFIX not uppercased" >&2; fails=1; }
  grep -q 'my_tool::cli::main' "$tmp/out/src/bin/mytool.rs" || { echo "  bin shim not substituted" >&2; fails=1; }

  if [ "$fails" -eq 0 ]; then
    echo "init-template self-test: ok"
    return 0
  fi
  echo "init-template self-test: FAILED" >&2
  return 1
}

# --- arg parsing ------------------------------------------------------------
DEST=""; CRATE=""; BIN=""; LPREFIX=""; AUTHOR=""; MAINTAINER=""; REPO=""; DESC=""; YEAR=""
if [ "${1:-}" = "--self-test" ]; then self_test; exit $?; fi
while [ $# -gt 0 ]; do
  case "$1" in
    --dest) DEST="$2"; shift 2 ;;
    --crate) CRATE="$2"; shift 2 ;;
    --bin) BIN="$2"; shift 2 ;;
    --prefix) LPREFIX="$2"; shift 2 ;;
    --author) AUTHOR="$2"; shift 2 ;;
    --maintainer) MAINTAINER="$2"; shift 2 ;;
    --repo) REPO="$2"; shift 2 ;;
    --desc) DESC="$2"; shift 2 ;;
    --year) YEAR="$2"; shift 2 ;;
    -h|--help) sed -n '2,25p' "$0"; exit 0 ;;
    *) die "unknown argument '$1' (try --help)" ;;
  esac
done
DEST="${DEST:-./my_project}"
run_init
