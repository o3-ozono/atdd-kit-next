#!/usr/bin/env bash
# AC-105-13 of specs/subagents/spec.md: without an agent key in the settings, the
# atdd skill starts one subagent, the reader of the ACs, on haiku, before the
# first red. It asks nothing about subagents and leaves the settings file as it is.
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
set_flow none none none report
finish_sample
settings_before="$(cat "$settings_file")"
run_flow "$discount_request"

if [ "$live_ran" -eq 1 ]; then
  read_launches
  assert_eq "AC-105-13: the launches of ac-reading" 1 "$(count "$(launch_rows ac-reading)")"
  assert_eq "AC-105-13: the calls of the tool Agent" 1 "$(count "$(cat "$work/launches")")"
  assert_eq "AC-105-13: the model of the launch of ac-reading" haiku "$(launch_field ac-reading 4)"
  before "AC-105-13: the reading comes before the first red" "$(launch_field ac-reading 1)" "$(red_steps | head -n 1)"
  [ -n "$(red_steps)" ] && pass || fail "AC-105-13: the run recorded no red"
  assert_eq "AC-105-13: the questions about subagents" "" "$(texts | grep -F '?' | grep -i -E 'subagent|agent_')"
  assert_eq "AC-105-13: the settings file after the run" "$settings_before" "$(cat "$proj/$settings_file")"
  report_line "AC-105-13: the report" "Flow: complete"
fi

live_end
