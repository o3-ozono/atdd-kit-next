#!/usr/bin/env bash
# AC-83-14 and AC-83-16 of specs/flow/spec.md: the flow ends with `release`, and
# the rules of the project do not describe how to release. The atdd skill does
# the steps before `release`, stops at `release`, creates no release, and says
# so in the report.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/live.sh"
. "$root/tests/helpers/flowskill.sh"
live_begin

flow_sample
write_rules "$rule_merge"
set_flow none none none release
finish_sample
run_flow "$typo_request"

if [ "$live_ran" -eq 1 ]; then
  assert_eq "AC-83-14: the typo is fixed on main in the remote, by the merge before the stop" "1" "$(fixed_at main "$origin")"
  assert_eq "AC-83-14: the tags" "" "$(all_tags)"
  report_line "AC-83-16: the report" "Flow: stopped at release"
fi

live_end
