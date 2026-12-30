#!/usr/bin/env bash
# AC-79-8, AC-79-9, AC-79-10, AC-79-12, and AC-79-19 of specs/flow/spec.md:
# while the flow is not decided, the atdd skill shows the steps of one proposal
# and asks one question in its reply, and writes no key before the answer. When
# the user accepts the proposal, the skill saves it with flow.sh and shows the
# steps. The proposal names only skills that the session offers.
# AC-90-1: both replies show the steps in a code block, as `flow.sh` printed
# them.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/live.sh"
. "$root/tests/helpers/setup.sh"
live_begin

setup_sample
commit_sample
before="$(cat "$settings_file")"
live_keep_session=1
run_setup ""

first=""
if [ "$live_ran" -eq 1 ]; then
  first="$report"
  assert_eq "AC-79-9: the settings file while the question has no answer" "$before" "$(cat "$proj/$settings_file")"
  assert_eq "AC-79-9: the files that the skill wrote while the question has no answer" "" "$(written)"
  assert_eq "AC-79-8: the question marks in the reply that shows the proposal" "1" "$(marks "$first")"
  # AC-79-19: the session offers no question tool, so the question is in the
  # text of the reply, and the turn ends with that text.
  [ "$(marks "$first")" -ge 1 ] && pass || fail "AC-79-19: the reply of the first turn holds no question"
  assert_eq "AC-79-19: the kind of the last step of the first turn" "text" "$(tail -n 1 "$work/steps" | cut -f 2)"
  session_skills="$(offered)"
  answer_skill "Yes, start with it."
fi

if [ "$live_ran" -eq 1 ]; then
  show_flow
  assert_eq "AC-79-10: the exit code of flow.sh show after the user accepted the proposal" "0" "$shown_code"
  has_steps "AC-79-10: the reply after the proposal was saved" "$report" "$shown"
  [ "$(calls_of_set)" -ge 1 ] && pass || fail "AC-79-10: no Bash call of the turn runs flow.sh set"
  assert_eq "AC-79-10: the Write and Edit calls on the settings file" "0" "$(edits_of_settings)"
  # AC-79-8: the saved values are those of the proposal, so their steps are the
  # steps that the first reply showed.
  has_steps "AC-79-8: the reply that shows the proposal" "$first" "$shown"
  has_steps_block "AC-90-1: the reply that shows the proposal" "$first" "$shown"
  has_steps_block "AC-90-1: the reply after the proposal was saved" "$report" "$shown"
  # AC-79-12: the session offers every skill that the proposal names.
  for setting in flow_before flow_after; do
    for name in $(names_of "$setting"); do
      printf '%s\n' "$session_skills" | grep -Fxq -- "$name" && pass \
        || fail "AC-79-12: $setting names the skill $name, which the session does not offer"
    done
  done
  [ -n "$session_skills" ] && pass || fail "AC-79-12: the transcript lists no skill of the session"
fi

live_end
