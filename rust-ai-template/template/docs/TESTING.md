# Testing & Coverage

How `@crate_name@` is tested and why the tests look the way they do. The guiding
rule: **tests exercise the real system with real inputs.** A passing test should
mean the product works, not that a mock of the product agrees with another mock.

## Testing philosophy: real inputs over mocks and fakes

- **Real inputs.** Feed actual data through the real code path and assert on real
  output. No stubbed intermediate representations of the system under test.
- **The real binary.** `tests/cli_contract.rs` spawns the compiled binary and
  asserts on its actual stdout / stderr / exit codes — the agent-facing contract
  is verified against the shipped artifact, not an in-process shim.
- **No mocking framework.** Prefer zero `[dev-dependencies]`: if the engine is
  pure and deterministic, real inputs are cheap and there is nothing to mock
  *with*, by design.

### The one kind of sanctioned test double

A genuine **oracle** — a controlled input that makes an expected value exactly
hand-computable and independent of incidental data — is not a mock of the code
under test. If you need one (e.g. a fixed metrics table so a layout algorithm's
output is hand-verifiable), allowlist it by type name in
`scripts/check-test-doubles.sh` **with a one-line justification** and document it
here. The gate (`scripts/check-test-doubles.sh`) fails on any new, undocumented
`Stub`/`Mock`/`Fake`/`Dummy` type.

## Test tiers

| Tier | What it proves | Run it |
|---|---|---|
| Unit + integration (`tests/*.rs`, inline `#[cfg(test)]`) | Per-module behavior on real inputs | `cargo test` |
| Determinism | Byte-identical output across repeated runs | `scripts/check-determinism.sh` |
| Dependency & safety policy | Lean core, no banned crates, no `unsafe` | `scripts/check-policy.sh` |
| CLI output contract | stdout=data / stderr=diagnostics, JSON envelopes, exit codes | `tests/cli_contract.rs`, `scripts/e2e/run-all.sh` |
| Test-double gate | No new undocumented Stub/Mock/Fake/Dummy doubles | `scripts/check-test-doubles.sh` |
| Claim discipline | Every marketed README claim has a flag + proof | `scripts/check-claim-discipline.sh` |
| E2E suite (structured logging) | Every CLI workflow/flag/error path against the real binary | `scripts/e2e/run-all.sh` |
| Everything at once | The full gauntlet with a combined report | `scripts/test-all.sh` (`--fast` to skip heavy gates) |

### Recommended additions as the project grows

- **Coverage (ratcheted floor).** Measure line/region/branch coverage with
  `cargo-llvm-cov`, commit a floor (`tests/fixtures/coverage/coverage-floor.txt`),
  and enforce it in CI. Branch coverage is the honest signal for code full of
  `match` arms and boundary conditions. The number can only go up.
- **Mutation testing (ratcheted ceiling).** `cargo-mutants` rewrites the source
  and reruns the suite; a surviving mutant is a hole in test *effectiveness*.
  Gate a curated, well-tested scope with a committed survivor ceiling that can
  only go down.
- **Property + metamorphic + fuzz.** Invariants over thousands of generated
  inputs (no panic, termination, determinism, injection-safety). All run under
  the normal `cargo test`.
- **Golden output regression.** Deterministic snapshots of representative
  outputs; regenerate after a reviewed intentional change (e.g.
  `UPDATE_GOLDEN=1 cargo test`).

## Why ratcheted floors

Line coverage proves a line *ran*; it does not prove a test would *fail* if that
line were wrong. A ratcheted floor turns "we measured X% once" into "X% is the
worst this project is ever allowed to be." That is what stops slow quality
erosion under a stream of AI-authored changes. Every measurable quality axis
should become a floor, not a one-time check.
