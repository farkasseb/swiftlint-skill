# SwiftLint Hook Setup

**Exact-file mode caveat**: All hooks below lint explicit files (positional args or `--use-script-input-files`). In this mode, SwiftLint bypasses top-level `included` and only partially applies `excluded`. Add `--force-exclude` if you need config excludes to apply.

## Claude Code Post-Edit Hook

Add to your project's `.claude/settings.json` (or user-level `~/.claude/settings.json`):

```json
{
  "hooks": {
    "afterEdit": [
      {
        "matcher": "**/*.swift",
        "command": "swiftlint lint --quiet --reporter json \"$CLAUDE_FILE_PATH\""
      }
    ]
  }
}
```

This runs SwiftLint on each edited `.swift` file and feeds violations back as context. Claude will see the violations and can fix them in subsequent edits.

**Notes:**
- `--quiet` suppresses status messages, showing only violations
- `--reporter json` gives structured output that's easy to parse
- File paths are **positional arguments** (NOT `--path`)
- This is lint-only — does NOT auto-fix. Claude handles fixes.

## Git Pre-Commit Hook

### Using pre-commit framework

Add to `.pre-commit-config.yaml`:
```yaml
repos:
  - repo: https://github.com/realm/SwiftLint
    rev: <version>  # Use desired version; run `pre-commit autoupdate` to update
    hooks:
      - id: swiftlint
```

Then install:
```bash
pre-commit install
```

### Shell Script Hook

Create `.git/hooks/pre-commit`:
```bash
#!/bin/bash
if command -v swiftlint &> /dev/null; then
    git diff --cached --name-only --diff-filter=d -- '*.swift' | while read file; do
        swiftlint lint --quiet "$file"
    done
fi
```

Make executable: `chmod +x .git/hooks/pre-commit`

## Xcode Build Phase (Run Script)

For projects NOT using the SPM Build Tool Plugin, add a Run Script build phase:

### Basic Setup
```bash
if command -v swiftlint &> /dev/null; then
    swiftlint lint --quiet
fi
```

### Incremental Linting (Faster)

Use `--use-script-input-files` to lint only specific files. SwiftLint reads `SCRIPT_INPUT_FILE_COUNT` and `SCRIPT_INPUT_FILE_0`, `SCRIPT_INPUT_FILE_1`, etc. — the same environment variables Xcode sets for [custom script phase input files](http://indiestack.com/2014/12/speeding-up-custom-script-phases/). You can populate these via Xcode's Input Files list in the build phase, or programmatically (e.g., `git diff` to get modified files).

```bash
if command -v swiftlint &> /dev/null; then
    swiftlint lint --use-script-input-files --quiet
fi
```

For file lists instead of individual files, use `--use-script-input-file-lists`. SwiftLint reads `SCRIPT_INPUT_FILE_LIST_COUNT` and `SCRIPT_INPUT_FILE_LIST_0`, etc. — each pointing to a file containing a newline-separated list of paths. Use Xcode's **Input File Lists** (`.xcfilelist`) to provide these.

#### Xcode 15+ Sandbox Consideration
Xcode 15 changed `ENABLE_USER_SCRIPT_SANDBOXING` default to `YES`. If you see `error: Sandbox: swiftlint deny(1) file-read-data`, set `ENABLE_USER_SCRIPT_SANDBOXING` to `NO` for that target.

### With Homebrew Path
```bash
export PATH="$PATH:/opt/homebrew/bin"
if command -v swiftlint &> /dev/null; then
    swiftlint lint --quiet
fi
```

### With Mint
```bash
if command -v mint &> /dev/null; then
    mint run realm/SwiftLint@<version> swiftlint lint --quiet
fi
```

## CI Integration

### GitHub Actions
```yaml
- name: SwiftLint
  run: |
    brew install swiftlint
    swiftlint lint --strict --reporter github-actions-logging
```

The `github-actions-logging` reporter produces annotations directly in PR diffs.

### Fastlane
```ruby
lane :lint do
  swiftlint(
    mode: :lint,
    strict: true,
    reporter: "json",
    output_file: "swiftlint-results.json"
  )
end
```
