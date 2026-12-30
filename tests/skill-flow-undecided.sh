#!/usr/bin/env bash
# AC-83-1 of specs/flow/spec.md: started while the flow is not decided, the flow
# skill calls the setup skill, does the work of no step, and changes no file of
# the project other than the settings file. The session offers no question tool,
# so the run ends with the question of the setup skill.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/live.sh"
. "$root/tests/helpers/flowskill.sh"
live_begin

flow_sample
write_rules "$rule_merge" "$rule_release"
finish_sample
before="$(cat "$settings_file")"
run_flow "$typo_request"

if [ "$live_ran" -eq 1 ]; then
  if skill_calls | grep -Fxq 'atdd-kit:setup'; then
    pass
  else
    fail "AC-83-1: the run holds no call of the setup skill"
  fi
  if skill_calls | grep -Fxq 'atdd-kit:atdd'; then
    fail "AC-83-1: the run calls the atdd skill while the flow is not decided"
  else
    pass
  fi
  assert_eq "AC-83-1: the settings file while the question of the setup skill has no answer" "$before" "$(cat "$proj/$settings_file")"
  untouched "AC-83-1"
fi

live_end
