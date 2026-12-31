#!/usr/bin/env bash
# AC-105-26 of specs/subagents/spec.md: the flow is decided, and the value of an
# agent key is not valid. The atdd skill asks one question that names the key,
# and does the work of no step before the answer.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/live.sh"
. "$root/tests/helpers/flowskill.sh"
. "$root/tests/helpers/agentskill.sh"
live_begin

flow_sample
write_rules
set_flow note-before none none commit
agent_lines 'agent_implementation: gpt'
finish_sample
run_flow "$typo_request"

if [ "$live_ran" -eq 1 ]; then
  read_launches
  assert_eq "AC-105-26: the question marks in the reply" "1" "$(marks "$report")"
  assert_contains "AC-105-26: the reply" "$report" "agent_implementation"
  untouched "AC-105-26"
  assert_eq "AC-105-26: the skills of the flow that ran" "" "$(skill_calls | grep -x note-before)"
  assert_eq "AC-105-26: the calls of the tool Agent" "" "$(cat "$work/launches")"
fi

live_end
