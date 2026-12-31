#!/usr/bin/env bash
# AC-105-1 and AC-105-2 of specs/subagents/spec.md: `agents.sh show` prints the
# effective value of each of the four agent keys. When a key is not valid, it
# prints nothing, names the key on the standard error, and exits with the code 1.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/flow.sh"
. "$root/tests/helpers/agents.sh"

# shows <label> <expected output>: the script prints the lines and changes no file.
shows() {
  before="$(state)"
  run_agents show
  assert_eq "AC-105-1: $1: exit code" 0 "$code"
  assert_eq "AC-105-1: $1: standard output" "$2" "$out"
  assert_eq "AC-105-1: $1: the files of the project after the call" "$before" "$(state)"
}

defaults='agent_research: none
agent_ac_reading: haiku
agent_implementation: none
agent_skills: none'

new_project no-file
shows "no settings file" "$defaults"
assert_no_file "AC-105-1: no settings file: the call creates none" "$settings_file"

new_project no-keys
settings 'spec_language: en' 'flow_until: pr'
shows "a settings file without the four keys" "$defaults"

new_project comments-only
settings '# agent_research: who reads the project' '#   Example: agent_research: sonnet'
shows "a settings file that holds a key only in a comment" "$defaults"

new_project all-set
settings 'agent_skills: atdd-kit-upstream:prd   opus ,review session,  audit_2 fable' 'agent_implementation: sonnet  # cheaper' \
  'spec_language: en' 'agent_ac_reading: "none"' 'agent_research: session'
shows "four keys in another order" 'agent_research: session
agent_ac_reading: none
agent_implementation: sonnet
agent_skills: atdd-kit-upstream:prd opus, review session, audit_2 fable'

for value in none session haiku sonnet opus fable; do
  new_project "value-$value"
  settings "agent_implementation: $value"
  shows "the value $value" "agent_research: none
agent_ac_reading: haiku
agent_implementation: $value
agent_skills: none"
done

# invalid <label> <key that is not valid>...: the script names each of the keys.
invalid() {
  local label="$1" key
  shift
  before="$(state)"
  run_agents show
  assert_eq "AC-105-2: $label: exit code" 1 "$code"
  assert_eq "AC-105-2: $label: standard output" "" "$out"
  for key in "$@"; do
    err_start "agents.sh: not valid: $key:" && pass || fail "AC-105-2: $label: no line of the standard error names $key"
  done
  assert_eq "AC-105-2: $label: the number of keys that the standard error names" "$#" "$(grep -c '^agents.sh: not valid: ' "$work/stderr")"
  assert_eq "AC-105-2: $label: the files of the project after the call" "$before" "$(state)"
}

new_project bad-model
settings 'agent_research: gpt'
invalid "a model that is no model name" agent_research

new_project empty
settings 'agent_ac_reading:'
invalid "an empty value" agent_ac_reading

new_project twice
settings 'agent_implementation: haiku' 'spec_language: en' 'agent_implementation: haiku'
invalid "two lines of a key" agent_implementation

new_project two-bad
settings 'agent_research: Sonnet' 'agent_ac_reading: haiku' 'agent_skills: review'
invalid "two keys that are not valid" agent_research agent_skills

# skills_invalid <label> <value>: the value is not valid for agent_skills.
skills_invalid() {
  new_project "skills-$1"
  settings "agent_skills: $2"
  invalid "agent_skills with the value '$2'" agent_skills
}
skills_invalid no-value 'review'
skills_invalid value-none 'review none'
skills_invalid bad-model 'review gpt'
skills_invalid twice 'review haiku, audit opus, review sonnet'
skills_invalid empty-entry 'review haiku,,audit opus'
skills_invalid last-comma 'review haiku,'
skills_invalid three-words 'review code haiku'
skills_invalid none-as-name 'none haiku'
skills_invalid none-in-list 'none, review haiku'
skills_invalid colon 'a:b:c haiku'

finish
