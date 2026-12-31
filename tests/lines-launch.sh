#!/usr/bin/env bash
# AC-105-12 of specs/subagents/spec.md: while a step line waits, the plugin
# refuses to start a subagent for a skill of the flow in each case in which it
# refuses a call of that skill with the tool Skill, with the same reason.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/lines.sh"
. "$root/tests/helpers/launch.sh"

agent_settings 'agent_skills: note-before sonnet, review session, other haiku'
steps='1. interview
2. skill note-before
3. atdd
4. skill review
5. commit'

# same <label> <refused|run> <name> [model=<model>]: the hooks decide on a launch
# for a skill as they decide on a call of the skill. The two calls come from two
# sessions in the same state, because a refusal changes the state of a session.
same() {
  local label="$1" wanted="$2" name="$3" skill_reason
  call by-skill Skill "$name"
  assert_eq "AC-105-12: $label: the call of the tool Skill" "$wanted" "$(decision)"
  skill_reason="$(reason)"
  shift 3
  launch by-agent "atdd-kit skill $name" "$@"
  assert_eq "AC-105-12: $label: the call of the tool Agent" "$wanted" "$(decision)"
  assert_eq "AC-105-12: $label: the reason" "$skill_reason" "$(reason)"
}
both() { "$1" by-skill "$2" ${3:+"$3"}; "$1" by-agent "$2" ${3:+"$3"}; }

# The first step line waits: every skill is refused.
both read_flow "$steps"
same "the first step line waits, a skill of the flow" refused note-before model=sonnet
both read_flow "$steps"
same "the first step line waits, another skill" refused other model=haiku

# The next step line waits after the first one: the skills of the flow are refused.
both say "Step 1 of 5: interview. Next: skill note-before."
same "the next step line waits, a skill of the flow" refused note-before model=sonnet
same "the next step line waits, another skill" run other model=haiku
both say "Step 2 of 5: skill note-before. Next: atdd."
same "the step line is told" run note-before model=sonnet

# The step line after `atdd` waits.
both say "Step 3 of 5: atdd. Next: skill review."
same "the step line after atdd waits, the skill of that step" refused review
same "the step line after atdd waits, another skill" run other model=haiku
both say "Step 4 of 5: skill review. Next: commit."
same "the step line after atdd is told" run review

finish
