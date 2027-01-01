#!/usr/bin/env bash
# AC-105-5 and AC-105-6 of specs/subagents/spec.md: `examples.sh` adds the comment
# of each of the nineteen keys whose comment is missing, directly above the line
# of the key or at the end of the file. The comments of the agent keys name the
# valid values and the default.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/flow.sh"
. "$root/tests/helpers/agents.sh"

# has_comment <label> <key>: the file holds one comment of the key in its form.
has_comment() {
  local text first last
  assert_eq "AC-105-5: $1: the comments of $2" 1 "$(comments_of "$2")"
  text="$(comment_of "$2")"
  first="$(printf '%s\n' "$text" | head -n 1)"
  last="$(printf '%s\n' "$text" | tail -n 1)"
  case "$first" in "# $2: "?*) pass ;; *) fail "AC-105-5: $1: the comment of $2 starts with '$first'" ;; esac
  case "$last" in "#   Example: $2: "?*) pass ;; *) fail "AC-105-5: $1: the comment of $2 ends with '$last'" ;; esac
}

# line_after_comment <key>: the line directly below the comment of a key.
line_after_comment() {
  awk -v key="$1" 'found { print; exit } index($0, "#   Example: " key ": ") == 1 { found = 1 }' "$settings_file"
}

new_project no-file
run_examples
assert_eq "AC-105-5: no settings file: exit code" 0 "$code"
assert_file "AC-105-5: no settings file: the call creates it" "$settings_file"
for key in $all_keys; do has_comment "no settings file" "$key"; done

new_project some-lines
settings 'spec_language: en' 'flow_before: none' 'flow_after: none' 'flow_issue: create' 'flow_until: pr' 'agent_skills: review haiku' 'agent_research: sonnet'
run_examples
assert_eq "AC-105-5: a file with seven keys: exit code" 0 "$code"
for key in $all_keys; do has_comment "a file with seven keys" "$key"; done
for pair in 'spec_language: en' 'flow_before: none' 'flow_after: none' 'flow_issue: create' 'flow_until: pr' 'agent_skills: review haiku' 'agent_research: sonnet'; do
  assert_eq "AC-105-5: the line below the comment of ${pair%%:*}" "$pair" "$(line_after_comment "${pair%%:*}")"
done
# The comments of the keys without a line stand after the last line of a key.
last_line="$(grep -n '^[^#]' "$settings_file" | tail -n 1 | cut -d : -f 1)"
for key in agent_ac_reading agent_implementation spec_dir e2e_skill gui_test test_runner test_command test_select_command pbt_library spec_page spec_approval writing_check; do
  at="$(grep -n "^# $key: " "$settings_file" | cut -d : -f 1)"
  [ -n "$at" ] && [ "$at" -gt "$last_line" ] && pass || fail "AC-105-5: the comment of $key does not stand at the end of the file (line ${at:-none})"
done

# A key whose comment stands already gets no second one, whatever the comment says.
new_project own-comment
settings '# spec_page: our own words' 'spec_page: none' '# flow_until: merge' '# The flow of the project' 'flow_issue: none'
run_examples
assert_eq "AC-105-5: a file with two comments: the comments of spec_page" 1 "$(comments_of spec_page)"
assert_eq "AC-105-5: a file with two comments: the comments of flow_until" 1 "$(comments_of flow_until)"
assert_contains "AC-105-5: the comment that stood before" "$(cat "$settings_file")" '# spec_page: our own words
spec_page: none'
has_comment "a file with two comments" flow_issue
assert_eq "AC-105-5: the line below the comment of flow_issue" 'flow_issue: none' "$(line_after_comment flow_issue)"

# The key stands twice: the comment is above its first line.
new_project twice
settings 'spec_dir: a' 'spec_language: en' 'spec_dir: b'
run_examples
assert_eq "AC-105-5: a key with two lines: the comments" 1 "$(comments_of spec_dir)"
assert_eq "AC-105-5: a key with two lines: the line below the comment" 'spec_dir: a' "$(line_after_comment spec_dir)"

# AC-105-6: what the comments of the agent keys say.
new_project words
run_examples
for key in $agent_keys; do
  text="$(comment_of "$key")"
  for value in none session haiku sonnet opus fable; do
    printf '%s\n' "$text" | grep -v '^#   Example: ' | grep -qw -- "$value" && pass || fail "AC-105-6: the comment of $key does not name the value $value"
  done
done
assert_contains "AC-105-6: the form of an entry of agent_skills" "$(comment_of agent_skills)" '<skill> <model value>'
assert_contains "AC-105-6: the default of agent_research" "$(comment_of agent_research)" 'Default: none'
assert_contains "AC-105-6: the default of agent_ac_reading" "$(comment_of agent_ac_reading)" 'Default: haiku'
assert_contains "AC-105-6: the default of agent_implementation" "$(comment_of agent_implementation)" 'Default: none'
assert_contains "AC-105-6: the default of agent_skills" "$(comment_of agent_skills)" 'Default: none'

# The value of each example is a value that the key can have.
for key in $agent_keys; do
  value="$(example_of "$key")"
  run_agents set "$key" "$value"
  assert_eq "AC-105-5: agents.sh set takes the example of $key ('$value')" 0 "$code"
done
for key in flow_before flow_after flow_issue flow_until; do
  value="$(example_of "$key")"
  run_flow set "$key" "$value"
  assert_eq "AC-105-5: flow.sh set takes the example of $key ('$value')" 0 "$code"
done

finish
