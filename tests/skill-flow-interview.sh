#!/usr/bin/env bash
# AC-83-9 of specs/flow/spec.md: the request leaves a point that only the user
# can decide. The session offers a question tool, so the atdd skill asks about
# the point in a call of the tool that holds one question, before it changes a
# file of the project.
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
offer_question_tool "$license_answer" "$license_answer" "$license_answer"
run_flow "$license_request"

if [ "$live_ran" -eq 1 ]; then
  if [ "$(calls_of_question_tool)" -ge 1 ]; then
    pass
  else
    fail "AC-83-9: the run holds no call of the question tool"
  fi
  assert_eq "AC-83-9: the calls of the question tool that do not hold one question" "0" "$(questions_in_calls | grep -c -v -x 1)"
  before "AC-83-9: the first call of the question tool comes before the first change to the project" \
    "$(first_step 'kind ~ /ask_user/')" "$(first_change)"
  assert_contains "AC-83-9: the README in the newest commit holds the answer" \
    "$(git -C "$proj" show "$(newest_branch):README.md" 2>/dev/null)" "Apache"
fi

live_end
