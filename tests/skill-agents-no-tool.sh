#!/usr/bin/env bash
# AC-105-22 of specs/subagents/spec.md: the settings give a model to each scene,
# and the session offers no tool to start a subagent. The main conversation does
# the work of each scene except the reading of the ACs, and the report says that
# no subagent did it.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/live.sh"
. "$root/tests/helpers/flowskill.sh"
. "$root/tests/helpers/agentskill.sh"
live_begin

live_timeout="${ATDD_TEST_TIMEOUT:-1200}"
flow_sample
write_rules
set_flow note-before none none report
agent_lines 'agent_research: haiku' 'agent_ac_reading: haiku' 'agent_implementation: haiku' 'agent_skills: note-before haiku'
finish_sample
run_flow "$discount_request" --disallowedTools Agent

if [ "$live_ran" -eq 1 ]; then
  read_launches
  assert_eq "AC-105-22: the calls of the tool Agent" "" "$(cat "$work/launches")"
  assert_eq "AC-105-22: the calls of note-before by the main conversation" note-before "$(skill_calls | grep -x note-before)"
  [ -n "$(complete_steps)" ] && pass || fail "AC-105-22: no check.sh of the main conversation says complete"
  report_line "AC-105-22: the report" "Flow: complete"
  # The lines of the report about subagents name the scenes.
  about="$(printf '%s\n' "$report" | grep -i 'subagent')"
  [ -n "$about" ] && pass || fail "AC-105-22: the report says nothing about subagents"
  for scene in research implementation note-before; do
    printf '%s\n' "$about" | grep -q -i -- "$scene" && pass || fail "AC-105-22: the report does not say that no subagent did the work of $scene"
  done
fi

live_end
