#!/usr/bin/env bash
# AC-105-7 to AC-105-11 of specs/subagents/spec.md: a hook of the atdd skill
# refuses a call of the tool Agent that the settings do not allow for its scene,
# and lets every other call run.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/lines.sh"
. "$root/tests/helpers/launch.sh"

# against <label> <key> <value> <argument of launch>...: the hook refuses the
# call, and the reason holds the key and the value.
against() {
  local label="$1" key="$2" value="$3"
  shift 3
  launch s1 "$@"
  assert_refused "AC-105-7: $label"
  assert_contains "AC-105-7: $label: the key in the reason" "$(reason)" "$key"
  reason | grep -qw -- "$value" && pass || fail "AC-105-7: $label: the reason does not hold the value $value: $(reason)"
}

# allowed <label> <argument of launch>...: no hook refuses the call.
allowed() {
  local label="$1"
  shift
  launch s1 "$@"
  assert_run "AC-105-8: $label"
}

# The defaults: no settings file.
agent_settings
against "no settings, the AC reading on another model" agent_ac_reading haiku "atdd-kit ac-reading" model=sonnet
against "no settings, the AC reading without a model" agent_ac_reading haiku "atdd-kit ac-reading"
against "no settings, the AC reading with an empty model" agent_ac_reading haiku "atdd-kit ac-reading" model=
against "no settings, the research" agent_research none "atdd-kit research" model=haiku
against "no settings, the implementation" agent_implementation none "atdd-kit implementation"
against "no settings, a skill" agent_skills none "atdd-kit skill review" model=sonnet
allowed "no settings, the AC reading on haiku" "atdd-kit ac-reading" model=haiku

# Values for each scene.
agent_settings 'agent_research: sonnet' 'agent_ac_reading: none' 'agent_implementation: session' 'agent_skills: atdd-kit-upstream:prd opus, review session'
against "the research on another model" agent_research sonnet "atdd-kit research" model=opus
against "the research without a model" agent_research sonnet "atdd-kit research"
against "the AC reading with the value none" agent_ac_reading none "atdd-kit ac-reading" model=haiku
against "the implementation with a model and the value session" agent_implementation session "atdd-kit implementation" model=haiku
against "a skill on another model" agent_skills opus "atdd-kit skill atdd-kit-upstream:prd" model=haiku
against "a skill with a model and the value session" agent_skills session "atdd-kit skill review" model=opus
against "a skill without an entry" agent_skills none "atdd-kit skill atdd-kit-upstream:design-doc" model=opus
against "a skill whose name is a part of an entry" agent_skills none "atdd-kit skill prd" model=opus
against "a type of subagent with a model of its own" agent_research sonnet "atdd-kit research" model=sonnet type=Explore
allowed "the research on its model" "atdd-kit research" model=sonnet
allowed "the research on its model with the general type" "atdd-kit research" model=sonnet type=general-purpose
allowed "the implementation with the model of the session" "atdd-kit implementation"
allowed "a skill on its model" "atdd-kit skill atdd-kit-upstream:prd" model=opus
allowed "a skill with the model of the session" "atdd-kit skill review" type=general-purpose

# The session works in a folder below the root folder of the project.
mkdir -p src/deep
allowed "the session is in a folder of the project" "atdd-kit research" model=sonnet "cwd=$PWD/src/deep"
against "the session is in a folder of the project" agent_ac_reading none "atdd-kit ac-reading" model=haiku "cwd=$PWD/src/deep"

# AC-105-9: a call of the tool Agent for another purpose.
for other in "Read ACs without context" "Explore the code" "atdd-kit" "review with atdd-kit research" -; do
  launch s1 "$other" model=opus
  assert_run "AC-105-9: the description '$other' with a model"
  launch s1 "$other" type=Explore
  assert_run "AC-105-9: the description '$other' without a model"
done

# AC-105-10: the key of the scene is not valid.
# not_valid <key> <argument of launch>...
not_valid() {
  local key="$1"
  shift
  launch s1 "$@"
  assert_refused "AC-105-10: $key is not valid"
  assert_contains "AC-105-10: the reason when $key is not valid" "$(reason)" "not valid: $key:"
}
agent_settings 'agent_research: gpt' 'agent_implementation: haiku' 'agent_implementation: haiku' 'agent_skills: review'
not_valid agent_research "atdd-kit research" model=haiku
not_valid agent_implementation "atdd-kit implementation" model=haiku
not_valid agent_skills "atdd-kit skill review" model=haiku
# The other keys that are not valid do not count for this scene.
allowed "another key is not valid" "atdd-kit ac-reading" model=haiku

# AC-105-11: the description starts like a scene and names none.
agent_settings 'agent_research: sonnet' 'agent_skills: review sonnet'
for wrong in "atdd-kit review" "atdd-kit skill" "atdd-kit skill " "atdd-kit skill none" "atdd-kit skill review now" "atdd-kit skill a:b:c" "atdd-kit research of the code" "atdd-kit Research" "atdd-kit "; do
  launch s1 "$wrong" model=sonnet
  assert_refused "AC-105-11: the description '$wrong'"
  for form in "atdd-kit research" "atdd-kit ac-reading" "atdd-kit implementation" "atdd-kit skill <name>"; do
    assert_contains "AC-105-11: the reason for '$wrong'" "$(reason)" "$form"
  done
done

finish
