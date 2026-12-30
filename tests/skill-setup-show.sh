#!/usr/bin/env bash
# AC-79-15 of specs/flow/spec.md: when the flow is decided and the setup skill
# starts without arguments, the skill shows the steps of the flow, asks one
# question about what to change, and leaves the settings file as it is.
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
run_setup ""

if [ "$live_ran" -eq 1 ]; then
  has_steps "AC-79-15: the reply that shows the flow" "$report" "1. interview
2. skill write-requirements
3. atdd
4. commit
5. pr"
  assert_eq "AC-79-15: the question marks in the reply that shows the flow" "1" "$(marks "$report")"
  assert_eq "AC-79-15: the settings file while the question has no answer" "$before" "$(cat "$proj/$settings_file")"
  assert_eq "AC-79-15: the files that the skill wrote while the question has no answer" "" "$(written)"
fi

live_end
