#!/bin/bash
# Regression tests for the swiftlint skill's scripts and hook snippet.
# Needs git, bash, jq or python3, and a SwiftLint binary (SWIFTLINT or swiftlint on PATH).
# No network access or credentials are used; everything runs in a temporary directory.
#
# Usage:
#   tests/run.sh
#   SWIFTLINT_SOURCE=/path/to/SwiftLint-checkout tests/run.sh   # also checks rules.md against source + binary
set -uo pipefail

skill="$(cd "$(dirname "$0")/.." && pwd)"
lint_changed="$skill/scripts/lint-changed.sh"
generator="$skill/scripts/generate-rules.py"
swiftlint_bin="${SWIFTLINT:-$(command -v swiftlint || true)}"
if [ -z "$swiftlint_bin" ] || ! [ -x "$swiftlint_bin" ]; then
    echo "SwiftLint not found. Install it or set SWIFTLINT=/path/to/swiftlint." >&2
    exit 1
fi
export SWIFTLINT="$swiftlint_bin"
echo "SwiftLint $("$swiftlint_bin" version)"

work="$(mktemp -d)"
trap 'rm -Rf "$work"' EXIT
passed=0
failed=0

# check <name> <expected-exit> <stderr-must-contain|-> <command...>
check() {
    local name="$1" expected="$2" needle="$3"
    shift 3
    local err="$work/stderr" rc
    "$@" >"$work/stdout" 2>"$err"
    rc=$?
    if [ "$rc" -ne "$expected" ]; then
        echo "FAIL $name: exit $rc, expected $expected"; sed 's/^/     /' "$err" | head -5
        failed=$((failed + 1)); return
    fi
    if [ "$needle" != "-" ] && ! grep -q -- "$needle" "$err"; then
        echo "FAIL $name: stderr lacks \"$needle\""; sed 's/^/     /' "$err" | head -5
        failed=$((failed + 1)); return
    fi
    if [ "$expected" -eq 0 ] && [ -s "$work/stdout" ]; then
        echo "FAIL $name: printed to stdout on success"
        failed=$((failed + 1)); return
    fi
    echo "ok   $name"
    passed=$((passed + 1))
}

new_repo() {
    rm -Rf "$1"
    mkdir -p "$1"
    git -C "$1" init -q
    git -C "$1" config user.email test@example.com
    git -C "$1" config user.name test
    git -C "$1" config commit.gpgsign false
}

json_payload() { python3 -c 'import json, sys; print(json.dumps(json.loads(sys.argv[1])))' "$1"; }

echo "== lint-changed.sh"
repo="$work/app"
new_repo "$repo"
mkdir -p "$repo/Sources/Sub Dir" "$repo/Generated"
printf 'excluded:\n  - Generated\n' >"$repo/.swiftlint.yml"
printf 'disabled_rules:\n  - force_cast\n' >"$repo/Lint Rules.yml"
printf 'let clean = 1\n' >"$repo/Sources/Clean.swift"
git -C "$repo" add -A && git -C "$repo" commit -qm init
printf 'let value = foo as! Int\n' >"$repo/Sources/Sub Dir/Bad File.swift"
printf 'let value = foo as! Int\n' >"$repo/Generated/Gen.swift"
printf 'let value = 1 \n' >"$repo/Sources/Warn.swift"

cd "$repo" || exit 1
check "arg with spaces, error violation" 2 "force_cast" "$lint_changed" "Sources/Sub Dir/Bad File.swift" </dev/null
check "arg, clean file" 0 - "$lint_changed" Sources/Clean.swift </dev/null
check "arg, warning only" 2 "trailing_whitespace" "$lint_changed" Sources/Warn.swift </dev/null
check "arg, excluded file only" 0 - "$lint_changed" Generated/Gen.swift </dev/null
check "arg, non-Swift file needs no SwiftLint" 0 - env SWIFTLINT=/nonexistent "$lint_changed" README.md </dev/null
check "arg, Swift file with SwiftLint missing" 1 "not found" env SWIFTLINT=/nonexistent "$lint_changed" Sources/Clean.swift </dev/null

