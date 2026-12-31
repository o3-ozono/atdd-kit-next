#!/usr/bin/env bash
# A regression test for calls_of_set (specs/skill-tests/spec.md): it does not
# count a call that saves no key of the flow with `flow.sh set`.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/live.sh"
. "$root/tests/helpers/setup.sh"
tab="$(printf '\t')"

# counted <name> <number> <command>...: calls_of_set counts that number of calls
# in a run with one Bash call for each command.
counted() {
  local name="$1" number="$2"
  shift 2
  printf "Bash${tab}ok${tab}%s\n" "$@" | awk '{ print NR "\t" $0 }' > "$work/events"
  assert_eq "$name" "$number" "$(calls_of_set)"
}

counted "flow.sh show" 0 'bash scripts/flow.sh show'
counted "a search for a key after flow.sh show" 0 'set -u; bash scripts/flow.sh show; grep flow_until .atdd-kit/config.yml'
counted "agents.sh set in a loop" 0 \
  'bash scripts/flow.sh show; for kv in "agent_research none"; do bash scripts/agents.sh set $kv; done'
counted "a key written without the script" 0 'printf "flow_until: commit\n" >> .atdd-kit/config.yml'

finish
