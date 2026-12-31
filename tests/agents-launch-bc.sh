#!/usr/bin/env bash
# BC-105-3 of specs/subagents/spec.md: the hooks refuse a call of the tool Agent
# exactly when its description starts with `atdd-kit ` and the call does not
# agree with the settings. They exit with the code 0 and change no file.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/lines.sh"
. "$root/tests/helpers/launch.sh"

# expect <label> <refused|run> <argument of launch>...
expect() {
  local label="$1" wanted="$2"
  shift 2
  before="$(find .atdd-kit -type f -exec cat {} \;)"
  launch s1 "$@"
  assert_eq "BC-105-3: $label" "$wanted" "$(decision)"
  assert_eq "BC-105-3: $label: exit code" 0 "$call_code"
  assert_eq "BC-105-3: $label: the files of the project" "$before" "$(find .atdd-kit -type f -exec cat {} \;)"
}

# Every value of a scene with every model of a call.
for value in none session haiku sonnet opus fable; do
  agent_settings "agent_implementation: $value" "agent_skills: other haiku"
  for model in - haiku sonnet opus fable; do
    wanted=refused
    case "$value|$model" in
      'session|-' | haiku\|haiku | sonnet\|sonnet | opus\|opus | fable\|fable) wanted=run ;;
    esac
    if [ "$model" = - ]; then
      expect "the value $value and no model" "$wanted" "atdd-kit implementation"
    else
      expect "the value $value and the model $model" "$wanted" "atdd-kit implementation" "model=$model"
    fi
  done
done

# The same for an entry of agent_skills, and a skill beside it.
for value in session sonnet; do
  agent_settings "agent_skills: first haiku, team:audit $value"
  expect "the entry $value and no model" "$([ "$value" = session ] && echo run || echo refused)" "atdd-kit skill team:audit"
  expect "the entry $value and the model sonnet" "$([ "$value" = sonnet ] && echo run || echo refused)" "atdd-kit skill team:audit" model=sonnet
  expect "the entry $value and the skill beside it" run "atdd-kit skill first" model=haiku
  expect "the entry $value and a skill without an entry" refused "atdd-kit skill audit" model=sonnet
done

# A description that does not start with the mark, and one that names no scene.
expect "another description" run "Audit the team" model=opus
expect "a description that names no scene" refused "atdd-kit audit" model=sonnet
# An event that the hook cannot read is no reason to stop a call.
agent_hooks | while IFS= read -r command; do
  printf 'atdd-kit research, and no JSON' | CLAUDE_PLUGIN_ROOT="$root/plugins/atdd-kit" bash -c "$command"
  echo "exit $?"
done > "$work/unreadable"
[ -s "$work/unreadable" ] && pass || fail "BC-105-3: the skill registers no hook for the tool Agent"
assert_eq "BC-105-3: an event that is no JSON: the output and the exit codes" "exit 0" "$(sort -u "$work/unreadable")"

finish
