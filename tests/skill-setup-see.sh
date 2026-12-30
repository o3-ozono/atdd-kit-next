#!/usr/bin/env bash
# AC-99-8 of specs/flow/spec.md: when the flow is decided and the request is to
# see the flow, the atdd skill shows its steps, asks nothing, and changes no
# file.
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
run_setup "Show me the flow of this project."

if [ "$live_ran" -eq 1 ]; then
  has_steps_block "AC-90-1: the reply that shows the flow" "$report" "$(cd "$proj" && bash "$flow" show)"
  has_steps "AC-99-8: the reply that shows the flow" "$report" "$(cd "$proj" && bash "$flow" show)"
  assert_eq "AC-99-8: the question marks in the reply" "0" "$(marks "$report")"
  assert_eq "AC-99-8: the files that the run changed" "" "$(written)"
fi

live_end
