# Configuration

SwiftLint reads `.swiftlint.yml` from the working directory. Nested `.swiftlint.yml` files in subdirectories refine it for the files beneath them.

## Top-level keys

```
disabled_rules  opt_in_rules  only_rules  analyzer_rules  custom_rules
included  excluded  reporter  cache_path  swiftlint_version  warning_threshold
allow_zero_lintable_files  strict  lenient  baseline  write_baseline  check_for_updates
parent_config  child_config  remote_timeout  remote_timeout_if_cached  indentation
<rule_identifier>: per-rule options
```

`enabled_rules` is a deprecated alias for `opt_in_rules`. Values can use `${ENV_VAR}`. `swiftlint_version` only warns on a mismatch; it does not fail the run.

## Rule selection

Use one of two modes:

```yaml
# Defaults plus adjustments (usual)
disabled_rules: [todo]
opt_in_rules: [force_unwrapping, empty_count]   # or [all]
analyzer_rules: [unused_import]
```

```yaml
# Allowlist (excludes opt_in_rules and disabled_rules)
only_rules: [force_cast, line_length, custom_rules]
analyzer_rules: [unused_import]
```

On the command line, `--only-rule <id>` and `--enable-all-rules` override the YAML selection.

## Paths

```yaml
included: [Sources, Tests]            # globs
excluded: [Pods, "**/Generated/**"]   # globs
```

SwiftLint does not skip `.build`; in a SwiftPM package, add it to `excluded` or dependency checkouts get linted. `excluded` is not applied to file paths passed explicitly unless you add `--force-exclude`. If every path passed is excluded, the run fails with "No lintable files found" unless the config sets `allow_zero_lintable_files: true`.

## Custom rules

```yaml
custom_rules:
  no_print:
    regex: "\\bprint\\s*\\("          # regular expression
    name: "No print"
    message: "Use Logger instead of print"
    severity: warning                  # warning | error
    match_kinds: [identifier]          # or excluded_match_kinds, never both
    included: "Sources/.+\\.swift"     # regular expression, not a glob
    excluded: ".*Tests.*"
```

Valid `match_kinds`: `argument`, `attribute.builtin`, `attribute.id`, `buildconfig.id`, `buildconfig.keyword`, `comment`, `comment.mark`, `comment.url`, `doccomment`, `doccomment.field`, `identifier`, `keyword`, `number`, `objectliteral`, `parameter`, `placeholder`, `string`, `string_interpolation_anchor`, and `typeidentifier`.

## Nested, parent, and remote configs

- The config in the working directory is the root. For each file, SwiftLint merges the nearest `.swiftlint.yml` between the file and the working directory into it; at most one nested config applies per file. `--config` turns nesting off.
- `parent_config: path-or-URL` adds a lower-priority base and `child_config: path` a higher-priority override. A parent's `included` and `excluded` paths stay relative to the parent file.
- `parent_config` and `child_config` inside a nested config are ignored without a warning. Per-target files such as `Tests/.swiftlint.yml` containing only `parent_config: ../../tests.swiftlint.yml` work only when that directory is the working directory:
  - SwiftLintBuildToolPlugin runs SwiftLint from the topmost directory with a `.swiftlint.yml` between the target and the package or Xcode project directory, so these files apply in builds only when no `.swiftlint.yml` sits higher inside the package or project.
  - On the command line, `cd` into the directory, pass `--config <file>`, or set `BUILD_WORKSPACE_DIRECTORY=<dir>` and pass absolute file paths.
  - From the repository root, the target gets the root config.
- The plugin does not read configs above the package directory. In a package below the repository root, a target without a `.swiftlint.yml` of its own lints with SwiftLint's defaults; add one with `parent_config` pointing up.
- When configs merge, the child wins. A child's `opt_in_rules` add to a parent's `only_rules`; a child's `only_rules` replaces the parent's selection. Child `excluded` paths remove parent `included` paths and vice versa. The effective `warning_threshold` is the lower of the two.
- A remote parent is cached in `.swiftlint/RemoteConfigCache/` in the working directory, and SwiftLint adds that path to `.gitignore` there. If the URL fails, the cache is used; with no cache, SwiftLint warns that it falls back to the default configuration, and a directory run loses the local config too. Tune the waits with `remote_timeout` and `remote_timeout_if_cached`.

