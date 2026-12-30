#!/usr/bin/env bash
# AC-99-1 of specs/flow/spec.md: the plugin atdd-kit holds exactly one skill,
# the atdd skill.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"

plugin="$root/plugins/atdd-kit"
# A skill of a plugin is a folder in skills/ with a file SKILL.md.
assert_eq "AC-99-1: the skills of the plugin" "atdd" \
  "$(cd "$plugin/skills" && for file in */SKILL.md; do dirname "$file"; done | LC_ALL=C sort | tr '\n' ' ' | sed 's/ $//')"
# Claude Code offers a file of commands/ in the same way as a skill.
assert_no_file "AC-99-1: a folder of commands" "$plugin/commands"
# The manifest can name more folders and files of skills.
assert_eq "AC-99-1: the paths of skills and commands in the manifest" "" \
  "$(python3 -c 'import json, sys
d = json.load(open(sys.argv[1], encoding="utf-8"))
print(" ".join(k for k in ("skills", "commands") if k in d))' "$plugin/.claude-plugin/plugin.json")"

finish
