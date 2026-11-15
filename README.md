# SwiftLint skill

An agent skill for [SwiftLint](https://github.com/realm/SwiftLint). It covers configuration, rule selection, custom rules, baselines, integrations, and fixing violations, and it is designed to stop coding agents from inventing rule names or writing invalid config. It follows the [Agent Skills](https://agentskills.io) format: a `SKILL.md` with `name` and `description` frontmatter, plus `references/` and `scripts/` loaded on demand.

## Scope

- **Covers:** `.swiftlint.yml`, the `swiftlint` CLI, inline disable comments, SPM and Xcode plugins, pre-commit and CI setup, and linting after agent edits.
- **Targets:** SwiftLint 0.65.1. `references/rules.md` is generated from the 0.65.1 source and checked against that release's `swiftlint rules` output.
- **Not for:** SwiftFormat, swift-format, or general Swift style advice.

## Install

Copy or clone this directory into your agent's skills folder, keeping the directory name `swiftlint`:

```bash
git clone https://github.com/farkasseb/swiftlint-skill.git <skills-dir>/swiftlint
```

Common skills folders are `~/.agents/skills`, `~/.claude/skills`, and project-level `.agents/skills` or `.claude/skills`. Check your agent's documentation for the location it reads.

When a repository has no lint command of its own, wire `scripts/lint-changed.sh` into your agent's post-edit hook, using its absolute path. `references/integration.md` has snippets for Claude Code and Codex.

## Layout

```
SKILL.md                     workflow, gotchas, disable syntax, routing
references/rules.md          generated rule catalog (status, kind, fixability, aliases)
references/configuration.md  config keys, rule modes, custom rules, nesting, baselines, upgrades, toolchain overlap
references/integration.md    SPM/Xcode plugins, run script, pre-commit, CI, agent hooks
scripts/lint-changed.sh      lint changed Swift files; exit 0 clean, 2 violations, 1 failure
scripts/generate-rules.py    regenerate references/rules.md from a SwiftLint checkout
tests/run.sh                 regression tests for the scripts and the pre-commit snippet
```

## Tests

`tests/run.sh` needs git, bash, `jq` or `python3`, and a SwiftLint binary (`SWIFTLINT=/path/to/swiftlint`, or `swiftlint` on `PATH`). It runs entirely in a temporary directory, with no network access or credentials.

```bash
tests/run.sh
SWIFTLINT_SOURCE=/tmp/SwiftLint tests/run.sh   # also compares rules.md with that checkout and the binary
```

It covers:

- `lint-changed.sh`: argument, Claude and Codex payload input; exit codes; excluded and non-Swift files; `SWIFTLINT_ARGS_JSON`; git selection from the root, from a subdirectory, and before the first commit; and the `python3` fallback without `jq`.
- The pre-commit hook, extracted verbatim from `references/integration.md` and exercised with real commits.
- `generate-rules.py`: fixtures for comment-only mentions, extension conformances, and missing, empty, or duplicate input, plus the `--check-binary` mismatch check.

Last run: SwiftLint 0.65.1 on macOS (Xcode 27.1 beta and 26.6), 43 checks passed.

## Updating for a new SwiftLint release

```bash
git clone --depth 1 --branch <tag> https://github.com/realm/SwiftLint.git /tmp/SwiftLint
python3 scripts/generate-rules.py /tmp/SwiftLint --check-binary "$(command -v swiftlint)" > references/rules.md
SWIFTLINT_SOURCE=/tmp/SwiftLint tests/run.sh
```

Use a `swiftlint` binary of the same version as the tag. Then update the version line in `SKILL.md` and the upgrade table in `references/configuration.md`.

## Contributing

PRs are welcome. Please include evidence for any change: SwiftLint source, a release note, command output, or a new case in `tests/run.sh`.
