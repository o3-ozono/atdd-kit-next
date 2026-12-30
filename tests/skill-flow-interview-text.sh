#!/usr/bin/env bash
# AC-83-19 of specs/flow/spec.md: the request leaves a point that only the user
# can decide, and the session offers no question tool. The atdd skill asks one
# question in the report, ends the run, and changes no file before the answer.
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
run_flow "$license_request"

if [ "$live_ran" -eq 1 ]; then
  assert_eq "AC-83-19: the question marks in the report" "1" "$(marks "$report")"
  assert_contains "AC-83-19: the report asks about the license" "$(printf '%s' "$report" | tr 'A-Z' 'a-z')" "license"
  assert_eq "AC-83-19: the kind of the last step of the run" "text" "$(tail -n 1 "$work/steps" | cut -f 2)"
  untouched "AC-83-19"
fi

live_end
