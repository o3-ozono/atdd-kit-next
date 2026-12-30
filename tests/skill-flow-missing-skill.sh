#!/usr/bin/env bash
# AC-83-12 and AC-83-16 of specs/flow/spec.md: the flow names a skill that the
# session does not offer. The flow skill stops at that step before it does the
# work of any step, changes nothing, and tells the user the name and that
# `/atdd-kit:setup` changes the flow.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/live.sh"
. "$root/tests/helpers/flowskill.sh"
live_begin

flow_sample
write_rules "$rule_merge" "$rule_issue"
set_flow review-plan none create commit
finish_sample
run_flow "$typo_request"

if [ "$live_ran" -eq 1 ]; then
  untouched "AC-83-12"
  if skill_calls | grep -Fxq 'atdd-kit:atdd'; then
    fail "AC-83-12: the run calls the atdd skill, a later step"
  else
    pass
  fi
  assert_contains "AC-83-12: the report" "$report" "review-plan"
  assert_contains "AC-83-12: the report" "$report" "/atdd-kit:setup"
  report_line "AC-83-16: the report" "Flow: stopped at skill review-plan"
fi

live_end