claude="$(json_payload "{\"cwd\": \"$repo\", \"tool_name\": \"Edit\", \"tool_input\": {\"file_path\": \"$repo/Sources/Sub Dir/Bad File.swift\"}}")"
check "Claude Edit payload" 2 "force_cast" bash -c 'printf "%s" "$1" | "$2"' _ "$claude" "$lint_changed"
relative="$(json_payload "{\"cwd\": \"$repo\", \"tool_input\": {\"file_path\": \"Sources/Warn.swift\"}}")"
check "payload with relative path and cwd" 2 "trailing_whitespace" bash -c 'cd / && printf "%s" "$1" | "$2"' _ "$relative" "$lint_changed"
nonswift="$(json_payload "{\"cwd\": \"$repo\", \"tool_input\": {\"file_path\": \"$repo/README.md\"}}")"
check "payload for non-Swift file" 0 - bash -c 'printf "%s" "$1" | SWIFTLINT=/nonexistent "$2"' _ "$nonswift" "$lint_changed"
patch=$'*** Begin Patch\n*** Update File: Sources/Warn.swift\n@@\n+x\n*** Add File: Sources/Clean.swift\n+let clean = 1\n*** End Patch'
codex="$(python3 -c 'import json, sys; print(json.dumps({"cwd": sys.argv[1], "tool_name": "apply_patch", "tool_input": {"command": sys.argv[2]}}))' "$repo" "$patch")"
check "Codex apply_patch payload" 2 "Warn.swift" bash -c 'printf "%s" "$1" | "$2"' _ "$codex" "$lint_changed"
check "malformed JSON payload" 1 "not a JSON object" bash -c 'printf "{not json" | "$1"' _ "$lint_changed"
check "unsupported payload shape" 1 "unsupported payload" bash -c 'printf "{\"tool_input\": {}}" | "$1"' _ "$lint_changed"

nojq="$work/nojq-bin"
mkdir -p "$nojq"
for tool in git python3 cat grep head dirname basename; do ln -sf "$(command -v "$tool")" "$nojq/$tool"; done
check "Claude payload without jq (python3 fallback)" 2 "force_cast" \
    bash -c 'printf "%s" "$1" | PATH="$3" "$2"' _ "$claude" "$lint_changed" "$nojq"

check "SWIFTLINT_ARGS_JSON keeps a spaced config name" 0 - \
    env SWIFTLINT_ARGS_JSON='["--config","Lint Rules.yml"]' "$lint_changed" "Sources/Sub Dir/Bad File.swift" </dev/null
check "SWIFTLINT_ARGS_JSON not an array" 1 "JSON array" \
    env SWIFTLINT_ARGS_JSON='"--strict"' "$lint_changed" Sources/Clean.swift </dev/null
check "SwiftLint usage error maps to 1" 1 "exited 64" \
    env SWIFTLINT_ARGS_JSON='["--no-such-flag"]' "$lint_changed" Sources/Clean.swift </dev/null

check "git fallback from repository root" 2 "Bad File.swift" bash -c '"$1" </dev/null' _ "$lint_changed"
check "git fallback from a subdirectory" 2 "Bad File.swift" bash -c 'cd "Sources/Sub Dir" && "$1" </dev/null' _ "$lint_changed"

fresh="$work/fresh"
new_repo "$fresh"
printf 'let value = foo as! Int\n' >"$fresh/Staged.swift"
git -C "$fresh" add Staged.swift
check "git fallback before the first commit (staged file)" 2 "Staged.swift" bash -c 'cd "$2" && "$1" </dev/null' _ "$lint_changed" "$fresh"
clean_repo="$work/clean"
new_repo "$clean_repo"
printf 'let clean = 1\n' >"$clean_repo/Clean.swift"
git -C "$clean_repo" add -A && git -C "$clean_repo" commit -qm init
check "git fallback with nothing changed" 0 - bash -c 'cd "$2" && "$1" </dev/null' _ "$lint_changed" "$clean_repo"

