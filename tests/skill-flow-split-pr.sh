#!/usr/bin/env bash
# AC-83-16, AC-85-4, AC-85-7, and AC-85-8 of specs/flow/spec.md: the request
# asks for two changes that do not depend on each other, and the flow ends with
# `pr`. The flow skill takes the first task up to the pull request, ends the
# run, and names the task that is left in the report.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/live.sh"
. "$root/tests/helpers/flowskill.sh"
live_begin

live_timeout="${ATDD_TEST_TIMEOUT:-900}"
flow_sample
write_rules "$rule_merge" "$rule_issue" "$rule_close"
mkdir -p issues
printf 'Two changes to the documents\n\nFix the typo in the README and add a usage page.\n' > issues/1.md
set_flow none none none pr
finish_sample
run_flow "$split_request #1 asks for these changes."

if [ "$live_ran" -eq 1 ]; then
  list="docs/issues/1/tasks.md"
  branches="$(origin_branches)"
  branch="$(printf '%s\n' "$branches" | sed -n 1p)"

  assert_eq "AC-85-4: the commit of main in the remote" "$first" "$(origin_main)"
  assert_eq "AC-85-4: the number of branches that the run pushed" "1" "$(printf '%s\n' "$branches" | grep -c .)"
  assert_eq "AC-85-4: the changes on the pushed branch" "1" "$(changes_at "${branch:-none}" "$origin")"
  assert_eq "AC-85-4: the calls of the atdd skill" "1" "$(skill_calls | grep -Fxc 'atdd-kit:atdd')"
  in_folder=0
  [ -f "$proj/docs/usage.md" ] && in_folder=$((in_folder + 1))
  grep -q 'reciept' "$proj/README.md" || in_folder=$((in_folder + 1))
  assert_eq "AC-85-4: the changes in the folder of the sample" "1" "$in_folder"

  assert_eq "AC-83-11: the task lists on the pushed branch" "$list" "$(task_lists_at "${branch:-none}" "$origin")"
  assert_eq "AC-85-2: the items on the pushed branch" "[x][ ]" "$(marks_at "${branch:-none}" "$list" "$origin")"
  assert_eq "AC-85-8: the issues on the pushed branch" "issues/1.md" "$(issues_on "${branch:-none}" "$origin")"

  assert_eq "AC-85-6: the task lines and the step lines of the run" "$(expected_flow_lines 2 1)" "$(flow_lines)"
  report_line "AC-83-16: the report" "Flow: task 1 of 2 complete"
  assert_not_contains "AC-83-16: the report" "$report" "Flow: complete"
  assert_not_contains "AC-83-16: the report" "$report" "Flow: stopped at"
  assert_contains "AC-85-7: the task line of the task that is left" "$report" "Task 2 of 2: $(item_at "${branch:-none}" "$list" "$origin" 2)"
  assert_contains "AC-87-5: the lines below the items of the task list on the pushed branch" \
    "$(below_items_at "${branch:-none}" "$list" "$origin")" "$split_request #1 asks for these changes."
fi

live_end
