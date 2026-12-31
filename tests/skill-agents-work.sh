#!/usr/bin/env bash
# AC-105-14, AC-105-15, AC-105-16, and AC-105-17 of specs/subagents/spec.md: a
# subagent reads the project before the spec file is written, and another one
# implements after the red of every AC and every BC. Nobody reads the ACs
# without context, and the report says so. The main conversation runs record.sh
# and check.sh, and changes no file while it waits for the implementation.
#
# usage: skill-agents-work.sh [AC-ID]
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/live.sh"
. "$root/tests/helpers/flowskill.sh"
. "$root/tests/helpers/agentskill.sh"
only_for "$@"
live_begin

live_timeout="${ATDD_TEST_TIMEOUT:-1500}"
flow_sample
write_rules
set_flow none none none report
agent_lines 'agent_research: haiku' 'agent_ac_reading: none' 'agent_implementation: sonnet'
finish_sample
run_flow "$discount_request"

if [ "$live_ran" -eq 1 ]; then
  read_launches
  # AC-105-14. Only a run that follows the settings of another scene shows that
  # the value none decides here, and that the reading was not left out by chance.
  [ -n "$(launch_rows research)" ] && pass || fail "AC-105-14: no subagent ran for research, so the run does not show that the settings decide"
  [ -n "$(spec_ids)" ] && pass || fail "AC-105-14: the run wrote no AC"
  assert_eq "AC-105-14: the launches of ac-reading" "" "$(launch_rows ac-reading)"
  # No other call of the tool Agent reads the ACs in its place.
  assert_eq "AC-105-14: the calls of the tool Agent for no scene" "" "$(awk -F '\t' '$6 !~ /^atdd-kit /' "$work/launches")"
  printf '%s\n' "$report" | grep -i -E 'without ([^ ]+ ){0,4}context' | grep -q -i -E 'nobody|no one|no reader|not read|none' && pass \
    || fail "AC-105-14: the report does not say that nobody read the ACs without context"

  # AC-105-15
  assert_eq "AC-105-15: the launches of research" 1 "$(count "$(launch_rows research)")"
  assert_eq "AC-105-15: the model of the launch of research" haiku "$(launch_field research 4)"
  written_at="$(first_step 'status != "refused" && (((kind == "Write" || kind == "Edit") && detail ~ /specs\/[^\/]+\/spec[.]md$/) || (kind == "Bash" && detail ~ /> *[^ ]*spec[.]md/))')"
  before "AC-105-15: the research comes before the spec file is written" "$(launch_field research 1)" "$written_at"

  # AC-105-16
  [ -n "$(launch_rows implementation)" ] && pass || fail "AC-105-16: no launch of implementation ran"
  assert_eq "AC-105-16: the model of the launch of implementation" sonnet "$(launch_field implementation 4)"
  start="$(launch_field implementation 1)"
  end="$(launch_field implementation 3)"
  assert_eq "AC-105-16: the ACs and BCs with a red record before the launch of implementation" "$(spec_ids)" "$(recorded_by "${start:-0}")"
  last_red="$(red_steps | tail -n 1)"
  before "AC-105-16: every red comes before the launch of implementation" "${last_red:-}" "${start:-0}"
  changed="$(awk -F '\t' -v from="${last_red:-0}" -v to="${end:-999999}" '
    $1 > from && $1 <= to && $3 != "refused" && ($2 == "Write" || $2 == "Edit" || ($2 == "Bash" && $4 ~ /(^|[^0-9&2-])>+ *([^&\/ ]|\/[^d])|sed -i|[^a-z]tee |open\([^)]*[^a-z][wa][^a-z]/))' "$work/steps")"
  assert_eq "AC-105-16: the steps of the main conversation that change a file before the implementation returns" "" "$changed"
  [ -n "$(awk -F '\t' '$1 == "atdd-kit implementation" && ($2 == "Write" || $2 == "Edit" || $2 == "Bash") && $3 == "ok"' "$work/inner")" ] && pass \
    || fail "AC-105-16: the subagent of the implementation changed nothing"

  # AC-105-17. Only a run in which subagents worked shows who runs the scripts.
  [ -n "$(launch_rows implementation)" ] && pass || fail "AC-105-17: no subagent implemented, so the run does not show who runs the scripts"
  assert_eq "AC-105-17: the calls of record.sh and check.sh by subagents" "" "$(script_calls_of_subagents)"
  [ -n "$(red_steps)" ] && [ -n "$(complete_steps)" ] && pass || fail "AC-105-17: the main conversation ran no record.sh red or no check.sh that says complete"
  report_line "AC-105-17: the report" "Flow: complete"
fi

live_end
