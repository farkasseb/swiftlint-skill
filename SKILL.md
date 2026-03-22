---
name: swiftlint
description: >
  SwiftLint expert: configuration, rules, custom rules, violation fixing.
  Prevents hallucinated rule names, wrong config syntax, glob vs regex
  confusion in included/excluded paths. TRIGGER when: code references
  swiftlint, editing .swiftlint.yml, discussing SwiftLint rules or
  configuration, fixing SwiftLint violations, setting up SwiftLint in a
  project, swiftlint commands in terminal, upgrading SwiftLint version,
  // swiftlint:disable comments in Swift code. DO NOT TRIGGER for: general
  Swift style questions without SwiftLint context, SwiftFormat or
  swift-format, Xcode build settings unrelated to linting.
---

# SwiftLint Expert Guide

SwiftLint | https://realm.github.io/SwiftLint/

Validate rule names and counts against `swiftlint rules` or the repo — not hardcoded numbers in this file.

## CRITICAL: What LLMs Get Wrong

### Rule Names
**Never invent rule identifiers.** Validate against `references/rules.md`. Common hallucinations: `force_optional` (doesn't exist — it's `force_unwrapping`), `unnecessary_cast` (doesn't exist), `avoid_force_unwrap` (doesn't exist).

### Deprecated Commands
The `autocorrect` **subcommand** was removed. Use `swiftlint --fix` or `swiftlint lint --fix`. The `--autocorrect` flag still works as a deprecated alias for `--fix`, but always prefer `--fix`.

### Glob vs Regex Confusion (The #1 Config Error)
These are **two different pattern systems** in the same config file:
- **Top-level** `included`/`excluded`: **glob patterns** — `Sources/**/*.swift`, `Pods`
- **Custom rule** `included`/`excluded`: **regex patterns** — `".*Tests.*"`, `"Sources/.+\\.swift"`
- **Custom rule** `regex` field: **NSRegularExpression** — use `.*\\.swift$`, NEVER `*.swift`

### Rule Selection Mutual Exclusivity
- `only_rules` **cannot be combined** with `opt_in_rules` or `disabled_rules` — SwiftLint errors
- `analyzer_rules` **CAN** coexist with `only_rules` (separate system)
- When using `only_rules` and you have custom rules: include `custom_rules` in the `only_rules` list

### Custom Rule Constraints
- `match_kinds` and `excluded_match_kinds` **cannot coexist** in the same custom rule

### Inline Disable Syntax
Correct: `// swiftlint:disable rule_id`
Wrong: `// swiftlint-disable`, `/* swiftlint:disable */`, `# swiftlint:disable`

### SPM Plugin URL
Use `https://github.com/SimplyDanny/SwiftLintPlugins` (NOT the main SwiftLint repo). The main repo works but causes significant build overhead.

### Analyzer Rules
- Run via `swiftlint analyze`, NOT `swiftlint lint`
- **Require** `--compiler-log-path xcodebuild.log` or `--compile-commands compile_commands.json` (errors without them)
- Configured via `analyzer_rules:` key, NOT `opt_in_rules:`
- Only 5 exist: `capture_variable`, `explicit_self`, `typesafe_array_init`, `unused_declaration`, `unused_import`

### Nested Configs
**Disabled entirely when `--config` is passed** on the command line. See `references/configuration.md` for full nesting rules.

### File Paths
SwiftLint uses **positional arguments** for file paths: `swiftlint lint path/to/file.swift`
There is NO `--path` flag.

### Format Flag
`--format` only works together with `--fix`. It reformats via SourceKit (same as Xcode's formatter).

### `--fix` on Non-Compiling Code
SwiftLint is designed to analyze **valid, compilable** source code. Running `--fix` on non-compiling code can produce unexpected results or break code further.

### Custom Rule Regex Flags
Custom rule `regex` patterns use NSRegularExpression with `.anchorsMatchLines` and `.dotMatchesLineSeparators` options by default. This means `.` matches newlines — patterns like `.*` will span across lines. Use `[^\n]*` if you want single-line matching.

### Top-Level `included` Overrides CLI Paths
When `included` is set in `.swiftlint.yml`, command-line directory arguments are effectively ignored — SwiftLint resolves the configured globs instead. This is a common surprise when users pass paths on the CLI but get unexpected results.

## Routing Table

| Need | Where |
|------|-------|
| Rule name validation, browsing all rules by category | Read `references/rules.md` |
| Installation, CLI commands, config setup, nested configs, custom rules, baselines, per-rule config | Read `references/configuration.md` |
| Claude Code hooks, git pre-commit, Xcode build phase | Read `references/hooks.md` |
| Full documentation for a specific rule | `https://realm.github.io/SwiftLint/{identifier}.html` |
| Browse all rules online | `https://realm.github.io/SwiftLint/rule-directory.html` |
| List rules from CLI | `swiftlint rules` |

## Inline Disable/Enable Syntax

```swift
// swiftlint:disable force_cast              // disable for rest of file
// swiftlint:enable force_cast               // re-enable

// swiftlint:disable:next force_cast         // next line only
let x = foo as! Bar

let y = foo as! Bar // swiftlint:disable:this force_cast  // this line only

let z = foo as! Bar
// swiftlint:disable:previous force_cast     // previous line only

// swiftlint:disable all                     // disable ALL rules
```

**Best practice**: Prefer `:next`, `:this`, or `:previous` over blanket `// swiftlint:disable` — the `blanket_disable_command` rule (enabled by default) flags blanket disables.

**Meta-rules** that lint your disable comments:
- `blanket_disable_command` (D) — flags `// swiftlint:disable` without `:next`/`:this`/`:previous`
- `superfluous_disable_command` — flags disables where the rule wouldn't have triggered
- `invalid_swiftlint_command` (D) — flags malformed swiftlint comments

## Rule Lookup

**Never invent rule identifiers.** Read `references/rules.md` for the complete catalog with status (D=default, O=opt-in, A=analyzer) and deprecated aliases.

- Full docs for any rule: `https://realm.github.io/SwiftLint/{identifier}.html`
- CLI listing: `swiftlint rules`
- Validate counts against `swiftlint rules` or the repo — not hardcoded numbers in this skill
