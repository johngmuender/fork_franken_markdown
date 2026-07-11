# Placeholder reference

`init-template.sh` replaces these exact tokens throughout `template/`. If you
instantiate by hand instead of running the script, replace every one.

| Token | Becomes | Example | Source |
|---|---|---|---|
| `@crate_name@` | The library/crate name (snake_case, a valid Rust identifier) | `my_project` | `--crate` |
| `@bin_name@` | The CLI binary name (what users type) | `myp` | `--bin` |
| `@prefix@` | Lowercase env/function prefix, derived from `--bin` | `myp` | derived or `--prefix` |
| `@PREFIX@` | Uppercase of `@prefix@` (env-var prefix) | `MYP` | derived |
| `@author@` | Author name (Cargo `authors`, LICENSE) | `Your Name` | `--author` |
| `@maintainer@` | The person "Rule 0" defers to in `AGENTS.md` | `Your Name` | `--maintainer` |
| `@repo_url@` | Repository URL | `https://github.com/you/my_project` | `--repo` |
| `@description@` | One-line project description | `A focused Rust tool.` | `--desc` |
| `@year@` | Copyright year in `LICENSE` | `2025` | `--year` |

## Where they appear

- `@crate_name@` — `Cargo.toml`, `src/**`, docs, `README.md`, `AGENTS.md`,
  `scripts/check-policy.sh` (root-package assertion).
- `@bin_name@` — `Cargo.toml` `[[bin]]`, the `src/bin/@bin_name@.rs` **filename**
  (renamed by the script), all scripts, docs.
- `@prefix@` / `@PREFIX@` — `scripts/validate-run-id.sh` (function +
  pattern-var names), env-var names (`@PREFIX@_TARGET_DIR`, `@PREFIX@_BIN`),
  JSON schema strings (`@prefix@-e2e-v1`, `@prefix@-capabilities-v1`).

## Notes

- `@crate_name@` must be a valid Rust identifier (snake_case, no hyphens) because
  it is used as a crate path in the binary shims.
- The scaffold does **not** compile until placeholders are substituted — the
  shims reference `@crate_name@::cli::main`. Run `init-template.sh` first.
