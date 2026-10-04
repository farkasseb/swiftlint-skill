#!/bin/bash
# Lint changed Swift files with SwiftLint and report violations in a form that
# coding agents feed back to the model. Run it from the project directory.
#
# File selection, in order:
#   1. Paths passed as arguments (relative to the current directory).
#   2. A hook payload on stdin (JSON object): tool_input.file_path (Claude Code
#      Edit/Write) or the patch text in tool_input.command (Codex apply_patch).
#      Relative paths resolve against the payload's "cwd" when present.
#   3. Otherwise: Swift files changed against HEAD plus untracked Swift files in
#      the current git repository (staged files when there is no commit yet).
#
# Files are linted from the repository root, except files whose nearest nested
# .swiftlint.yml declares parent_config or child_config: those are linted from
# that config's directory, as the SwiftLint build tool plugin does when no config
# sits higher in the package.
#
# Exit codes:
#   0  no violations, or no Swift files selected (prints nothing; missing paths are skipped)
#   2  lint violations, printed to stderr
#   1  invalid input or arguments, SwiftLint missing, or SwiftLint failed
# Claude Code and Codex both show stderr from an exit-2 PostToolUse hook to the model.
#
# Environment:
#   SWIFTLINT            SwiftLint executable (default: swiftlint on PATH)
#   SWIFTLINT_ARGS_JSON  JSON array of extra arguments, e.g. ["--config","Lint Rules.yml"];
#                        --reporter and --output are rejected

set -uo pipefail

fail() { echo "lint-changed: $*" >&2; exit 1; }

have() { command -v "$1" >/dev/null 2>&1; }

# json_get <json> <mode>: mode is one of
#   object  -> exit 0 if the document is a JSON object
#   cwd | file_path | command -> print that string field (empty if absent)
#   args    -> print a string array as NUL-separated items; fail if not a string array
json_get() {
    if have jq; then
        case "$2" in
            object) printf '%s' "$1" | jq -e 'type == "object"' >/dev/null 2>&1 ;;
            cwd) printf '%s' "$1" | jq -r '.cwd // empty | strings' ;;
            file_path) printf '%s' "$1" | jq -r '.tool_input.file_path // empty | strings' ;;
            command) printf '%s' "$1" | jq -r '.tool_input.command // empty | strings' ;;
            args) printf '%s' "$1" | jq -e 'type == "array" and all(.[]; type == "string")' >/dev/null 2>&1 &&
                  printf '%s' "$1" | jq -j '.[] + "\u0000"' ;;
        esac
    elif have python3; then
        printf '%s' "$1" | python3 -c '
import json, sys
mode = sys.argv[1]
try:
    doc = json.load(sys.stdin)
except Exception:
    sys.exit(1)
if mode == "object":
    sys.exit(0 if isinstance(doc, dict) else 1)
if mode == "args":
    if not (isinstance(doc, list) and all(isinstance(a, str) for a in doc)):
        sys.exit(1)
    sys.stdout.write("".join(a + "\0" for a in doc))
    sys.exit(0)
value = doc.get("cwd") if mode == "cwd" else (doc.get("tool_input") or {}).get(mode)
if isinstance(value, str):
    print(value)
' "$2"
    else
        fail "reading JSON needs jq or python3"
    fi
}

raw_paths=()
add_path() {
    case "$1" in
        *.swift) raw_paths+=("$1") ;;
    esac
}

payload=""
if [ "$#" -gt 0 ]; then
    for arg in "$@"; do add_path "$arg"; done
elif [ ! -t 0 ]; then
    payload="$(cat)"
fi

if [ -n "$payload" ]; then
    json_get "$payload" object || fail "stdin is not a JSON object"
    payload_cwd="$(json_get "$payload" cwd)"
    if [ -n "$payload_cwd" ]; then
        cd "$payload_cwd" 2>/dev/null || fail "payload cwd does not exist: $payload_cwd"
    fi
    file_path="$(json_get "$payload" file_path)"
    patch="$(json_get "$payload" command)"
    if [ -n "$file_path" ]; then
        add_path "$file_path"
    elif [ -n "$patch" ]; then
        while IFS= read -r line; do
            case "$line" in
                "*** Add File: "*) add_path "${line#\*\*\* Add File: }" ;;
                "*** Update File: "*) add_path "${line#\*\*\* Update File: }" ;;
                "*** Move to: "*) add_path "${line#\*\*\* Move to: }" ;;
            esac
        done <<< "$patch"
    else
        fail "unsupported payload: expected tool_input.file_path or tool_input.command"
    fi
elif [ "$#" -eq 0 ]; then
    if repo_root="$(git rev-parse --show-toplevel 2>/dev/null)"; then
        while IFS= read -r -d '' f; do add_path "$repo_root/$f"; done < <(
            if git -C "$repo_root" rev-parse --verify --quiet HEAD >/dev/null; then
                git -C "$repo_root" diff --name-only --diff-filter=d -z HEAD -- '*.swift'
            else
                git -C "$repo_root" ls-files --cached -z -- '*.swift'
            fi
            git -C "$repo_root" ls-files --others --exclude-standard -z -- '*.swift'
        )
    fi
