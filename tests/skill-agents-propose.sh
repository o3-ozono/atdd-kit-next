#!/usr/bin/env bash
# AC-105-23 and AC-105-24 of specs/subagents/spec.md: the reply that proposes a
# flow also shows the value of each agent key, and asks one question about both.
# When the user accepts, the skill saves the four agent keys, and the settings
# file holds the comment of each of the seventeen keys.
#
# usage: skill-agents-propose.sh [AC-ID]
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/live.sh"
. "$root/tests/helpers/setup.sh"
. "$root/tests/helpers/agents.sh"
. "$root/tests/helpers/agentskill.sh"
only_for "$@"
live_begin

setup_sample
commit_sample
live_keep_session=1
run_setup ""

values='agent_research: none
agent_ac_reading: haiku
agent_implementation: none
agent_skills: none'

if [ "$live_ran" -eq 1 ]; then
  while IFS= read -r line; do
    assert_contains "AC-105-23: the reply that shows the proposal" "$report" "$line"
  done <<LINES
$values
LINES
  assert_eq "AC-105-23: the question marks in the reply that shows the proposal" "1" "$(marks "$report")"
  assert_eq "AC-105-23: the files that the skill wrote before the answer" "" "$(written)"
  answer_skill "Yes, start with it."
fi

if [ "$live_ran" -eq 1 ]; then
  for line in 'agent_research: none' 'agent_ac_reading: haiku' 'agent_implementation: none' 'agent_skills: none'; do
    assert_eq "AC-105-24: the line of ${line%%:*} in the settings file" "$line" "$(grep "^${line%%:*}:" "$proj/$settings_file")"
  done
  cd "$proj" || exit 1
  for key_name in $all_keys; do
    assert_eq "AC-105-24: the comments of $key_name in the settings file" 1 "$(comments_of "$key_name")"
  done
  show_flow
  assert_eq "AC-105-24: the exit code of flow.sh show" 0 "$shown_code"
  assert_eq "AC-105-24: the Write and Edit calls on the settings file" "0" "$(edits_of_settings)"
fi

live_end
