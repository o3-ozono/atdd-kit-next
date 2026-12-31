#!/usr/bin/env bash
# AC-105-3 and AC-105-4 of specs/subagents/spec.md: `agents.sh set` writes one of
# the four agent keys to the settings file. With another key, or with a value
# that is not valid, it writes nothing and exits with the code 2.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/flow.sh"
. "$root/tests/helpers/agents.sh"

# saved <label> <expected settings file> <expected line of output> <argument of set>...
saved() {
  local label="$1" file="$2" line="$3"
  shift 3
  run_agents set "$@"
  assert_eq "AC-105-3: $label: exit code" 0 "$code"
  assert_eq "AC-105-3: $label: standard output" "$line" "$out"
  assert_eq "AC-105-3: $label: the settings file" "$file" "$(cat "$settings_file" 2>/dev/null)"
  assert_eq "AC-105-3: $label: the last character of the settings file is a newline" "" "$(tail -c 1 "$settings_file" 2>/dev/null)"
}

new_project no-file
saved "no settings file" "agent_research: sonnet" "saved agent_research: sonnet" agent_research sonnet

new_project append
settings '# The settings of the project' 'spec_language: en' '' 'spec_page: none'
saved "a file without the key" "# The settings of the project
spec_language: en

spec_page: none
agent_ac_reading: none" "saved agent_ac_reading: none" agent_ac_reading ' none '

new_project no-newline
mkdir -p .atdd-kit
printf 'spec_language: en' > "$settings_file"
saved "a file whose last line has no newline" "spec_language: en
agent_implementation: session" "saved agent_implementation: session" agent_implementation session

new_project replace
settings 'agent_research: none' 'agent_ac_reading: haiku  # small' 'flow_until: pr'
saved "a file with the key" "agent_research: none
agent_ac_reading: opus
flow_until: pr" "saved agent_ac_reading: opus" agent_ac_reading opus

new_project twice
settings 'agent_skills: none' 'spec_language: en' 'agent_skills: review haiku' 'flow_until: pr'
saved "a file with two lines of the key" "agent_skills: review sonnet
spec_language: en
flow_until: pr" "saved agent_skills: review sonnet" agent_skills 'review sonnet'

new_project entries
settings 'spec_language: en'
saved "entries with spaces around them" "spec_language: en
agent_skills: atdd-kit-upstream:prd fable, review-code session, audit haiku" \
  "saved agent_skills: atdd-kit-upstream:prd fable, review-code session, audit haiku" \
  agent_skills '  atdd-kit-upstream:prd   fable ,review-code session,   audit  haiku '

# The file holds the comment of the key and no line of it.
new_project below-comment
settings 'spec_language: en' '' '# agent_research: the reader of the project.' '#   Values: none, haiku.' '#   Example: agent_research: sonnet' \
  '' '# agent_skills: the skills of the flow.' '#   Example: agent_skills: review haiku'
saved "a file with the comment of the key" "spec_language: en

# agent_research: the reader of the project.
#   Values: none, haiku.
#   Example: agent_research: sonnet
agent_research: haiku

# agent_skills: the skills of the flow.
#   Example: agent_skills: review haiku" "saved agent_research: haiku" agent_research haiku

# refused <label> <argument of set>...: the settings file stays as it is.
refused() {
  local label="$1"
  shift
  before="$(state)"
  run_agents set "$@"
  assert_eq "AC-105-4: $label: exit code" 2 "$code"
  err_start "agents.sh:" && pass || fail "AC-105-4: $label: no line of the standard error starts with 'agents.sh:'"
  assert_eq "AC-105-4: $label: the files of the project after the call" "$before" "$(state)"
}

new_project refuse
settings 'spec_language: en' 'agent_research: none' 'agent_skills: review haiku'
refused "a key that is none of the four" agent_review haiku
refused "a key of the flow" flow_until pr
refused "a model that is no model name" agent_research gpt-5
refused "a model name with a capital letter" agent_research Haiku
refused "a list for a key of one value" agent_research 'haiku, sonnet'
refused "an entry for a key of one value" agent_implementation 'review haiku'
refused "a skill without a model value" agent_skills review
refused "a skill with the value none" agent_skills 'review none'
refused "a skill that stands twice" agent_skills 'review haiku, review opus'
refused "an empty value" agent_ac_reading ''
refused "a key without a value" agent_ac_reading
refused "a value in two arguments" agent_skills review haiku
refused "no key"

new_project refuse-no-file
refused "no settings file" agent_research gpt
assert_no_file "AC-105-4: no settings file: the call creates none" "$settings_file"

finish
