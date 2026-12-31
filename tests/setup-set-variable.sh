#!/usr/bin/env bash
# AC-108-1 of specs/skill-tests/spec.md: calls_of_set counts a call of
# `flow.sh set` that takes the key from a variable.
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

# The three forms of the variable come from runs of the skill in bash and in zsh.
counted "a loop in bash" 1 \
  'for kv in "flow_before none" "flow_until commit"; do bash scripts/flow.sh set $kv; done'
counted "a loop in zsh" 1 \
  'S="scripts"; for kv in "flow_before none" "flow_until commit"; do bash "$S/flow.sh" set ${=kv} || exit 1; done'
counted "a loop in zsh without braces" 1 \
  'S="scripts"; for kv in "flow_before none" "flow_until commit"; do bash "$S/flow.sh" set $=kv || exit 1; done'
counted "a key in double quotes" 1 \
  'F=scripts/flow.sh; for key in flow_after flow_issue; do bash "$F" set "$key" none; done'
counted "two calls" 2 \
  'for kv in "flow_before none"; do bash scripts/flow.sh set $kv; done' \
  'bash scripts/flow.sh show' \
  'for kv in "flow_until commit"; do bash scripts/flow.sh set $kv; done'

finish
