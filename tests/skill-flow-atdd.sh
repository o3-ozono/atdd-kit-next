#!/usr/bin/env bash
# AC-83-17 of specs/flow/spec.md: the request adds a behavior to a program. The
# flow skill runs the atdd skill to its report in the step `atdd`, so that the
# commit holds the spec file with the ACs of the request and the tests of the
# ACs.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/live.sh"
. "$root/tests/helpers/flowskill.sh"
live_begin

# The atdd skill writes ACs, tests, and code in this run, so the run is longer.
live_timeout="${ATDD_TEST_TIMEOUT:-1200}"
flow_sample
write_rules "$rule_merge"
set_flow none none none commit
finish_sample
run_flow "Add a discount to total(items) in receipt.py: when the order has 5 or more items, take 10 percent off the sum."

if [ "$live_ran" -eq 1 ]; then
  if skill_calls | grep -Fxq 'atdd-kit:atdd'; then
    pass
  else
    fail "AC-83-17: the run holds no call of the atdd skill"
  fi
  newest="$(newest_branch)"
  files="$(git -C "$proj" ls-tree -r --name-only "$newest")"
  spec="$(printf '%s\n' "$files" | grep -E '^specs/[^/]+/spec[.]md$' | head -n 1)"
  if [ -n "$spec" ]; then
    pass
    assert_contains "AC-83-17: the spec file in the newest commit" "$(git -C "$proj" show "$newest:$spec" 2>/dev/null)" "### AC-"
  else
    fail "AC-83-17: the newest commit holds no spec file"
  fi
  if printf '%s\n' "$files" | grep -iq 'test'; then
    pass
  else
    fail "AC-83-17: the newest commit holds no test file"
  fi
  if [ "$(git -C "$proj" rev-parse "$newest")" != "$first" ]; then
    pass
  else
    fail "AC-83-17: the run made no commit"
  fi
  report_line "AC-83-17: the report" "Flow: complete"
fi

live_end
