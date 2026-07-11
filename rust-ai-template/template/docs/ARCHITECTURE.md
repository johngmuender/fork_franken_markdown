# Architecture

The durable shape of `@crate_name@`. Update this when the module boundaries or
core invariants change — it is the map an agent reads before navigating the code.

## Shape

```text
                 input (file | stdin | args)
                            |
                            v
                   ┌─────────────────┐
                   │   engine (lib)   │   pure, deterministic, dependency-lean,
                   │   src/lib.rs     │   #![forbid(unsafe_code)],
                   └─────────────────┘   builds with --no-default-features
                            |
             .--------------+--------------.
             v                             v
   ┌───────────────────┐         ┌───────────────────┐
   │  contract          │         │  cli (feature)     │
   │  src/contract.rs   │         │  src/cli.rs        │
   │  exit codes +      │         │  arg parsing,      │
   │  capabilities/     │         │  stdout=data /     │
   │  doctor JSON       │         │  stderr=diagnostics│
   └───────────────────┘         └───────────────────┘
                                           |
                                           v
                               src/main.rs, src/bin/@bin_name@.rs
                               (thin shims → cli::main)
```

## Core modules

| Module | Purpose |
|---|---|
| `lib` | The engine. Pure, deterministic, no I/O; the one workflow this crate does. |
| `contract` | Stable exit codes + deterministic `capabilities`/`doctor` JSON surfaces. Always compiled (dep-free). |
| `cli` | The `@bin_name@` command surface. Behind the default `cli` feature so the core stays portable. |

## Invariants (do not break without an architecture decision)

1. **`unsafe` is forbidden** (`#![forbid(unsafe_code)]` + Cargo lint).
2. **The core builds with `--no-default-features`** — no filesystem/process/
   network/thread assumptions leak into `lib`/`contract`.
3. **Determinism.** Same input + options → byte-identical output. No clock or
   environment reads in the engine.
4. **stdout is data, stderr is diagnostics.** The CLI never mixes them.
5. **Stable, documented exit codes** (`src/contract.rs::exit`).

Each invariant has a gate: `scripts/check-policy.sh` (1, 2),
`scripts/check-determinism.sh` (3), `scripts/e2e/run-all.sh` +
`tests/cli_contract.rs` (4, 5).
