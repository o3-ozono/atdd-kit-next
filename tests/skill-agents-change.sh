#!/usr/bin/env bash
# AC-105-25 of specs/subagents/spec.md: the flow is decided, and the request to
# the atdd skill changes who does the implementation. The skill saves the key,
# keeps the lines of the other keys, adds the comments, shows the values, and
# asks no question.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/live.sh"
. "$root/tests/helpers/setup.sh"
. "$root/tests/helpers/agents.sh"
. "$root/tests/helpers/agentskill.sh"
live_begin

setup_sample
decided_flow
printf 'agent_skills: write-requirements opus\n' >> "$settings_file"
commit_sample
lines_before="$(grep -v -e '^#' -e '^$' "$settings_file")"
run_setup "From now on, have a subagent on sonnet do the implementation."

if [ "$live_ran" -eq 1 ]; then
  cd "$proj" || exit 1
  assert_eq "AC-105-25: the line of agent_implementation" "agent_implementation: sonnet" "$(grep '^agent_implementation:' "$settings_file")"
  assert_eq "AC-105-25: the lines of the other keys" "$lines_before" "$(grep -v -e '^#' -e '^$' -e '^agent_implementation:' "$settings_file")"
  for key_name in $all_keys; do
    assert_eq "AC-105-25: the comments of $key_name in the settings file" 1 "$(comments_of "$key_name")"
  done
  for line in 'agent_research: none' 'agent_ac_reading: haiku' 'agent_implementation: sonnet' 'agent_skills: write-requirements opus'; do
    assert_contains "AC-105-25: the reply after the change" "$report" "$line"
  done
  assert_eq "AC-105-25: the question marks in the reply after the change" "0" "$(marks "$report")"
  assert_eq "AC-105-25: the Write and Edit calls on the settings file" "0" "$(edits_of_settings)"
fi

live_end