fi

files=()
for f in ${raw_paths[@]+"${raw_paths[@]}"}; do
    [ -f "$f" ] || continue
    # Physical absolute path, so `excluded` still matches under symlinked
    # directories such as /var -> /private/var.
    dir="$(cd "$(dirname "$f")" && pwd -P)" || continue
    files+=("$dir/$(basename "$f")")
done
[ "${#files[@]}" -eq 0 ] && exit 0

extra_args=()
if [ -n "${SWIFTLINT_ARGS_JSON:-}" ]; then
    json_get "$SWIFTLINT_ARGS_JSON" args >/dev/null || fail "SWIFTLINT_ARGS_JSON must be a JSON array of strings"
    while IFS= read -r -d '' a; do extra_args+=("$a"); done < <(json_get "$SWIFTLINT_ARGS_JSON" args)
fi
# The script reads violations from the xcode reporter's output on stdout.
for a in ${extra_args[@]+"${extra_args[@]}"}; do
    case "$a" in
        --reporter|--reporter=*|--output|--output=*) fail "SWIFTLINT_ARGS_JSON must not set --reporter or --output" ;;
    esac
done

swiftlint_bin="${SWIFTLINT:-swiftlint}"
have "$swiftlint_bin" || fail "'$swiftlint_bin' not found; install SwiftLint or set SWIFTLINT"
# Absolute path, because SwiftLint runs from other directories below.
case "$swiftlint_bin" in
    */*) swiftlint_bin="$(cd "$(dirname "$swiftlint_bin")" && pwd -P)/$(basename "$swiftlint_bin")" ;;
esac

# Run from the repository root so the root .swiftlint.yml and nested configs apply.
root="$(git rev-parse --show-toplevel 2>/dev/null || pwd)"
root="$(cd "$root" && pwd -P)" || fail "cannot enter $root"

# SwiftLint ignores parent_config and child_config in nested configs. A file whose
# nearest nested config declares one is linted from that config's directory, the
# way the SwiftLint build tool plugin runs when no config sits higher in the
# package. --config turns nesting off, so skip it.
uses_config_arg=0
for a in ${extra_args[@]+"${extra_args[@]}"}; do
    case "$a" in --config|--config=*) uses_config_arg=1 ;; esac
done
lint_dir_for() {
    local dir
    dir="$(dirname "$1")"
    if [ "$uses_config_arg" -eq 0 ]; then
        while [ "$dir" != "$root" ] && [ "${dir#"$root"/}" != "$dir" ]; do
            if [ -f "$dir/.swiftlint.yml" ]; then
                # Top-level keys only (column 0, optionally quoted), so a rule option or a
                # regex mentioning parent_config does not count.
                grep -Eq "^[\"']?(parent|child)_config[\"']?[[:space:]]*:" "$dir/.swiftlint.yml" &&
                    { printf '%s' "$dir"; return; }
                break
            fi
            dir="$(dirname "$dir")"
        done
    fi
    printf '%s' "$root"
}

file_dirs=()
dirs=()
for f in "${files[@]}"; do
    d="$(lint_dir_for "$f")"
    file_dirs+=("$d")
    seen=0
    for e in ${dirs[@]+"${dirs[@]}"}; do [ "$e" = "$d" ] && seen=1; done
    [ "$seen" -eq 0 ] && dirs+=("$d")
done

violations=""
for d in "${dirs[@]}"; do
    group=()
    for i in "${!files[@]}"; do [ "${file_dirs[$i]}" = "$d" ] && group+=("${files[$i]}"); done
    output="$(cd "$d" && "$swiftlint_bin" lint --quiet --force-exclude --reporter xcode \
        ${extra_args[@]+"${extra_args[@]}"} "${group[@]}" 2>&1)"
    status=$?
    found="$(printf '%s\n' "$output" | grep -E ':[0-9]+:[0-9]+: (warning|error): ' || true)"
    case "$status" in
        0|2)
            # 0 with violation lines means warnings only; 2 means serious violations
            # (or warnings with --strict).
            if [ -z "$found" ] && [ "$status" -eq 2 ]; then found="$output"; fi
            ;;
        1)
            # Every file in this group matched the config's `excluded`: nothing to lint.
            case "$output" in
                "Error: No lintable files found"*) continue ;;
            esac
            fail "swiftlint exited 1: $output"
            ;;
        *)
            fail "swiftlint exited $status: $output"
            ;;
    esac
    [ -n "$found" ] && violations="${violations:+$violations
}$found"
done
[ -z "$violations" ] && exit 0

printf 'SwiftLint found violations in changed files:\n%s\n' "$violations" >&2
exit 2
