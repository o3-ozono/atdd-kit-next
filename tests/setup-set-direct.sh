#!/usr/bin/env bash
# A regression test for calls_of_set (specs/skill-tests/spec.md): it counts a
# call of `flow.sh set` that names the key directly.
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

counted "one call" 1 'bash scripts/flow.sh set flow_before none'
counted "the path of the script in a variable" 1 'F=scripts/flow.sh; bash "$F" set flow_until commit && bash "$F" show'
counted "one call that sets four keys" 1 \
  'F=scripts/flow.sh; bash "$F" set flow_before none; bash "$F" set flow_after none; bash "$F" set flow_issue none; bash "$F" set flow_until pr'
counted "two calls" 2 'bash scripts/flow.sh set flow_before none' 'bash scripts/flow.sh set flow_until commit'

finish
