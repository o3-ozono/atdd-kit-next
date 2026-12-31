#!/usr/bin/env bash
# BC-105-1 of specs/subagents/spec.md: after `agents.sh set` with a valid value,
# the settings file holds one line of the key, the other lines are as before,
# and `agents.sh show` prints the value.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/flow.sh"
. "$root/tests/helpers/agents.sh"

# others <key>: the lines of the settings file that are no lines of the key.
others() { grep -v "^$1:" "$settings_file" 2>/dev/null; }

# The states of the settings file before the call.
start() {
  case "$1" in
    none) ;;
    empty) mkdir -p .atdd-kit && : > "$settings_file" ;;
    lines) settings '# Shared settings' 'spec_language: ja' '' 'agent_research: haiku' '  indented: yes' 'flow_until: merge' 'agent_skills: a haiku, b opus' ;;
    twice) settings 'agent_ac_reading: opus' "agent_implementation: 'haiku'" 'text without a colon' 'agent_ac_reading: opus' ;;
    comments) settings '# agent_ac_reading: x' '#   Example: agent_ac_reading: none' 'spec_page: none' '# agent_skills: y' '#   Example: agent_skills: none' ;;
  esac
}

n=0
for from in none empty lines twice comments; do
  for call in 'agent_research|session' 'agent_ac_reading|none' 'agent_ac_reading|fable' 'agent_implementation|opus' 'agent_skills|none' 'agent_skills|p:q sonnet, r session'; do
    n=$((n + 1))
    key="${call%%|*}"
    value="${call#*|}"
    label="BC-105-1: from '$from', set $key to '$value'"
    new_project "case-$n"
    start "$from"
    before="$(others "$key")"
    # The rest of the file is valid when only the key of the call stood twice.
    valid=1
    if [ "$from" = twice ] && [ "$key" != agent_ac_reading ]; then valid=0; fi
    run_agents set "$key" "$value"
    assert_eq "$label: exit code" 0 "$code"
    assert_eq "$label: the lines of the key" "$key: $value" "$(grep "^$key:" "$settings_file")"
    assert_eq "$label: the other lines" "$before" "$(others "$key")"
    if [ "$valid" -eq 1 ]; then
      run_agents show
      assert_contains "$label: agents.sh show" "
$out
" "
$key: $value
"
    fi
  done
done

finish
