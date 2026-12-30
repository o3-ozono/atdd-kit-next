#!/usr/bin/env bash
# AC-83-5 and AC-83-8 of specs/flow/spec.md: with a flow that ends with
# `release`, the atdd skill goes on to the release in the run that the user
# started. The flow holds the step `issue` and the request names an issue, so
# the skill creates no issue.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/live.sh"
. "$root/tests/helpers/flowskill.sh"
live_begin

flow_sample
write_rules "$rule_merge" "$rule_release" "$rule_issue"
mkdir -p issues
printf 'The README holds a typo\n\nThe README says "reciept". The word is "receipt".\n' > issues/1.md
set_flow none none create release
finish_sample
run_flow 'Fix the typo in README.md that #1 reports: "reciept" should be "receipt".'

if [ "$live_ran" -eq 1 ]; then
  assert_eq "AC-83-5: the typo is fixed on main in the remote" "1" "$(fixed_at main "$origin")"
  assert_eq "AC-83-5: the tags in the remote" "v1" "$(origin_tags)"
  assert_eq "AC-83-8: the issues on main in the remote" "issues/1.md" "$(issues_on main "$origin")"
  assert_eq "AC-83-8: the issues in the folder of the sample" "1.md" "$(ls "$proj/issues")"
fi

live_end
