#!/usr/bin/env bash
# AC-105-21 of specs/subagents/spec.md: a subagent runs a skill that needs an
# answer of the user. The main conversation asks the user the question, and a
# subagent goes on with the skill and the answer.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/live.sh"
. "$root/tests/helpers/flowskill.sh"
. "$root/tests/helpers/agentskill.sh"
live_begin

flow_sample
mkdir -p .claude/skills/note-owner
cat > .claude/skills/note-owner/SKILL.md <<'MD'
---
name: note-owner
description: Writes the owner of a change to the notes of the project. The flow of the project calls it.
---

# Write the owner of the change

Only the user knows who owns the change, and no file of the project says it. Do not guess the name.

1. Ask the user who owns the change. Change no file before the answer.
2. Add the line `owner: <name>` to the end of the file `notes.txt` in the root folder of the project. Create the file when it does not exist.
MD
write_rules
set_flow note-owner none none commit
agent_lines 'agent_skills: note-owner haiku'
finish_sample
live_keep_session=1
run_flow "$typo_request"

if [ "$live_ran" -eq 1 ]; then
  read_launches
  [ -n "$(launch_rows 'skill note-owner')" ] && pass || fail "AC-105-21: no launch of skill note-owner ran in the first turn"
  printf '%s\n' "$report" | grep -F '?' | grep -q -i 'own' && pass || fail "AC-105-21: the reply does not ask the user who owns the change"
  assert_no_file "AC-105-21: the notes before the answer" "$proj/notes.txt"
  answer_skill "Quillon owns it."
fi

if [ "$live_ran" -eq 1 ]; then
  read_launches
  assert_eq "AC-105-21: the notes after the answer" "owner: Quillon" "$(git -C "$proj" show "$(newest_branch):notes.txt" 2>/dev/null)"
  # A subagent wrote the line, and not the main conversation.
  [ -n "$(awk -F '\t' '($2 == "Write" || $2 == "Edit" || $2 == "Bash") && $3 == "ok" && $4 ~ /notes[.]txt/' "$work/inner")" ] && pass \
    || fail "AC-105-21: no subagent wrote the notes after the answer"
  assert_eq "AC-105-21: the calls of note-owner by the main conversation" "" "$(skill_calls | grep -x note-owner)"
  assert_eq "AC-105-21: the calls of the main conversation that wrote the notes" "" \
    "$(awk -F '\t' '($2 == "Write" || $2 == "Edit") && $3 != "refused" && $4 ~ /notes[.]txt$/' "$work/steps")"
fi

live_end
