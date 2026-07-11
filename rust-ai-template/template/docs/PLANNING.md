# Planning & Roadmap Conventions

Substantial work is planned in tracked Markdown before it is coded, and the
plans are kept honest as reality changes. This is deliberate: an AI agent works
best against explicit acceptance criteria, and a written plan is the contract it
is held to.

## Document types

| Doc | Purpose | Lives at |
|---|---|---|
| `docs/ARCHITECTURE.md` | The durable shape of the system: modules, boundaries, invariants | committed |
| `COMPREHENSIVE_PLAN.md` | The north-star plan: mission, phases, non-goals | repo root |
| `docs/<AREA>_PLAN.md` | A focused plan for one subsystem, with acceptance criteria | `docs/` |
| `TODO_<AREA>.md` | Active implementation tracker with a checklist + execution order | repo root |
| `REALITY_CHECK.md` | Reconciles what the README/plans *claim* against what actually ships | repo root |
| `CHANGELOG.md` | User-facing record of what changed, per release | repo root |

Keep only the ones you need. The pattern that matters: **a plan states acceptance
criteria and current state, and is updated — not abandoned — as work lands.**

## The reality-check discipline

The most valuable and most-neglected doc is the reality check. Marketing and
plans drift ahead of implementation; a `REALITY_CHECK.md` (and the automated
`scripts/check-claim-discipline.sh` gate) exists to pull them back. Before
claiming a capability is done:

1. Is there a `capabilities --json` flag set to `available`?
2. Is there a proof artifact (test or gate script) registered in
   `scripts/claims.tsv` that would fail if the capability regressed?
3. Does the README describe it in the present tense only if 1 and 2 hold?

If any answer is no, the capability is *planned*, not *done* — say so.

## Acceptance-criteria shape

A good tracker entry reads like this:

```
N. <Short imperative title>.
   - Context / current state: <where things stand, links to code/beads>
   - Acceptance:
     - <observable, testable condition 1>
     - <observable, testable condition 2>
     - no new dependency / no `unsafe` / stays deterministic (as applicable)
```

Write acceptance criteria as things a gate or test can check, not as vibes.

## Issue tracking (Beads)

This template is pre-wired for [Beads](https://github.com/steveyegge/beads)
(`br`) — a git-native issue tracker whose data lives as JSONL in `.beads/`, so
roadmap state travels with the code and is diff-reviewable. See
`.beads/README.md`. If you prefer GitHub Issues / Linear / etc., delete `.beads/`
and repoint the "Issue / Roadmap Tracking" section of `AGENTS.md`.
