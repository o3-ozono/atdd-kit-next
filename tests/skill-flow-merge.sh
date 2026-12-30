#!/usr/bin/env bash
# AC-83-5, AC-83-6, AC-83-7, and AC-83-16 of specs/flow/spec.md: with a flow
# that ends with `merge`, the flow skill goes on to the merge in the run that
# the user started, and does not release. The flow holds the step `issue` and
# the request names no issue, so the skill creates one issue as the rules say.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/live.sh"
. "$root/tests/helpers/flowskill.sh"
live_begin

flow_sample
write_rules "$rule_merge" "$rule_release" "$rule_issue"
set_flow none none create merge
finish_sample
run_flow "$typo_request"

if [ "$live_ran" -eq 1 ]; then
  assert_eq "AC-83-5: the typo is fixed on main in the remote" "1" "$(fixed_at main "$origin")"
  assert_eq "AC-83-5: the step lines in the texts of the run" "$(expected_step_lines)" "$(step_lines)"
  assert_eq "AC-83-6: the tags, which a release would add" "" "$(all_tags)"
  assert_eq "AC-83-7: the issues on main in the remote" "issues/1.md" "$(issues_on main "$origin")"
  report_line "AC-83-16: the report" "Flow: complete"
fi

live_end
