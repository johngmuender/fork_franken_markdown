<div align="center">

# @crate_name@

**@description@**

![License](https://img.shields.io/badge/license-MIT-blue)
![Language](https://img.shields.io/badge/language-Rust%202024-dea584)

</div>

> **Claim discipline.** Everything described in the present tense below is backed
> by a `capabilities --json` flag and a proof artifact (see
> `scripts/check-claim-discipline.sh`). Roadmap items are marked as such. Do not
> add a present-tense capability claim here before its flag + proof exist.

## Contents

- [What it does](#what-it-does)
- [Install](#install)
- [Quick start](#quick-start)
- [Command reference](#command-reference)
- [Architecture](#architecture)
- [Development](#development)
- [License](#license)

## What it does

<!-- One tight paragraph: the ONE workflow this project does exceptionally well,
     and what it deliberately is NOT. Mirror AGENTS.md "Project Mission". -->

`@crate_name@` does one thing well: TODO. It is a library first and a `@bin_name@`
CLI second, sharing one core.

## Install

```bash
# From source
git clone @repo_url@
cd @crate_name@
cargo build --release --bin @bin_name@
./target/release/@bin_name@ --help

# Or onto your PATH
cargo install --path .
```

## Quick start

```bash
@bin_name@ hello world              # the placeholder engine call
@bin_name@ capabilities --json      # the machine-readable contract
@bin_name@ doctor --json            # subsystem health
@bin_name@ robot-docs guide         # in-tool guide for agents
```

## Command reference

`@bin_name@` exposes a small, stable command set. **Stdout is data; stderr is
diagnostics.**

| Command | Meaning |
|---|---|
| `hello [NAME]` | Print a greeting (replace with your real engine surface) |
| `capabilities --json` | Print the stable capability contract |
| `doctor --json` | Report subsystem health |
| `robot-docs guide` | Print the in-tool agent guide |

### Exit codes

| Code | Meaning |
|---|---|
| `0` | Success |
| `64` | Usage error (bad flags or unsupported combination) |
| `66` | Input error |
| `70` | Operation unavailable or failed |
| `74` | stdout / write error |

## Architecture

See [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md). In short: a pure,
deterministic, dependency-lean engine (`src/lib.rs`) that forbids `unsafe` and
compiles with `--no-default-features`; a machine-readable contract
(`src/contract.rs`); and a feature-gated CLI (`src/cli.rs`).

## Development

```bash
scripts/test-all.sh          # the full verification gauntlet
scripts/test-all.sh --fast   # quick inner loop
```

Agent guidance and the quality doctrine live in [`AGENTS.md`](AGENTS.md).
Testing philosophy is in [`docs/TESTING.md`](docs/TESTING.md).

## License

MIT. See [`LICENSE`](./LICENSE).
