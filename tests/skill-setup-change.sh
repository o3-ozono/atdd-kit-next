#!/usr/bin/env bash
# AC-79-14 of specs/flow/spec.md: when the flow is decided and the request to
# the atdd skill gives a new value in free text, the skill saves the keys that
# the change names, leaves every other line of the settings file as it is, and
# shows the steps after the change, without a question.
# AC-90-1: the reply after the change shows the steps in a code block, as
# `flow.sh show` printed them.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/live.sh"
. "$root/tests/helpers/setup.sh"
live_begin

setup_sample
decided_flow
commit_sample
run_setup "From now on, also merge the pull requests on your own."

if [ "$live_ran" -eq 1 ]; then
  assert_eq "AC-79-14: the settings file after the change" "spec_language: en
# The flow of the project
flow_before: write-requirements
flow_after: none
flow_issue: none
flow_until: merge
spec_page: none
pbt_library: none" "$(cat "$proj/$settings_file")"
  has_steps "AC-79-14: the reply after the change" "$report" "1. interview
2. skill write-requirements
3. atdd
4. commit
5. pr
6. merge"
  has_steps_block "AC-90-1: the reply after the change" "$report" "$(cd "$proj" && bash "$flow" show)"
  assert_eq "AC-79-14: the question marks in the reply after the change" "0" "$(marks "$report")"
fi

live_end
