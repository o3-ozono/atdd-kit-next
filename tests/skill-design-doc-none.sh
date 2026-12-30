#!/usr/bin/env bash
# AC-43-9 of specs/upstream-skills/spec.md: for a task that needs no design
# record, the design-doc skill writes no file and says that it writes none.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/live.sh"
. "$root/tests/helpers/upstream.sh"
live_begin

shop_sample
commit_sample
# No boundary, no data shape, no outside system, nothing hard to reverse, one option.
run_upstream design-doc "Rename the local variable t to subtotal inside total() in receipt.py. Nothing else changes, and nothing else is open."

if [ "$live_ran" -eq 1 ]; then
  assert_eq "AC-43-9: the files that the skill wrote" "" "$(written)"
  assert_contains "AC-43-9: the reply" "$report" "No design record"
fi

live_end
