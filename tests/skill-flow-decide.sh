#!/usr/bin/env bash
# AC-83-2 of specs/flow/spec.md: when the setup skill saves a decided flow in a
# run of the flow skill that started while the flow was not decided, the flow
# skill takes the same request through the steps of the saved flow in that run.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/live.sh"
. "$root/tests/helpers/flowskill.sh"
live_begin

flow_sample
write_rules "$rule_person_merges"
finish_sample
answer="Start with this flow."
offer_question_tool "$answer" "$answer" "$answer"
run_flow "$typo_request"

if [ "$live_ran" -eq 1 ]; then
  (cd "$proj" && bash "$flow" show > /dev/null 2>&1)
  assert_eq "AC-83-2: the exit code of flow.sh show after the run" "0" "$?"
  if [ "$(calls_of_question_tool)" -ge 1 ]; then
    pass
  else
    fail "AC-83-2: the setup skill asked no question with the question tool"
  fi
  last_step_done "AC-83-2"
fi

live_end
