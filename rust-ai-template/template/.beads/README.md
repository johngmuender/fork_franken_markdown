# Beads issue tracking

This project is pre-wired for [Beads](https://github.com/steveyegge/beads)
(`br`) — a git-native issue tracker whose data lives as JSONL in this directory,
so roadmap state travels with the code and is reviewable in diffs. It is
designed for AI agents: dependency graphs, ready-work queries, and a stable CLI.

## If you use Beads

Install `br`, then initialize once in the repo root:

```bash
br init            # creates the local DB + JSONL
br create "First real capability" --type feature
```

Working conventions (mirrored in `AGENTS.md`):

```bash
br dep cycles          # fail on dependency cycles before committing
br sync --flush-only    # flush the DB to JSONL
git add .beads/         # commit the JSONL (the .db is gitignored)
```

Track the `*.jsonl` files; the local SQLite `*.db` is ignored via `.gitignore`.

## If you do NOT use Beads

Delete this directory and repoint the "Issue / Roadmap Tracking" section of
`AGENTS.md` at your tracker of choice (GitHub Issues, Linear, etc.). Nothing in
the build depends on Beads being present.
