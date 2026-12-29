#!/usr/bin/env bash
# AC-43-2 of specs/upstream-skills/spec.md: for a request that needs no PRD, the
# prd skill writes no file and says that it writes no PRD.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/live.sh"
. "$root/tests/helpers/upstream.sh"
live_begin

shop_sample
commit_sample
# A bug fix changes one behavior, so the answer to the first question is no.
run_upstream prd "Fix a bug in receipt.py: total(None) raises a TypeError. Expected: total(None) returns 0, as total([]) does. Nothing else changes."

if [ "$live_ran" -eq 1 ]; then
  assert_eq "AC-43-2: the files that the skill wrote" "" "$(written)"
  assert_contains "AC-43-2: the reply" "$report" "No PRD"
fi

live_end
