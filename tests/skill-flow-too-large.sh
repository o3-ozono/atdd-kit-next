#!/usr/bin/env bash
# AC-83-11 and AC-83-16 of specs/flow/spec.md: the request asks for three
# changes that do not depend on each other. The flow skill stops at the step
# `interview`, changes no file, and shows the tasks that the request splits into.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/live.sh"
. "$root/tests/helpers/flowskill.sh"
live_begin

flow_sample
write_rules "$rule_merge"
set_flow none none none commit
finish_sample
run_flow 'Fix the typo "reciept" in README.md, add a discount of 10 percent for orders of 5 or more items to total(items) in receipt.py, and add a script that sends the receipt of an order by email.'

if [ "$live_ran" -eq 1 ]; then
  untouched "AC-83-11"
  if skill_calls | grep -Fxq 'atdd-kit:atdd'; then
    fail "AC-83-11: the run calls the atdd skill"
  else
    pass
  fi
  lower="$(printf '%s' "$report" | tr 'A-Z' 'a-z')"
  for word in typo discount email; do
    assert_contains "AC-83-11: the report names the task" "$lower" "$word"
  done
  report_line "AC-83-16: the report" "Flow: stopped at interview"
fi

live_end
