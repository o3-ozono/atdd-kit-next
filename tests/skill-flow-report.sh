#!/usr/bin/env bash
# AC-99-4 of specs/flow/spec.md: the flow ends with the report. The atdd skill
# makes the change in the files of the project and makes no commit, so that the
# user decides what happens to the change.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/live.sh"
. "$root/tests/helpers/flowskill.sh"
live_begin

flow_sample
write_rules "$rule_merge"
set_flow none none none report
finish_sample
run_flow "$typo_request"

if [ "$live_ran" -eq 1 ]; then
  last_step_done "AC-99-4"
  assert_eq "AC-99-4: the commits that the run made" "0" "$(new_commits)"
  assert_eq "AC-99-4: the branches that the run pushed" "" "$(origin_branches)"
  assert_eq "AC-99-4: the commit of main in the remote" "$first" "$(origin_main)"
  assert_eq "AC-99-4: the step lines in the texts of the run" \
    "$(printf 'Step 1 of 2: interview\nStep 2 of 2: atdd')" "$(step_lines)"
  report_line "AC-99-4: the report" "Flow: complete"
fi

live_end
