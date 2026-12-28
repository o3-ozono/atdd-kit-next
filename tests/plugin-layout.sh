#!/usr/bin/env bash
# Check the marketplace definition, the plugin manifests, and the skill files:
# the JSON files parse, each plugin entry points to a plugin folder with the same
# name, and each SKILL.md has a name, a description, and existing bundled files.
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


def load(path):
    try:
        with open(path, encoding="utf-8") as f:
            return json.load(f)
    except (OSError, ValueError) as e:
        check(False, f"{path}: cannot read as JSON: {e}")
        return None


market = load(".claude-plugin/marketplace.json") or {}
check(isinstance(market.get("name"), str) and market.get("name"), "marketplace.json: no name")
check(isinstance(market.get("owner"), dict) and market["owner"].get("name"), "marketplace.json: no owner.name")
plugins = market.get("plugins") or []
check(len(plugins) > 0, "marketplace.json: no plugins")

for entry in plugins:
    name = entry.get("name", "")
    source = entry.get("source", "")
    check(bool(name), "marketplace.json: a plugin entry has no name")
    check(isinstance(source, str) and source.startswith("./"), f"{name}: source must be a path that starts with ./")
    if not isinstance(source, str):
        continue
    manifest = load(os.path.join(source, ".claude-plugin", "plugin.json")) or {}
    check(manifest.get("name") == name, f"{name}: plugin.json has the name {manifest.get('name')!r}")
    skills_dir = os.path.join(source, "skills")
    skills = sorted(os.listdir(skills_dir)) if os.path.isdir(skills_dir) else []
    check(len(skills) > 0, f"{name}: no skill under {skills_dir}")
    for skill in skills:
        skill_dir = os.path.join(skills_dir, skill)
        path = os.path.join(skill_dir, "SKILL.md")
        if not os.path.isfile(path):
            check(False, f"{path}: missing")
            continue
        with open(path, encoding="utf-8") as f:
            text = f.read()
        m = re.match(r"---\n(.*?)\n---\n", text, re.S)
        check(m is not None, f"{path}: no frontmatter")
        front = m.group(1) if m else ""
        fname = re.search(r"^name:\s*(.+)$", front, re.M)
        fdesc = re.search(r"^description:\s*(.+)$", front, re.M)
        check(fname is not None and fname.group(1).strip() == skill, f"{path}: name must be {skill}")
        check(fdesc is not None and 0 < len(fdesc.group(1).strip()) <= 1536, f"{path}: description must have 1 to 1536 characters")
        check(text.count("\n") < 500, f"{path}: 500 lines or more")
        for ref in sorted(set(re.findall(r"\$\{CLAUDE_SKILL_DIR\}/([A-Za-z0-9._/-]+)", text))):
            check(os.path.isfile(os.path.join(skill_dir, ref)), f"{path}: refers to {ref}, which does not exist")

for p in problems:
    print(f"FAIL: {p}", file=sys.stderr)
print(f"Checks: {checks}, failed: {len(problems)}")
sys.exit(1 if problems or checks == 0 else 0)
PY
