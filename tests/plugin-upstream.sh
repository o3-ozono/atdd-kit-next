#!/usr/bin/env bash
# AC-43-1 of specs/upstream-skills/spec.md: the marketplace definition lists the
# plugin atdd-kit-upstream, and the plugin holds the skills prd and design-doc
# and no other skill.
set -u
cd "$(dirname "$0")/.."

python3 - <<'PY'
import json
import os
import re
import sys

problems = []
checks = 0


def check(ok, message):
    global checks
    checks += 1
    if not ok:
        problems.append(message)


try:
    with open(".claude-plugin/marketplace.json", encoding="utf-8") as f:
        market = json.load(f)
except (OSError, ValueError) as e:
    market = {}
    check(False, f"marketplace.json: cannot read as JSON: {e}")

entries = [p for p in market.get("plugins") or [] if p.get("name") == "atdd-kit-upstream"]
check(len(entries) == 1, f"AC-43-1: marketplace.json lists atdd-kit-upstream {len(entries)} times")
source = entries[0].get("source") if entries else None
check(source == "./plugins/atdd-kit-upstream", f"AC-43-1: the source of atdd-kit-upstream is {source!r}")

skills = os.path.join("plugins", "atdd-kit-upstream", "skills")
folders = sorted(d for d in os.listdir(skills) if os.path.isdir(os.path.join(skills, d))) if os.path.isdir(skills) else []
check(folders == ["design-doc", "prd"], f"AC-43-1: the folders in {skills} are {folders}")

for skill in ("prd", "design-doc"):
    path = os.path.join(skills, skill, "SKILL.md")
    if not os.path.isfile(path):
        check(False, f"AC-43-1: {path} is missing")
        continue
    with open(path, encoding="utf-8") as f:
        text = f.read()
    m = re.match(r"---\n(.*?)\n---\n", text, re.S)
    name = re.search(r"^name:\s*(.+)$", m.group(1), re.M) if m else None
    check(name is not None and name.group(1).strip() == skill, f"AC-43-1: the frontmatter of {path} does not give the name {skill}")

for p in problems:
    print(f"FAIL: {p}", file=sys.stderr)
print(f"Checks: {checks}, failed: {len(problems)}")
sys.exit(1 if problems or checks == 0 else 0)
PY
