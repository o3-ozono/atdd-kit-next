#!/usr/bin/env bash
# AC-79-17 of specs/flow/spec.md: when a change asks for a skill of a name that
# the session does not offer, the atdd skill leaves the settings file as it is
# and tells the user that the session offers no skill of that name.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/live.sh"
. "$root/tests/helpers/setup.sh"
live_begin

setup_sample
decided_flow
commit_sample
before="$(cat "$settings_file")"
run_setup "From now on, call the skill license-audit after the atdd skill."

if [ "$live_ran" -eq 1 ]; then
  printf '%s\n' "$(offered)" | grep -Fxq -- "license-audit" \
    && fail "AC-79-17: the session of the test offers a skill license-audit, so the test checks nothing" || pass
  assert_eq "AC-79-17: the settings file after the change was refused" "$before" "$(cat "$proj/$settings_file")"
  assert_eq "AC-79-17: the files that the skill wrote" "" "$(written)"
  assert_contains "AC-79-17: the reply that refuses the change" "$report" "license-audit"
fi

live_end
