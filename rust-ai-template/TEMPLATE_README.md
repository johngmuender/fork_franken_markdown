# Rust AI-Project Template

A batteries-included scaffold for Rust projects built to be worked on primarily
by **AI coding agents** (Claude Code, Codex, etc.) with a human maintainer. It
distills the structure, agent instructions, and quality-enforcement frameworks
from a real, agent-developed Rust codebase into a reusable starting point.

The core idea: **an AI agent produces far better work when the repository itself
encodes the standards and proves them mechanically.** This template ships the
instructions *and* the gates that hold an agent to them.

## What you get

### Agent instructions
- **`AGENTS.md`** — the master doctrine: Rule 0, no-destructive-git, project
  mission, architecture doctrine, quality bar, CLI ergonomics, testing,
  ratcheted-floor discipline, claim discipline, artifact-safety, planning, and
  multi-agent coordination.
- **`CLAUDE.md`** — Claude Code entry point that points at `AGENTS.md` plus a
  quick-command reference.

### Quality-enforcement frameworks (the part that makes it stick)
- **Ratcheted floors** — the signature mechanism: committed quality numbers
  (coverage, conformance, mutation survivors) that CI enforces and a change may
  raise but never lower. Wiring + philosophy included; sample floors documented.
- **Claim discipline** (`scripts/check-claim-discipline.sh` + `claims.tsv`) —
  every capability the README markets must map to a `capabilities --json` flag
  and a proof artifact, or the build fails. The structural antidote to
  overclaiming.
- **Dependency & safety policy** (`scripts/check-policy.sh`) — a banned-crate
  scan, a `--no-default-features` portability gate, `unsafe` forbidden, no
  unreviewed `build.rs`.
- **Determinism gate** (`scripts/check-determinism.sh`) — byte-identical output
  across identical runs.
- **Structured e2e harness** (`scripts/e2e/lib.sh`) — self-testing,
  machine-readable step ledger driving the *real* binary; assertions are
  non-fatal so a run reports every failure.
- **Test-double gate** (`scripts/check-test-doubles.sh`) — bans new,
  undocumented `Stub`/`Mock`/`Fake`/`Dummy` types; enforces a real-inputs
  testing doctrine.
- **Artifact-path safety** (`scripts/validate-run-id.sh`) — treats
  caller-supplied run ids as untrusted path components.
- **One-command gauntlet** (`scripts/test-all.sh`) and a **CI workflow**
  (`.github/workflows/ci.yml`) wiring every gate, plus cross-platform checks.

### Build & lint discipline
- **`Cargo.toml`** — `unsafe_code = "forbid"`; `unwrap`/`expect`/`panic`/`todo`/
  `dbg` denied via clippy; size-optimized `release` and symbol-preserving
  `release-perf` profiles; a dependency-lean core behind a `cli` feature.
- **`rust-toolchain.toml`**, a curated **`.gitignore`**.

### A real, buildable scaffold
- `src/lib.rs` (pure, `#![forbid(unsafe_code)]`), `src/contract.rs` (stable exit
  codes + deterministic `capabilities`/`doctor` JSON), `src/cli.rs`
  (stdout=data/stderr=diagnostics), thin binary shims, and a CLI-contract
  integration test. Every gate above passes on the generated project out of the
  box, so you start green and stay green.

### Planning & tracking conventions
- **`docs/PLANNING.md`** (plan/TODO/reality-check discipline),
  **`docs/TESTING.md`** (testing doctrine), **`docs/ARCHITECTURE.md`**, and
  a **Beads** (`br`) tracker wiring in `.beads/` (swappable).

## Usage

```bash
# From this directory:
./init-template.sh --dest ../my_project \
    --crate my_project --bin myp \
    --author "Your Name" --maintainer "Your Name" \
    --repo https://github.com/you/my_project \
    --desc "One-line description of the project."

cd ../my_project
git init && cargo test && scripts/test-all.sh --fast
```

`--crate` and `--bin` are required; everything else has a default. The script
substitutes every placeholder, renames the binary shim, verifies no placeholder
survived, and makes the scripts executable.

Verify the machinery without creating anything:

```bash
./init-template.sh --self-test
```

## After instantiation — make it yours

1. Replace the placeholder engine (`greeting`) in `src/lib.rs` with your real
   core, and grow `src/cli.rs` to match.
2. Fill in the mission in `AGENTS.md` and the "What it does" in `README.md`.
3. Populate `scripts/check-policy.sh`'s `banned` array with the dependency
   forests *your* project refuses to wrap.
4. Register real capabilities in `scripts/claims.tsv` as you ship them.
5. Add ratcheted floors (coverage, mutation) and uncomment the CI jobs once the
   tooling is in place — see `docs/TESTING.md`.
6. Keep or delete `.beads/` depending on your tracker.

## Placeholders

See [`PLACEHOLDERS.md`](./PLACEHOLDERS.md) for the full token list and what each
becomes.

## Provenance

The frameworks here are generalized from an existing clean-room Rust codebase
that is developed primarily by AI agents. The specifics (a Markdown renderer)
were stripped out; the *structure* — agent doctrine, ratcheted gates, claim
discipline, determinism, real-input testing — is what remains.