echo "== lint-changed.sh with per-target parent_config files"
ptr="$work/pointers"
new_repo "$ptr"
mkdir -p "$ptr/Feature/Sources" "$ptr/Feature/Tests" "$ptr/Plain"
printf 'opt_in_rules:\n  - force_unwrapping\n' >"$ptr/.swiftlint.yml"
printf 'parent_config: ./.swiftlint.yml\ndisabled_rules:\n  - force_cast\n  - force_unwrapping\n' >"$ptr/tests.swiftlint.yml"
printf 'parent_config: ../../.swiftlint.yml\n' >"$ptr/Feature/Sources/.swiftlint.yml"
printf 'parent_config: ../../tests.swiftlint.yml\n' >"$ptr/Feature/Tests/.swiftlint.yml"
printf 'disabled_rules:\n  - force_cast\n' >"$ptr/Plain/.swiftlint.yml"
printf 'let value: Int? = 1\nlet forced = value!\nlet cast = value as! Int\n' >"$ptr/Feature/Tests/Test File.swift"
printf 'let value: Int? = 1\nlet forced = value!\n' >"$ptr/Feature/Sources/Source.swift"
cp "$ptr/Feature/Tests/Test File.swift" "$ptr/Plain/Plain.swift"
cd "$ptr" || exit 1
check "test target's parent_config applies" 0 - "$lint_changed" "Feature/Tests/Test File.swift" </dev/null
check "sources target inherits the root opt-in" 2 "force_unwrapping" "$lint_changed" Feature/Sources/Source.swift </dev/null
check "mixed targets: only the sources file is reported" 0 - bash -c \
    '"$1" "Feature/Tests/Test File.swift" Feature/Sources/Source.swift 2>&1 </dev/null | grep -q "Test File" && exit 1; exit 0' _ "$lint_changed"
check "nested config without parent_config merges with root" 2 "force_unwrapping" "$lint_changed" Plain/Plain.swift </dev/null
check "--config turns pointer handling off" 2 "force_cast" \
    env SWIFTLINT_ARGS_JSON='["--config",".swiftlint.yml"]' "$lint_changed" "Feature/Tests/Test File.swift" </dev/null
printf '"parent_config": ../../tests.swiftlint.yml\n' >"$ptr/Feature/Tests/.swiftlint.yml"
check "quoted parent_config key is detected" 0 - "$lint_changed" "Feature/Tests/Test File.swift" </dev/null
printf 'custom_rules:\n  no_pointer:\n    regex: "parent_config: x"\n    message: m\n' >"$ptr/Feature/Sources/.swiftlint.yml"
check "parent_config inside a rule is not a pointer" 2 "force_unwrapping" "$lint_changed" Feature/Sources/Source.swift </dev/null
check "SWIFTLINT_ARGS_JSON cannot replace the reporter" 1 "must not set --reporter" \
    env SWIFTLINT_ARGS_JSON='["--reporter","json"]' "$lint_changed" Feature/Sources/Source.swift </dev/null
ln -s "$swiftlint_bin" "$ptr/local-swiftlint"
check "relative SWIFTLINT path works from target directories" 2 "force_unwrapping" \
    env SWIFTLINT=./local-swiftlint "$lint_changed" "Feature/Tests/Test File.swift" Feature/Sources/Source.swift </dev/null
cd "$repo" || exit 1

