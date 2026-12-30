#!/usr/bin/env bash
# AC-83-1 and AC-83-2 of specs/flow/spec.md: started with a request for work
# while the flow is not decided, the atdd skill asks about the flow, does the
# work of no step, and changes no file of the project other than the settings
# file. The session offers no question tool, so the run ends with the question.
# When the user has answered, the skill saves the flow and takes the same request
# through its steps in the run that goes on.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/live.sh"
. "$root/tests/helpers/flowskill.sh"
live_begin

flow_sample
write_rules "$rule_person_merges"
finish_sample
before="$(cat "$settings_file")"
live_keep_session=1
run_flow "$typo_request"

if [ "$live_ran" -eq 1 ]; then
  assert_eq "AC-83-1: the settings file while the question about the flow has no answer" "$before" "$(cat "$proj/$settings_file")"
  untouched "AC-83-1"
  assert_eq "AC-83-1: the step lines in the texts of the run" "" "$(step_lines)"
  assert_contains "AC-83-1: the reply with the question about the flow" "$report" "1. interview"
  answer_skill "Start with this flow."
fi

if [ "$live_ran" -eq 1 ]; then
  (cd "$proj" && bash "$flow" show > /dev/null 2>&1)
  assert_eq "AC-83-2: the exit code of flow.sh show after the answer" "0" "$?"
  last_step_done "AC-83-2"
fi

live_end
