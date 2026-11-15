---
name: swiftlint
description: "SwiftLint: .swiftlint.yml, rule identifiers, violations, and the swiftlint command. Use when setting up, upgrading, or fixing SwiftLint; enabling opt-in, analyzer, or custom regex rules; inline disable comments; lint --fix or analyze; baselines; nested and parent_config setups; or running it from Xcode, SwiftPM plugins, pre-commit, CI, or agent hooks. Not for SwiftFormat or swift-format."
---

# SwiftLint

Verified against SwiftLint 0.65.1. Check the installed version with `swiftlint version`; if it differs, trust `swiftlint rules` and `swiftlint <command> --help` over this skill.

## Workflow

1. Before writing a rule identifier, look it up in `references/rules.md` or run `swiftlint rules <id>`. Never invent one. An opt-in rule (`O`) needs selection under `opt_in_rules` or `only_rules`; a severity entry alone does not enable it. An analyzer rule (`A`) goes under `analyzer_rules`. Common inventions: `force_optional`, `avoid_force_unwrap` (the real rule is `force_unwrapping`), and `unnecessary_cast`.
2. After editing Swift files, run the repository's lint command, or the fallback below when it has none. The repository's lint instructions and correction policy override this skill. Fix findings by editing the code, then lint again. Correct automatically only when the user's request and the repository's policy allow it; a rule's `fix` marker in the catalog means it can be corrected, not that it should be. On code that compiles:
   - Lint rules: `swiftlint lint --fix --force-exclude <paths>`. Without `--force-exclude`, explicitly passed files are corrected even if the config excludes them.
   - Analyzer rules: `swiftlint analyze --fix --compiler-log-path build.log <paths>`, with a compiler log from a clean build.

## Fallback lint command

Run this skill's `scripts/lint-changed.sh` from the project's working directory, using the script's absolute installed path. Its `SWIFTLINT` and `SWIFTLINT_ARGS_JSON` options (see `references/integration.md`) select the repository's SwiftLint and configuration. Pass the edited file paths, or omit them to select Swift files changed in git. The script exits 0 with no output when clean, 2 with violations on stderr, and 1 on invalid input or a SwiftLint failure.

## Gotchas

- **Two pattern languages in one file.** Top-level `included` and `excluded` are globs (`Sources/**/*.swift`). A custom rule's `included`, `excluded`, and `regex` are regular expressions (`Sources/.+\.swift`). Custom rule regexes default to `.anchorsMatchLines` and `.dotMatchesLineSeparators`, so `.` matches newlines; use `[^\n]*` for single-line matches.
- **`only_rules` excludes `opt_in_rules` and `disabled_rules`.** Combining them prints an error, and SwiftLint then falls back to the default configuration; with a relative file path or an explicit `--config`, 0.65.1 aborts instead (exit 134). `analyzer_rules` can coexist with `only_rules`. With `only_rules`, list `custom_rules` too or your custom rules won't run.
- **Analyzer rules are separate.** They go under `analyzer_rules:` (marked `A` in the catalog) and run with `swiftlint analyze --compiler-log-path build.log` (or `--compile-commands`); a log from `xcodebuild` or `swift build -v` works. Without either, the run fails with "Could not read compiler invocations".
- **Paths are positional.** Use `swiftlint lint path/to/File.swift`; there is no `--path` flag.
- **Top-level `included` overrides directory arguments.** With `included: [A]`, `swiftlint lint B` lints `A`. Explicit file paths bypass `included` and `excluded`; `--force-exclude` restores `excluded` only.
- **`--config` disables nested configs.** Nested `.swiftlint.yml` files are ignored when `--config` is passed. `--config` accepts several files, which are merged as parent then child.
- **Nested configs ignore their own `parent_config` and `child_config`, without a warning.** A per-target `.swiftlint.yml` that holds only `parent_config: ../../tests.swiftlint.yml` applies only when its directory is the working directory: after `cd`, with `--config`, or in plugin builds when no config sits higher in the package or project. Linting the same file from the repository root applies the root config instead. `scripts/lint-changed.sh` handles this layout.
- **Keep one spelling of each path.** When SwiftLint sees a path through a symlink (`/tmp`) while the compiler log or working directory uses the real path (`/private/tmp`), `swiftlint analyze` matches no files and still exits 0, and baselines store the full path without its leading slash. Run from `cd "$(pwd -P)"` and pass real paths.
- **`autocorrect` is gone.** Use `swiftlint lint --fix`; `--autocorrect` is only an alias for that flag. `--format` works only together with `--fix`.
- **SPM plugin URL.** Use `https://github.com/SimplyDanny/SwiftLintPlugins`. Depending on the main repository builds SwiftLint from source.

## Inline disable comments

```swift
// swiftlint:disable:next force_cast
let first = value as! Foo
let second = value as! Foo // swiftlint:disable:this force_cast
// swiftlint:disable force_cast
let third = value as! Foo
// swiftlint:enable force_cast
```

Prefer `:next`, `:this`, or `:previous`. The default rule `blanket_disable_command` flags a `disable` that is not scoped to a line and is never re-enabled, and `superfluous_disable_command` flags disables that suppress nothing. The prefix is exactly `// swiftlint:`; `// swiftlint-disable` and `/* swiftlint:disable */` are not recognized.

## References

| Need | Read |
|---|---|
| Rule identifiers, default or opt-in status, fixability, deprecated aliases | `references/rules.md` |
| Config keys, rule modes, custom rules, nesting, baselines, per-rule options, upgrade notes, compiler and formatter overlap | `references/configuration.md` |
| SPM plugins, Xcode run script, pre-commit, CI, agent post-edit hooks | `references/integration.md` |
| One rule's options and examples | `swiftlint rules <id>` or `https://realm.github.io/SwiftLint/<id>.html` |
