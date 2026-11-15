# Integration

## Swift Package Manager and Xcode plugins

```swift
// Package.swift
.package(url: "https://github.com/SimplyDanny/SwiftLintPlugins", from: "0.65.1"),

.target(
    name: "App",
    plugins: [.plugin(name: "SwiftLintBuildToolPlugin", package: "SwiftLintPlugins")]
)
```

- In Xcode, add the same URL under File > Add Package Dependencies, then add `SwiftLintBuildToolPlugin` in the target's Build Phases.
- `SwiftLintCommandPlugin` runs on demand: `swift package swiftlint`. It always declares write access, so every non-interactive run, plain lint included, needs `swift package --allow-writing-to-package-directory swiftlint` (or SwiftPM's `--disable-sandbox`). Without `--target <name>` or explicit paths it lints the whole package directory, `.build/checkouts` included, and `--fix` rewrites dependency sources; exclude `.build` in the config.
- In CI, `xcodebuild` needs `-skipPackagePluginValidation` (or trusting the plugin once) to run package plugins.
- The plugin runs SwiftLint from the topmost directory with a `.swiftlint.yml` between the target and the package or project directory, so a per-target config applies only when no `.swiftlint.yml` sits higher inside the package or project; see "Nested, parent, and remote configs" in `configuration.md`.
- `swift build` hides SwiftLint's output when the prebuild command succeeds, so a warning-only run prints nothing and exits 0; a run with an error fails the build and prints all its violations. Xcode and `xcodebuild` show warnings.
- When the SwiftLint prebuild command fails, SwiftPM prints the whole process environment in the error and stores it under `.build/plugins/`. Keep secrets out of the environment of plugin builds, in CI too.

## Xcode run script (without the plugin)

```bash
if command -v swiftlint >/dev/null 2>&1; then
    swiftlint lint --quiet
else
    echo "warning: SwiftLint not installed"
fi
```

- Xcode started from the Dock uses its launch environment, whose `PATH` normally lacks `/opt/homebrew/bin`; with Homebrew on Apple silicon, add `export PATH="$PATH:/opt/homebrew/bin"` first. `xcodebuild` from a shell inherits the shell's `PATH`.
- New Xcode projects set `ENABLE_USER_SCRIPT_SANDBOXING = YES` (the build-setting default is NO, so generated projects may differ). Under the sandbox SwiftLint cannot read the config or the sources; the build log shows `The file “.swiftlint.yml” couldn’t be opened because you don’t have permission to view it. – Falling back to default configuration` and `No lintable files found`. Turn sandboxing off for the target, or declare inputs.
- To lint only declared inputs, use `--use-script-input-files` (reads `SCRIPT_INPUT_FILE_n`) or `--use-script-input-file-lists` (reads `.xcfilelist` files). Declare `.swiftlint.yml` and any parent configs as inputs too: without them SwiftLint silently lints with its default rules, with only a configuration warning.

## Git pre-commit hook

Save as `.git/hooks/pre-commit` and make it executable:

```bash
#!/bin/bash
# .git/hooks/pre-commit: lint staged Swift files and block the commit on any violation.
command -v swiftlint >/dev/null 2>&1 || { echo "pre-commit: swiftlint not found, skipping lint" >&2; exit 0; }
files=()
while IFS= read -r -d '' f; do files+=("$f"); done < <(git diff --cached --name-only --diff-filter=d -z -- '*.swift')
[ "${#files[@]}" -eq 0 ] && exit 0
output="$(swiftlint lint --quiet --strict --force-exclude "${files[@]}" 2>&1)"
status=$?
case "$output" in "Error: No lintable files found"*) exit 0 ;; esac  # only excluded files staged
[ -n "$output" ] && printf '%s\n' "$output" >&2
exit "$status"
```

- `--strict` makes warnings block the commit.
- The hook handles paths with spaces and ignores deleted files and files matched by the config's `excluded`.
- It lints the working-tree copy of each staged file, so partially staged changes are linted as they are on disk.

With the [pre-commit](https://pre-commit.com) framework, use `repo: https://github.com/realm/SwiftLint` with hook `id: swiftlint` and `rev` set to a release tag. The hook builds SwiftLint from source on first use, which takes several minutes.

## CI

```bash
swiftlint lint --strict --reporter github-actions-logging   # annotations on GitHub pull requests
swiftlint lint --reporter sarif --output swiftlint.sarif    # code-scanning upload
```

## Coding-agent post-edit hook

`scripts/lint-changed.sh` works as the post-edit command for any agent when the repository has no lint command of its own. Invoke it by its absolute installed path from the project's working directory.

- **Input.** It takes file paths as arguments, or reads a hook payload on stdin, or falls back to Swift files changed in git. Without a commit yet, it uses staged files. Git selection works from any subdirectory of the repository.
- **Exit codes.** 0 with no output: clean, or no Swift files selected. 2: violations, printed to stderr. 1: invalid input, SwiftLint missing, or a SwiftLint failure. Paths that do not exist are skipped, so a deleted file never fails.
- **Dependencies.** Reading payloads needs `jq` or `python3`. SwiftLint is looked up only after Swift files are selected, so non-Swift edits never fail on a missing install.
- **Per-target configs.** When a file's nearest nested `.swiftlint.yml` declares `parent_config` or `child_config` as a top-level key, the script lints that file from the config's directory, as the build tool plugin does when no config sits higher in the package; other files are linted from the repository root. `--config` in `SWIFTLINT_ARGS_JSON` turns this off. Files linted from a target directory do not match a baseline written at the root.
- **Environment.** `SWIFTLINT` sets the executable. `SWIFTLINT_ARGS_JSON` passes extra arguments as a JSON array, for example `["--config","Lint Rules.yml"]`; `--reporter` and `--output` are rejected because the script reads the xcode reporter's output.
- **Tests.** `tests/run.sh` in this skill checks these behaviors against a real SwiftLint binary.

Both Claude Code and Codex pass the stderr of an exit-2 `PostToolUse` hook to the model.

**Claude Code** (`.claude/settings.json` or `~/.claude/settings.json`). The payload's `tool_input.file_path` names the edited file:

```json
{
  "hooks": {
    "PostToolUse": [
      {
        "matcher": "Edit|Write",
        "hooks": [
          { "type": "command", "command": "\"$CLAUDE_PROJECT_DIR\"/path/to/swiftlint/scripts/lint-changed.sh" }
        ]
      }
    ]
  }
}
```

**Codex** (`hooks.json` next to `config.toml`, in `~/.codex/` or a trusted project's `.codex/`). File edits arrive as `apply_patch`, which accepts `Edit` and `Write` as matcher aliases. The script reads the file names from the patch text in `tool_input.command`. Codex runs a new or changed hook only after you review and trust it in `/hooks`; until then `codex exec` skips it without a message.

```json
{
  "hooks": {
    "PostToolUse": [
      {
        "matcher": "apply_patch",
        "hooks": [
          { "type": "command", "command": "/absolute/path/to/swiftlint/scripts/lint-changed.sh" }
        ]
      }
    ]
  }
}
```

For other agents, run `scripts/lint-changed.sh` after edits, either through the agent's hook mechanism or as an instruction in its project guidelines.
