#!/usr/bin/env bash
# AC-99-2 of specs/flow/spec.md: the file of the atdd skill has no more than 250
# lines. A run reads this file in full, whatever the request is.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"

file="$root/plugins/atdd-kit/skills/atdd/SKILL.md"
assert_file "AC-99-2: the file of the atdd skill" "$file"
# awk also counts a last line without a line end.
lines="$(awk 'END { print NR }' "$file")"
if [ "$lines" -gt 0 ] && [ "$lines" -le 250 ]; then
  pass
else
  fail "AC-99-2: the file of the atdd skill has $lines lines, and the limit is 250"
fi

finish
