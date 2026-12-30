#!/usr/bin/env bash
# AC-79-15 of specs/flow/spec.md: when the flow is decided and the request is to
# change the flow without a new value, the atdd skill shows the steps of the
# flow, asks one question about what to change, and leaves the settings file as
# it is.
# AC-90-1: the reply shows the steps in a code block, as `flow.sh show` printed
# them.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/live.sh"
. "$root/tests/helpers/setup.sh"
live_begin

setup_sample
decided_flow
commit_sample
before="$(cat "$settings_file")"
run_setup "Change the flow of this project."

if [ "$live_ran" -eq 1 ]; then
  has_steps "AC-79-15: the reply that shows the flow" "$report" "1. interview
2. skill write-requirements
3. atdd
4. commit
5. pr"
  has_steps_block "AC-90-1: the reply that shows the flow" "$report" "$(cd "$proj" && bash "$flow" show)"
  assert_eq "AC-79-15: the question marks in the reply that shows the flow" "1" "$(marks "$report")"
  assert_eq "AC-79-15: the settings file while the question has no answer" "$before" "$(cat "$proj/$settings_file")"
  assert_eq "AC-79-15: the files that the skill wrote while the question has no answer" "" "$(written)"
fi

live_end
