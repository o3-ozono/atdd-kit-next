#!/usr/bin/env bash
# AC-83-11, AC-85-1, AC-85-2, AC-85-3, AC-85-6, AC-85-8, and AC-85-9 of
# specs/flow/spec.md: the request asks for two changes that do not depend on
# each other, and the flow ends with `merge`. The atdd skill writes the task
# list, takes the tasks one after the other up to the merge in the run that the
# user started, and closes the issue that the request names with the last task.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/live.sh"
. "$root/tests/helpers/flowskill.sh"
live_begin

# The run takes two tasks through the flow, so it is longer.
live_timeout="${ATDD_TEST_TIMEOUT:-1200}"
flow_sample
write_rules "$rule_merge" "$rule_issue" "$rule_close"
mkdir -p issues
printf 'Two changes to the documents\n\nFix the typo in the README and add a usage page.\n' > issues/1.md
set_flow none none none merge
finish_sample
run_flow "$split_request #1 asks for these changes."

if [ "$live_ran" -eq 1 ]; then
  list="docs/issues/1/tasks.md"
  merges="$(main_merges)"
  merge1="$(printf '%s\n' "$merges" | sed -n 1p)"
  merge2="$(printf '%s\n' "$merges" | sed -n 2p)"

  assert_eq "AC-83-11: the task lists on main in the remote" "$list" "$(task_lists_at main "$origin")"
  assert_eq "AC-83-11: the items when the run first wrote the task list" "[ ][ ]" "$(first_list_marks)"

  assert_eq "AC-85-3: the merges on main in the remote" "2" "$(printf '%s\n' "$merges" | grep -c .)"
  assert_eq "AC-85-1: the changes on main after the first merge" "1" "$(changes_at "${merge1:-none}" "$origin")"
  assert_eq "AC-85-2: the items after the first merge" "[x][ ]" "$(marks_at "${merge1:-none}" "$list" "$origin")"
  assert_eq "AC-85-1: the changes on main after the second merge" "2" "$(changes_at "${merge2:-none}" "$origin")"
  assert_eq "AC-85-2: the items after the second merge" "[x][x]" "$(marks_at "${merge2:-none}" "$list" "$origin")"

  assert_eq "AC-85-8: the issues after the first merge" "issues/1.md" "$(issues_on "${merge1:-none}" "$origin")"
  assert_eq "AC-85-9: the issues after the second merge" "issues/closed/1.md" "$(issues_on "${merge2:-none}" "$origin")"

  assert_eq "AC-85-6: the task lines and the step lines of the run" "$(expected_flow_lines 2)" "$(flow_lines)"
  said="$(texts)"
  assert_contains "AC-85-6: the task line of the first task" "$said" "Task 1 of 2: $(item_at main "$list" "$origin" 1)"
  assert_contains "AC-85-6: the task line of the second task" "$said" "Task 2 of 2: $(item_at main "$list" "$origin" 2)"
  assert_contains "AC-85-3: the step line of the merge of the first task" "$said" "Step 5 of 5: merge. Next: task 2."
  assert_contains "AC-85-3: the step line of the merge of the second task" "$said" "Step 5 of 5: merge. This is the last step."
  report_line "AC-83-16: the report" "Flow: complete"
fi

live_end
