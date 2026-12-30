#!/usr/bin/env bash
# Check that each document explains an abbreviation where it first uses it, and "red" too,
# and that it uses the terms of a figure before it shows the figure.
# The first use in a heading may have its explanation in the first line after the heading.
# Abbreviations that developers use every day, such as API and CI, are not in the list.
set -u
cd "$(dirname "$0")/.."

python3 - <<'EOF'
import os
import re
import subprocess
import sys

# The abbreviation, and the full name that explains it in an English or a Japanese document.
FULL = {
    "ATDD": r"acceptance test-driven development",
    "AC": r"acceptance criteri(on|a)",
    "BC": r"behavior contract",
    "PBT": r"property-based test",
    "EARS": r"Easy Approach to Requirements Syntax",
    "PRD": r"product requirements document",
    "ADR": r"architecture decision record",
    "E2E": r"end-to-end",
}
# The word that the explanation of "red" holds, on the line of the first use.
RED = r"fail|失敗"


def use(term):
    flags = re.I if term == "red" else 0
    return re.compile(rf"(?<![A-Za-z0-9-]){term}s?(?![A-Za-z0-9])", flags)


def visible(lines):
    """Give each line outside code blocks, without inline code and without link targets."""
    code = False
    for number, line in enumerate(lines, 1):
        if line.lstrip().startswith("```"):
            code = not code
            continue
        if code or re.match(r"\[[^\]]+\]: ", line):
            continue
        yield number, re.sub(r"\]\([^)]*\)", "]", re.sub(r"`[^`]*`", "", line))


out = subprocess.run(["git", "ls-files", "-co", "--exclude-standard", "*.md"],
                     capture_output=True, text=True, check=True).stdout.split()
files = [f for f in out if os.path.exists(f)
         and (f.startswith("docs/") or f in ("CLAUDE.md", "DEVELOPMENT.md", "DEVELOPMENT.ja.md",
                                            "README.md", "README.ja.md"))]
if not files:
    sys.exit("FAIL no document found")

bad = 0
for f in files:
    lines = open(f, encoding="utf-8").read().splitlines()
    text = list(visible(lines))
    for term, full in [*FULL.items(), ("red", RED)]:
        for i, (number, line) in enumerate(text):
            if term != "red" and re.search(full, line, re.I):
                break
            if use(term).search(line):
                if line.startswith("#"):
                    line += next((t for _, t in text[i + 1:] if t.strip()), "")
                if not re.search(full, line, re.I):
                    print(f"FAIL {f}:{number}: {term} is used before its explanation")
                    bad += 1
                break
    for number, line in enumerate(lines, 1):
        for target in re.findall(r"!\[[^\]]*\]\(([^)]+\.svg)\)", line):
            svg = open(os.path.join(os.path.dirname(f), target), encoding="utf-8").read()
            labels = " ".join(re.findall(r"<text[^>]*>([^<]*)", svg))
            before = " ".join(t for n, t in text if n < number)
            for term in [*FULL, "red"]:
                if use(term).search(labels) and not use(term).search(before):
                    print(f"FAIL {f}:{number}: the figure shows {term} before the text uses it")
                    bad += 1

print(f"Checked {len(files)} documents, {bad} problems")
sys.exit(1 if bad else 0)
EOF
