# SwiftLint Configuration Reference

## Installation

| Method | Command |
|--------|---------|
| **SPM Plugin** (recommended) | Add `https://github.com/SimplyDanny/SwiftLintPlugins` to Package.swift |
| **Homebrew** | `brew install swiftlint` |
| **Mint** | `mint install realm/SwiftLint` |
| **Pre-built .pkg** | Download from [GitHub Releases](https://github.com/realm/SwiftLint/releases) |
| **From source** | `git clone https://github.com/realm/SwiftLint && cd SwiftLint && make install` |

### SPM Build Tool Plugin Setup

```swift
// Package.swift
.package(url: "https://github.com/SimplyDanny/SwiftLintPlugins", from: "<version>")

// In your target:
.target(
    name: "MyApp",
    plugins: [.plugin(name: "SwiftLintBuildToolPlugin", package: "SwiftLintPlugins")]
)
```

### Xcode Package Dependency
Add this URL in Xcode > File > Add Package Dependencies:
```
https://github.com/SimplyDanny/SwiftLintPlugins
```

## Common CLI Commands

```bash
swiftlint lint                                  # Lint current directory
swiftlint --fix                                 # Auto-fix correctable violations
swiftlint --fix --only-rule trailing_whitespace  # Fix only one rule
swiftlint analyze --compiler-log-path build.log  # Run analyzer rules (requires build log!)
swiftlint rules                                  # List all rules with status
swiftlint lint --reporter json                   # JSON output for tooling
swiftlint lint --reporter github-actions-logging # GitHub Actions annotations
swiftlint --strict                               # Treat warnings as errors
swiftlint --lenient                              # Treat errors as warnings
swiftlint lint --config custom.yml               # Use specific config (DISABLES nested configs!)
swiftlint --fix --format                         # Fix + reformat via SourceKit
swiftlint lint --use-script-input-files          # Use Xcode input file env vars
swiftlint lint path/to/file.swift                # Lint specific file (positional arg, NOT --path)
swiftlint lint --force-exclude path/to/file.swift # Apply excludes even for exact path matches
```

## Configuration File

SwiftLint looks for `.swiftlint.yml` in the current directory, then walks up the directory tree.

### Rule Selection Modes

**Mode 1: Default + Adjustments** (recommended)
```yaml
disabled_rules:
  - trailing_whitespace
  - force_cast

opt_in_rules:
  - force_unwrapping
  - empty_count
  - closure_spacing

# Analyzer rules are separate — can coexist with any mode
analyzer_rules:
  - unused_import
  - unused_declaration
```

**Mode 2: Explicit Allowlist** (CANNOT combine with disabled_rules or opt_in_rules)
```yaml
only_rules:
  - force_cast
  - line_length
  - trailing_whitespace
  - custom_rules        # REQUIRED if you use custom rules!

# analyzer_rules CAN coexist with only_rules
analyzer_rules:
  - unused_import
```

**Mode 3: Enable Everything**
```yaml
opt_in_rules:
  - all                 # Enables ALL opt-in rules

disabled_rules:         # Then selectively disable
  - no_magic_numbers
  - explicit_acl

analyzer_rules:
  - all                 # Enable ALL analyzer rules
```

### Precedence
```
--enable-all-rules CLI flag (highest, lint command only)
  ↓
--only-rule CLI flag
  ↓
only_rules in YAML (exclusive with opt_in/disabled)
  ↓
analyzer_rules + opt_in_rules (additive on top of defaults)
  ↓
disabled_rules (subtractive)
  ↓
Built-in defaults (lowest)
```

## Path Configuration

### CRITICAL: Two Different Pattern Systems

**Top-level `included`/`excluded`** use **glob patterns**:
```yaml
included:
  - Sources
  - Tests
  - "Sources/**/*.swift"

excluded:
  - Carthage
  - Pods
  - "**/*Generated*"
  - Sources/Deprecated
```

**Custom rule `included`/`excluded`** use **regex patterns** (NSRegularExpression):
```yaml
custom_rules:
  my_rule:
    regex: "print\\("
    included: "Sources/.+\\.swift"       # REGEX, not glob!
    excluded: ".*Tests.*"                # REGEX, not glob!
```

Do NOT mix these up. `Sources/**/*.swift` is valid as a top-level glob but invalid as a custom rule regex.

## Custom Rules Schema

```yaml
custom_rules:
  # Optional: set default execution mode for ALL custom rules
  default_execution_mode: swiftsyntax    # swiftsyntax | sourcekit

  no_print_statements:
    regex: "\\bprint\\s*\\("             # REQUIRED — NSRegularExpression (NOT glob)
    name: "No Print Statements"          # Display name (optional)
    message: "Use Logger instead of print" # Violation message (default: "Regex matched")
    severity: warning                    # warning | error (default: warning)
    capture_group: 0                     # 0-based regex group index (default: 0)
    match_kinds:                         # Include ONLY these syntax kinds
      - identifier                       # (mutually exclusive with excluded_match_kinds!)
    # excluded_match_kinds:              # Exclude these syntax kinds
    #   - comment
    #   - string
    included: "Sources/.+\\.swift"       # REGEX path filter (string or array)
    excluded: ".*Tests.*"                # REGEX path filter (string or array)
    execution_mode: swiftsyntax          # swiftsyntax | sourcekit | default
```

**Regex flags**: Patterns use `.anchorsMatchLines` and `.dotMatchesLineSeparators` by default.
This means `.` matches newlines! Use `[^\n]*` instead of `.*` for single-line matching.

### Valid `match_kinds` values
`argument`, `attribute.builtin`, `attribute.id`, `buildconfig.id`, `buildconfig.keyword`, `comment`, `comment.mark`, `comment.url`, `doccomment`, `doccomment.field`, `identifier`, `keyword`, `number`, `objectliteral`, `parameter`, `placeholder`, `string`, `string_interpolation_anchor`, `typeidentifier`

## Nested / Multi-Layered Configurations

### Automatic Nesting (Directory Hierarchy)
SwiftLint walks up from each file's directory toward the root config. It uses the **first** nested `.swiftlint.yml` it finds as a child config. Key rules:
- **At most one nested config is merged per file** (the first found walking up)
- Files in other subtrees use the main config or their own nearest nested config
- A `.swiftlint.yml` that was already referenced via `child_config:` is NOT treated as a nested config
- `parent_config`/`child_config` references inside nested configs are **ignored**
- **Nesting is disabled entirely when `--config` is passed** on the command line

### Explicit Parent/Child References
```yaml
# In your main .swiftlint.yml:
parent_config: Base/.swiftlint_base.yml     # Lower priority (base rules)
child_config: .swiftlint_refinement.yml      # Higher priority (overrides)
```

### Remote Configs
```yaml
parent_config: https://myteamserver.com/our-base-swiftlint-config.yml
remote_timeout: 2.0                    # Seconds to wait for download
remote_timeout_if_cached: 1.0          # Seconds if cached version exists
```
Remote configs cannot reference local configs (only remote → remote or local → remote).

### Merging Rules
- Child config takes priority in conflicts
- Included paths: `(parent.included - child.excluded) + child.included`
- Excluded paths: `(parent.excluded - child.included) + child.excluded`
- `warning_threshold`: minimum of parent and child (most restrictive wins)

### Pattern: Test Target Overrides
```
ProjectRoot/
├── .swiftlint.yml              # Main config (strict rules)
└── Tests/
    └── .swiftlint.yml          # Test overrides (relax some rules)
```

Tests/.swiftlint.yml:
```yaml
disabled_rules:
  - force_unwrapping
  - force_cast
  - force_try

opt_in_rules:
  - quick_discouraged_focused_test
  - balanced_xctest_lifecycle
```

## Baselines (Version Migration)

Baselines let you snapshot existing violations and only flag new ones.

### Upgrade Workflow
```bash
# 1. Before upgrading, snapshot current violations
swiftlint --write-baseline baseline.json

# 2. Upgrade SwiftLint (e.g., update Homebrew or SPM version)
brew upgrade swiftlint

# 3. Lint with baseline — only NEW violations are shown
swiftlint --baseline baseline.json

# 4. Fix new violations, then update baseline
swiftlint --write-baseline baseline.json
```

### Adopting SwiftLint in a Large Codebase
```bash
# Snapshot all existing violations
swiftlint --write-baseline baseline.json

# CI runs with baseline — zero existing violations shown
swiftlint --baseline baseline.json

# Gradually fix violations and update baseline over time
```

## Per-Rule Configuration

### Severity Only
```yaml
force_cast: error               # Change severity
force_try: warning
```

### Warning + Error Thresholds
```yaml
line_length: 120                # Single value = warning threshold

line_length:                    # Dictionary form
  warning: 120
  error: 200
  ignores_urls: true
  ignores_function_declarations: false
  ignores_comments: true

type_body_length:
  - 300                         # Array form: [warning, error]
  - 400
```

### Naming Rules
```yaml
identifier_name:
  min_length:
    warning: 3
    error: 2
  max_length:
    warning: 40
    error: 60
  excluded:
    - id
    - x
    - y
  allowed_symbols:
    - _

type_name:
  min_length: 3
  max_length: 45
  excluded:
    - T
```

## Reporter Types

| Identifier | Description |
|------------|-------------|
| `xcode` | Default — Xcode-compatible format |
| `json` | JSON output (good for tooling) |
| `csv` | Comma-separated values |
| `checkstyle` | Checkstyle XML |
| `codeclimate` | Code Climate JSON |
| `emoji` | Emoji-decorated output |
| `github-actions-logging` | GitHub Actions annotations |
| `gitlab` | GitLab Code Quality JSON |
| `html` | HTML report |
| `junit` | JUnit XML |
| `markdown` | Markdown table |
| `relative-path` | Relative paths (useful for CI) |
| `sarif` | SARIF 2.1.0 JSON |
| `sonarqube` | SonarQube generic issue format |
| `summary` | Summary statistics |

## Complete YAML Key Reference

All valid top-level keys in `.swiftlint.yml`:
```
disabled_rules            opt_in_rules            only_rules
analyzer_rules            included                excluded
reporter                  cache_path              swiftlint_version
warning_threshold         allow_zero_lintable_files
strict                    lenient
baseline                  write_baseline
parent_config             child_config
remote_timeout            remote_timeout_if_cached
indentation               check_for_updates
custom_rules              <any_rule_identifier>
```

Plus `enabled_rules` (deprecated alias for `opt_in_rules`).

Environment variables can be used in config values: `${SOME_VARIABLE}`.
