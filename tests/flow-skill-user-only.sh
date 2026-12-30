#!/usr/bin/env bash
# AC-83-18 of specs/flow/spec.md: the file of the flow skill holds the line
# `disable-model-invocation: true` in its frontmatter, so that Claude Code lets
# only the user start the skill.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"

file="$root/plugins/atdd-kit/skills/flow/SKILL.md"
assert_file "AC-83-18: the file of the flow skill" "$file"
frontmatter="$(awk 'NR == 1 && $0 == "---" { on = 1; next } on && $0 == "---" { exit } on' "$file" 2>/dev/null)"
if printf '%s\n' "$frontmatter" | grep -Fxq 'disable-model-invocation: true'; then
  pass
else
  fail "AC-83-18: the frontmatter does not hold the line disable-model-invocation: true"
fi
if printf '%s\n' "$frontmatter" | grep -Fxq 'name: flow'; then
  pass
else
  fail "AC-83-18: the frontmatter does not hold the line name: flow"
fi

finish