## Per-rule options

```yaml
force_cast: error                  # severity only
line_length: 140                   # warning threshold
type_body_length: [300, 400]       # [warning, error]
identifier_name:
  min_length: {warning: 3, error: 2}
  excluded: [id, x, y]
```

Run `swiftlint rules <id>` to see a rule's options and current values, and `swiftlint rules --default-config` for all defaults.

## Baselines

```bash
swiftlint lint --write-baseline .swiftlint-baseline.json   # snapshot existing violations
swiftlint lint --baseline .swiftlint-baseline.json         # report only new ones
swiftlint baseline report .swiftlint-baseline.json         # list what a baseline contains
swiftlint baseline compare .swiftlint-baseline.json --other-baseline new.json  # violations in new.json but not in the original
```

`baseline:` and `write_baseline:` in the config work like the flags. Use baselines to adopt SwiftLint in an existing codebase or to upgrade without a wave of new failures.

- A violation matches when its file, rule, message and line text match; line numbers don't matter, so edits above it keep it suppressed. An added copy of a baselined line is reported.
- Files inside the working directory are stored with paths relative to it, so the same baseline works in another checkout with the same layout. Write and use it from the same directory, usually the repository root; from any other directory, including a target directory the plugin runs from, those entries match nothing.
- In 0.65.1, a violation on line 1 is stored without its line text and reappears when lines are inserted above it.
- Baselines written by 0.64.0 to 0.65.0 store `file://` URLs, which 0.65.1 does not match; regenerate them. Baselines from 0.63.x and earlier still match.

## Upgrade notes since 0.63

| Version | Change |
|---|---|
| 0.63.0 | `redundant_self_in_closure` renamed to `redundant_self` (old name is an alias; `only_in_closures: false` widens it). New rules: `unneeded_escaping`, `unneeded_throws_rethrows`, `multiline_call_arguments`. |
| 0.63.1 | `--disable-sourcekit` flag. |
| 0.63.3 | New rules: `invisible_character` (default, error severity), `redundant_final`, `variable_shadowing`, `legacy_uigraphics_function`, `discouraged_default_parameter`. `pattern_matching_keywords` reports more cases; `indentation_width` fixes false positives and gains an optional alignment check, so its hit count shifts. |
| 0.64.0 | An explicit `force_unwrapping.ignored_literal_argument_functions` list now replaces the five built-in defaults instead of adding to them. `optional_data_string_conversion`: `allow_implicit_init` renamed to `include_implicit_init` (old name still accepted, with a warning). Baselines are written with `file://` paths. |
| 0.65.1 | New default rule `legacy_swiftui_aspect_ratio`. `opening_brace.allow_multiline_func` removed (now an invalid-key warning); use `ignore_multiline_function_signatures`. Baseline paths are relative again. |

Read the full notes at https://github.com/realm/SwiftLint/releases before upgrading. After upgrading, run `swiftlint lint` once and fix configuration warnings first; they usually point to renamed options.

## Reporters

`swiftlint reporters` lists them. Common choices are `xcode` (the default), `json`, `github-actions-logging`, `sarif`, `junit`, `checkstyle`, and `gitlab`. Select one with `--reporter <id>` or `reporter:` in the config; `--output file` writes the report to a file.

## Compiler and formatter overlap

- **Formatting.** swift-format ships in the Xcode toolchain (`xcrun swift-format`). Its default lint rules overlap SwiftLint style rules: for example, `OrderedImports` overlaps `sorted_imports`, `UseShorthandTypeNames` overlaps `syntactic_sugar`, and `DoNotUseSemicolons` overlaps `trailing_semicolon`. If a project runs both, assign each concern to one tool so the two don't fight.
- **Compiler warnings.** Swift 6.4 (Xcode 27) warns about unused throwing `Task`s (diagnostic group `NoUseUnstructuredThrowingTask`); Swift 6.3 does not. This duplicates the opt-in `unhandled_throwing_task`. Enable the SwiftLint rule only if the compiler check isn't available.
- **Warnings as errors.** The compiler's `-Werror <group>` and `-Wwarning <group>` (SE-0443) control severity per diagnostic group. `--strict` makes SwiftLint fail on any warning.
