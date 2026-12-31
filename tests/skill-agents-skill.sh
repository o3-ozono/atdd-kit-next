#!/usr/bin/env bash
# AC-105-19 and AC-105-20 of specs/subagents/spec.md: the settings name a model
# for the skill note-before, so a subagent calls it. They name none for the
# skill note-after of the same flow, so the main conversation calls it.
#
# usage: skill-agents-skill.sh [AC-ID]
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/live.sh"
. "$root/tests/helpers/flowskill.sh"
. "$root/tests/helpers/agentskill.sh"
only_for "$@"
live_begin

flow_sample
write_rules
set_flow note-before note-after none commit
agent_lines 'agent_skills: note-before haiku'
finish_sample
run_flow "$typo_request"

if [ "$live_ran" -eq 1 ]; then
  read_launches
  newest="$(newest_branch)"
  assert_eq "AC-105-19: the launches of skill note-before" 1 "$(count "$(launch_rows 'skill note-before')")"
  assert_eq "AC-105-19: the model of the launch" haiku "$(launch_field 'skill note-before' 4)"
  assert_eq "AC-105-19: the skills that the subagent called" note-before \
    "$(awk -F '\t' '$1 == "atdd-kit skill note-before" && $2 == "Skill" && $3 == "ok" { print $4 }' "$work/inner")"
  assert_eq "AC-105-19: the calls of note-before by the main conversation" "" "$(skill_calls | grep -x note-before)"
  assert_eq "AC-105-19: the notes in the newest commit" "$(printf 'note-before\nnote-after')" "$(git -C "$proj" show "$newest:notes.txt" 2>/dev/null)"

  # AC-105-20. Only a run that follows the settings of the other skill shows
  # that the value none decides here.
  [ -n "$(launch_rows 'skill note-before')" ] && pass || fail "AC-105-20: no subagent ran for note-before, so the run does not show that the settings decide"
  assert_eq "AC-105-20: the calls of note-after by the main conversation" note-after "$(skill_calls | grep -x note-after)"
  assert_eq "AC-105-20: the launches of skill note-after" "" "$(awk -F '\t' '$6 ~ /note-after/' "$work/launches")"
  report_line "AC-105-20: the report" "Flow: complete"
fi

live_end
