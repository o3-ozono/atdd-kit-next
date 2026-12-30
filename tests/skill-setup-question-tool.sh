#!/usr/bin/env bash
# AC-79-18 of specs/flow/spec.md: when the session offers a question tool, the
# setup skill asks with that tool, gives the steps of the proposal in the call of
# the tool, and writes no question in the text of its reply.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/live.sh"
. "$root/tests/helpers/setup.sh"
live_begin

setup_sample
commit_sample
offer_question_tool "Yes, start with it."
run_setup ""

if [ "$live_ran" -eq 1 ]; then
  assert_eq "AC-79-18: the calls of the question tool" "1" "$(grep -c . "$asked")"
  for step in interview atdd commit; do
    assert_contains "AC-79-18: the arguments of the call of the question tool" "$(cat "$asked")" "$step"
  done
  assert_eq "AC-79-18: the question marks in the texts of the run" "0" "$(marks "$(texts)")"
  # The skill went on with the answer that the tool returned.
  show_flow
  assert_eq "AC-79-18: the exit code of flow.sh show after the tool returned the answer" "0" "$shown_code"
fi

live_end