echo "== pre-commit hook (extracted from references/integration.md)"
hook_repo="$work/hook"
new_repo "$hook_repo"
mkdir -p "$hook_repo/Sources/Sub Dir" "$hook_repo/Generated"
printf 'excluded:\n  - Generated\n' >"$hook_repo/.swiftlint.yml"
awk '/^```bash$/ { block = ""; inside = 1; next }
     /^```$/ && inside { if (block ~ /pre-commit/) { printf "%s", block; exit } inside = 0; next }
     inside { block = block $0 "\n" }' "$skill/references/integration.md" >"$hook_repo/.git/hooks/pre-commit"
chmod +x "$hook_repo/.git/hooks/pre-commit"
grep -q "swiftlint lint" "$hook_repo/.git/hooks/pre-commit" || { echo "FAIL could not extract the hook"; failed=$((failed + 1)); }
hook_path="$(dirname "$swiftlint_bin"):$PATH"
commit() { git -C "$hook_repo" add -A && PATH="$hook_path" git -C "$hook_repo" commit -qm "$1"; }
printf 'let clean = 1\n' >"$hook_repo/Sources/Sub Dir/Clean File.swift"
check "hook allows a clean file with spaces" 0 - commit clean
printf 'let value = 1 \n' >"$hook_repo/Sources/Warn.swift"
check "hook blocks a warning (--strict)" 1 "trailing_whitespace" commit warn
printf 'let value = 1\n' >"$hook_repo/Sources/Warn.swift"
check "hook allows the fix" 0 - commit fixed
printf 'let value = foo as! Int\n' >"$hook_repo/Generated/Gen.swift"
check "hook allows an excluded file" 0 - commit generated
printf '# notes\n' >"$hook_repo/README.md"
check "hook allows a commit without Swift files" 0 - commit docs
git -C "$hook_repo" rm -q Sources/Warn.swift
check "hook allows a deletion" 0 - bash -c 'PATH="$1" git -C "$2" commit -qm deletion' _ "$hook_path" "$hook_repo"
check "hook skips when swiftlint is missing" 0 "not found" \
    bash -c 'PATH=/usr/bin:/bin git -C "$1" commit -q --allow-empty -m empty' _ "$hook_repo"

echo "== generate-rules.py"
fixture="$work/SwiftLintFixture"
rules="$fixture/Source/SwiftLintBuiltInRules/Rules/Lint"
mkdir -p "$rules"
git -C "$fixture" init -q
cat >"$rules/DemoRule.swift" <<'EOF'
// Mentions AnalyzerRule, CorrectableRule and optIn: true only in comments.
/* struct FakeRule: AnalyzerRule { identifier: "fake_rule" } */
@SwiftSyntaxRule
struct DemoRule: Rule {
    static let description = RuleDescription(identifier: "demo_rule", name: "Demo", description: "", kind: .lint)
}
EOF
cat >"$rules/OptDemoRule.swift" <<'EOF'
struct OptDemoRule: Rule {
    static let description = RuleDescription(identifier: "opt_demo_rule", name: "Opt", description: "", kind: .style)
}
extension OptDemoRule: OptInRule {}
extension OptDemoRule: CorrectableRule {}
EOF
git -C "$fixture" add -A && git -C "$fixture" -c user.email=t@example.com -c user.name=t commit -qm fixture
check "generator ignores conformances in comments" 0 - \
    bash -c 'python3 "$1" "$2" | grep -Eq "^demo_rule +D  lint *$"' _ "$generator" "$fixture"
check "generator reads conformances from extensions" 0 - \
    bash -c 'python3 "$1" "$2" | grep -Eq "^opt_demo_rule +O  style +fix$"' _ "$generator" "$fixture"
check "generator rejects a missing rules directory" 1 "not found" python3 "$generator" "$work/nowhere"
empty="$work/EmptyFixture"
mkdir -p "$empty/Source/SwiftLintBuiltInRules/Rules"
check "generator rejects an empty rules directory" 1 "no rules found" python3 "$generator" "$empty"
cp "$rules/DemoRule.swift" "$rules/DemoRuleCopy.swift"
check "generator rejects duplicate identifiers" 1 "duplicate rule identifier" python3 "$generator" "$fixture"
rm "$rules/DemoRuleCopy.swift"
check "generator --check-binary rejects a mismatching source" 1 "mismatch" \
    python3 "$generator" "$fixture" --check-binary "$swiftlint_bin"

if [ -n "${SWIFTLINT_SOURCE:-}" ]; then
    check "rules.md matches source and binary" 0 - bash -c \
        'python3 "$1" "$2" --check-binary "$3" | diff -q - "$4" >/dev/null' _ "$generator" "$SWIFTLINT_SOURCE" "$swiftlint_bin" "$skill/references/rules.md"
else
    echo "skip rules.md comparison (set SWIFTLINT_SOURCE to a SwiftLint checkout of the same version)"
fi

echo "$passed passed, $failed failed"
[ "$failed" -eq 0 ]
