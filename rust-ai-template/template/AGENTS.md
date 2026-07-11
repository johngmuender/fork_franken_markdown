# AGENTS.md — @crate_name@

Guidelines for AI coding agents (Claude, Codex, etc.) working in this
repository. This file is the single source of truth for how work gets done
here; `CLAUDE.md` points to it. Read it before touching code.

## Rule 0

If @maintainer@ gives a direct instruction, follow it. Project-local guidance
exists to encode standing preferences, not to overrule the user. When a direct
instruction conflicts with anything below, the instruction wins — but say so
explicitly rather than silently diverging.

## No Deletion Or Destructive Git

Do not delete files without explicit written permission. Do not run
`git reset --hard`, `git clean -fd`, `rm -rf`, `git push --force` (without
`--force-with-lease` and a clear reason), or equivalent destructive commands
unless the user explicitly provides the exact command and confirms the
irreversible consequences.

Do not create feature branches unless the user explicitly asks for one. Treat
unrecognized working-tree changes as someone else's in-progress work: do not
revert or overwrite them.

## Project Mission

@description@

State the ONE workflow this project does exceptionally well, and the things it
deliberately refuses to become. A sharp mission is what lets you say "no" to
scope creep with confidence. Example shape:

```text
<input> -> <core transform> -> <output>
```

The goal is not to become a general-purpose everything-platform. The goal is to
do the workflow above better than any alternative, and to stay small, auditable,
and fast while doing it.

## Architecture Doctrine

The core must stay focused, auditable, and portable.

- **Own the hot path.** The engine is *our* code, not a thin wrapper around a
  large third-party framework whose behavior we do not control.
- **Dependency budget.** The core library should stay free of heavy third-party
  dependency forests. Any new dependency needs a written justification, a
  feature gate where possible, a `cargo tree` proof of what it drags in, and a
  security/performance rationale. `scripts/check-policy.sh` enforces the banned
  list in CI.
- **`unsafe` is forbidden** at the crate level (`#![forbid(unsafe_code)]` +
  `[lints.rust] unsafe_code = "forbid"`) unless a future, explicitly approved
  island is created with a scalar fallback and documented safety invariants.
- **Portability gate.** The core library must compile with
  `cargo check --no-default-features --lib` — no filesystem, process, network,
  thread, or platform-runtime assumptions leaking into it. Shell/OS concerns
  live behind feature-gated adapters, not in the core.
- **Determinism matters.** Given fixed input and options, output bytes should be
  stable across OSes and runs. `scripts/check-determinism.sh` proves it.

## Quality Bar

Hold the line on these, and prove each claim with an artifact rather than an
assertion:

- Correctness first: real inputs, real outputs, no mock-of-the-system-under-test.
- Deterministic, reproducible builds and outputs.
- Clear, actionable errors that name the flag or command that fixes them.
- No silent truncation, no silent fallback: if a limit or degraded path is hit,
  it is reported.

## CLI / Interface Ergonomics

If this project ships a CLI, it is agent-first:

- The first command an agent guesses should work.
- **Stdout is data. Stderr is diagnostics and status.**
- Discovery commands offer JSON: `capabilities --json`, `doctor --json`, and
  operation status via `--json`.
- Provide in-tool docs (`robot-docs guide`) so an agent never needs external
  pages.
- Exit codes are stable and documented (see `src/contract.rs`).
- A bare invocation prints help and exits; it must never open a blocking TUI.
- Honor `NO_COLOR`, `CI`, `TERM=dumb`, and `--no-color`.

## Testing And Verification

After substantive Rust changes, run:

```bash
cargo fmt --check
cargo check --all-targets
cargo clippy --all-targets -- -D warnings
cargo test
```

Or run the whole gauntlet in one shot:

```bash
scripts/test-all.sh          # full (adds determinism, e2e, coverage, policy)
scripts/test-all.sh --fast   # skip the heavy gates for a quick loop
```

Do not claim a capability works until there is a test or proof artifact that
would fail if it stopped working. See `docs/TESTING.md` for the testing doctrine
(real inputs over mocks) and the ratcheted-floor philosophy.

## Ratcheted Floors — The Core Discipline

The signature quality mechanism of this project: measured gates that **can only
improve**. Coverage floors, conformance floors, mutation-survivor ceilings — a
committed number that CI enforces, and that a change may raise but never lower
without an explicit, reviewed decision. This is the structural antidote to
quality erosion: you cannot merge a change that quietly makes the project worse
on a tracked axis.

When you add a measurable quality axis, add it as a ratcheted floor, not a
one-time check.

## Claim Discipline

Every capability marketed in `README.md` must be backed by (a) a matching
`capabilities --json` feature flag with an acceptable status, and (b) a
registered proof artifact that exists in the repo. The registry is
`scripts/claims.tsv`; `scripts/check-claim-discipline.sh` enforces it. A claim
is only enforced when its README pattern is actually present, so the gate never
invents claims — but it makes overclaiming a build failure. Do not add marketing
language to the README ahead of the proof.

## Helper Script Artifact Safety

Helper scripts that write under `tests/artifacts/` must treat caller-provided
run ids as untrusted path components, not trusted paths.

- Source `scripts/validate-run-id.sh` and call `@prefix@_validate_run_id`
  before constructing, cleaning, or overwriting any artifact directory derived
  from a run id. The grammar forbids slashes, absolute paths, whitespace, shell
  metacharacters, traversal, and dot-only names.
- Keep artifact roots under the repo, normally
  `tests/artifacts/<suite>/<run-id>`. Prefer `mktemp` for scratch that does not
  need to become a durable artifact.
- When cleanup is unavoidable, clean only validated, repo-rooted paths, and use
  `--` option terminators.
- Add a source-shape test when ordering is the critical property (e.g.
  validation-before-cleanup); add a behavior test when parser/security semantics
  matter.

## Planning Docs

Substantial work is planned in tracked Markdown before it is coded. Keep plans
honest: a `TODO_*.md` or `docs/*_PLAN.md` should describe the acceptance
criteria and current state, and be updated as reality changes. A
`REALITY_CHECK*.md`-style doc that reconciles claims against what actually ships
is encouraged. See `docs/PLANNING.md`.

## Issue / Roadmap Tracking (Beads)

This template is set up for [Beads](https://github.com/steveyegge/beads) (`br`)
for roadmap and implementation tracking; adapt or remove `.beads/` if you use a
different tracker. After editing beads:

```bash
br dep cycles          # fail on dependency cycles
br sync --flush-only
git add .beads/
```

Track the JSONL, gitignore the local SQLite DB (see `.gitignore`). If you do not
use Beads, delete `.beads/` and this section, and point this at your tracker.

## Multi-Agent Coordination

In multi-agent sessions, reserve files before editing and coordinate through
whatever mailbox/thread mechanism is in use. Treat unrecognized working-tree
changes as peer work in progress — do not revert or overwrite them. Commit only
the files you own for the current slice.
