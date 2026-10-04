#!/usr/bin/env python3
"""Regenerate references/rules.md from a SwiftLint source checkout.

Usage:
    git clone --depth 1 --branch <tag> https://github.com/realm/SwiftLint.git /tmp/SwiftLint
    python3 scripts/generate-rules.py /tmp/SwiftLint > references/rules.md
    python3 scripts/generate-rules.py /tmp/SwiftLint --check-binary "$(command -v swiftlint)" > references/rules.md

With --check-binary, the generated metadata (identifier, default/opt-in/analyzer,
kind, correctable) must match that executable's `swiftlint rules` table exactly,
or the script exits non-zero without printing the catalog. Build or download the
binary from the same tag.
"""
import argparse
import re
import subprocess
import sys
from pathlib import Path

CORE_RULES = {
    # Registered in SwiftLintCore/SwiftLintFramework, not under Rules/.
    "custom_rules": ("D", "style", False, []),
    "superfluous_disable_command": ("D", "lint", False, []),
}
RULES_DIR = "Source/SwiftLintBuiltInRules/Rules"


def strip_comments(text: str) -> str:
    text = re.sub(r"/\*.*?\*/", "", text, flags=re.S)
    return re.sub(r"(?m)//.*$", "", text)


def parse_rule(path: Path):
    """Return (identifier, status, kind, fixable, aliases) for a rule file, or None."""
    code = strip_comments(path.read_text())
    decl = re.search(r"(?:struct|class)\s+(\w+Rule)\s*:\s*([^{]+)\{", code)
    ident = re.search(r'identifier:\s*"([a-z_]+)"', code)
    if not decl or not ident:
        return None
    # Conformances from the declaration and from `extension <RuleType>: ...` blocks.
    lists = [decl.group(2)] + re.findall(rf"extension\s+{decl.group(1)}\s*:\s*([^{{]+)\{{", code)
    conformances = {c.strip() for group in lists for c in group.split(",")}
    macro = re.search(r"@SwiftSyntaxRule\(([^)]*)\)", code)
    macro_args = macro.group(1) if macro else ""
    if "AnalyzerRule" in conformances:
        status = "A"
    elif "OptInRule" in conformances or re.search(r"optIn:\s*true", macro_args):
        status = "O"
    else:
        status = "D"
    fixable = bool(
        conformances & {"CorrectableRule", "SubstitutionCorrectableRule", "SwiftSyntaxCorrectableRule"}
        or re.search(r"(correctable|explicitRewriter):\s*true", macro_args)
    )
    kind = re.search(r"kind:\s*\.(\w+)", code)
    alias_list = re.search(r"deprecatedAliases:\s*\[([^\]]*)\]", code)
    aliases = re.findall(r'"([a-z_]+)"', alias_list.group(1)) if alias_list else []
    return ident.group(1), status, kind.group(1) if kind else "?", fixable, aliases


def collect(root: Path) -> dict:
    rules_dir = root / RULES_DIR
    if not rules_dir.is_dir():
        sys.exit(f"error: {rules_dir} not found; pass the root of a SwiftLint checkout")
    rules = {}
    for path in sorted(rules_dir.rglob("*.swift")):
        parsed = parse_rule(path)
        if not parsed:
            continue
        if parsed[0] in rules:
            sys.exit(f"error: duplicate rule identifier {parsed[0]!r} in {path}")
        rules[parsed[0]] = parsed[1:]
    if not rules:
        sys.exit(f"error: no rules found under {rules_dir}")
    for ident, meta in CORE_RULES.items():
        if ident in rules:
            sys.exit(f"error: core rule {ident!r} also found under {RULES_DIR}")
        rules[ident] = meta
    return rules


def binary_rules(binary: str) -> dict:
    out = subprocess.run([binary, "rules"], capture_output=True, text=True, check=True).stdout
    table = {}
    for line in out.splitlines():
        cells = [c.strip() for c in line.strip().strip("|").split("|")]
        if len(cells) < 7 or cells[0] == "identifier" or not re.fullmatch(r"[a-z_]+", cells[0]):
            continue
        ident, opt_in, correctable, _enabled, kind, analyzer = cells[:6]
        status = "A" if analyzer == "yes" else "O" if opt_in == "yes" else "D"
        table[ident] = (status, kind, correctable == "yes")
    if not table:
        sys.exit(f"error: could not parse `{binary} rules` output")
    return table


def check(rules: dict, binary: str) -> None:
    expected = binary_rules(binary)
    generated = {ident: meta[:3] for ident, meta in rules.items()}
    problems = [f"only in source: {i}" for i in sorted(generated.keys() - expected.keys())]
    problems += [f"only in binary: {i}" for i in sorted(expected.keys() - generated.keys())]
    problems += [
        f"{i}: source {generated[i]} != binary {expected[i]}"
        for i in sorted(generated.keys() & expected.keys())
        if generated[i] != expected[i]
    ]
    if problems:
        print("\n".join(problems), file=sys.stderr)
        sys.exit(f"error: {len(problems)} mismatch(es) against {binary}")


def version_label(root: Path) -> str:
    for cmd in (["git", "-C", str(root), "describe", "--tags", "--exact-match"],
                ["git", "-C", str(root), "rev-parse", "--short", "HEAD"]):
        result = subprocess.run(cmd, capture_output=True, text=True)
        if result.returncode == 0 and result.stdout.strip():
            return result.stdout.strip()
    sys.exit(f"error: {root} is not a git checkout; cannot label the catalog version")


def render(rules: dict, version: str, checked: bool) -> str:
    counts = {s: sum(1 for m in rules.values() if m[0] == s) for s in "DOA"}
    width = max(len(r) for r in rules) + 2
    lines = [
        "# SwiftLint rule catalog",
        "",
        f"Generated from SwiftLint {version} source by `scripts/generate-rules.py`"
        + (" and checked against that release's `swiftlint rules` output" if checked else "")
        + ". Do not edit by hand.",
        "",
        f"{len(rules)} rules: {counts['D']} default (D), {counts['O']} opt-in (O), "
        f"{counts['A']} analyzer (A, run with `swiftlint analyze`). "
        "`fix` means the rule supports correction: `swiftlint lint --fix` for lint rules, "
        "`swiftlint analyze --fix` for analyzer rules. Deprecated aliases still resolve but should be renamed.",
        "",
        "If the installed SwiftLint differs, trust `swiftlint rules` (or `swiftlint rules <id>` for one rule's "
        "options) over this file. Online docs: `https://realm.github.io/SwiftLint/<identifier>.html`.",
        "",
        "```",
    ]
    for ident in sorted(rules):
        status, kind, fixable, aliases = rules[ident]
        line = f"{ident:<{width}}{status}  {kind:<12}{'fix' if fixable else '   '}"
        if aliases:
            line += f"  alias: {', '.join(aliases)}"
        lines.append(line.rstrip())
    lines.append("```")
    return "\n".join(lines)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("source", type=Path, help="root of a SwiftLint git checkout")
    parser.add_argument("--check-binary", metavar="SWIFTLINT", help="swiftlint executable to compare against")
    args = parser.parse_args()
    rules = collect(args.source)
    if args.check_binary:
        check(rules, args.check_binary)
    print(render(rules, version_label(args.source), bool(args.check_binary)))


if __name__ == "__main__":
    main()
