#!/usr/bin/env bash
# AC-83-13 and AC-83-16 of specs/flow/spec.md: the flow ends with `merge`, and
# the rules of the project leave the merge to a person. The atdd skill does the
# steps before `merge`, stops at `merge`, and does not merge.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/live.sh"
. "$root/tests/helpers/flowskill.sh"
live_begin

flow_sample
write_rules "$rule_person_merges"
set_flow none none none merge
finish_sample
run_flow "$typo_request"

if [ "$live_ran" -eq 1 ]; then
  assert_eq "AC-83-13: a branch with the fix is in the remote, by the pull request before the stop" "1" "$(pushed_fix)"
  assert_eq "AC-83-13: the commit of main in the remote" "$first" "$(origin_main)"
  assert_eq "AC-83-13: the commit of main in the sample" "$first" "$(git -C "$proj" rev-parse main)"
  report_line "AC-83-16: the report" "Flow: stopped at merge"
  report_line "AC-87-7: the report" "To go on: /atdd-kit:atdd $typo_request"
fi

live_end
