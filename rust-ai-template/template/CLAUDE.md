# CLAUDE.md

This project's agent guidance lives in **[AGENTS.md](./AGENTS.md)**. Read it
before making changes — it defines the mission, architecture doctrine, quality
bar, ratcheted-floor discipline, claim discipline, and the commands to run
before claiming work is done.

## Quick reference

```bash
# Fast inner loop
cargo fmt --check && cargo check --all-targets && cargo clippy --all-targets -- -D warnings && cargo test

# Full verification gauntlet
scripts/test-all.sh          # everything
scripts/test-all.sh --fast   # skip coverage + e2e for a quick pass
```

Key rules (full text in AGENTS.md):

- **Stdout is data; stderr is diagnostics.**
- **`unsafe` is forbidden.** The core builds with `--no-default-features`.
- **No destructive git** without an explicit, confirmed instruction.
- **Ratcheted floors only go up.** Don't merge a change that lowers a tracked
  quality number.
- **Prove claims.** A capability marketed in the README needs a flag + a proof
  artifact (`scripts/check-claim-discipline.sh`).
