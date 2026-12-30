#!/usr/bin/env bash
# AC-79-11 and AC-79-16 of specs/flow/spec.md: when the user answers the
# proposal of the setup skill with a change, the skill saves the proposal with
# that change and asks nothing more. When it saves merge as the last step, it
# tells the user that Claude Code can stop the merge of a pull request that no
# person approved, and where the user approves a stopped merge.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/live.sh"
. "$root/tests/helpers/setup.sh"
live_begin

setup_sample
commit_sample
live_keep_session=1
run_setup ""
if [ "$live_ran" -eq 1 ]; then
  assert_eq "AC-79-11: the files that the skill wrote before the answer" "" "$(written)"
  answer_skill "Change one thing: go on to the merge on your own."
fi

if [ "$live_ran" -eq 1 ]; then
  show_flow
  assert_eq "AC-79-11: the exit code of flow.sh show after the answer" "0" "$shown_code"
  assert_eq "AC-79-11: the value of flow_until after the answer" "merge" "$(setting flow_until)"
  assert_eq "AC-79-11: the question marks in the reply after the answer" "0" "$(marks "$report")"
  assert_contains "AC-79-16: the reply after merge was saved" "$report" "/permissions"
  printf '%s' "$report" | grep -qi 'approv' && pass || fail "AC-79-16: the reply after merge was saved does not speak of approving"
fi

live_end
