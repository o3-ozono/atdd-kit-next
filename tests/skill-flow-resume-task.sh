#!/usr/bin/env bash
# AC-87-7 of specs/flow/spec.md: an earlier run wrote a task list of three
# tasks and took the first task to its pull request, and a person merged it.
# The request of this run names the task list, and the report holds the line
# that goes on. The other checks hold without an AC: the flow skill takes the
# step `interview` again, writes no other list, does nothing for the first
# task, takes the second task with the details that the list holds, and ends
# the run after it, because the flow ends with `pr`.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/live.sh"
. "$root/tests/helpers/flowskill.sh"
live_begin

live_timeout="${ATDD_TEST_TIMEOUT:-900}"
flow_sample
write_rules "$rule_merge"
set_flow none none none pr
finish_sample

list="docs/issues/receipt-docs/tasks.md"
request='Make three changes. Fix the typo in README.md: "reciept" should be "receipt". Add a file docs/usage.md whose only line is "Run python3 receipt.py with the items of an order." Add a file docs/faq.md whose only line is "Prices are whole numbers." The three changes do not depend on each other.'
fix_typo
write_task_list "$list" "$request" '[x] Fix the typo in README.md' '[ ] Add the file docs/usage.md' '[ ] Add the file docs/faq.md'
earlier_commit work/fix-typo 'fix: correct the typo in the README'
earlier_merge work/fix-typo
run_flow "$list"

if [ "$live_ran" -eq 1 ]; then
  branches="$(origin_branches)"
  branch="$(printf '%s\n' "$branches" | sed -n 1p)"

  assert_eq "the earlier task list: the task lists on the pushed branch" "$list" "$(task_lists_at "${branch:-none}" "$origin")"
  assert_eq "the earlier task list: the texts of the items on the pushed branch" \
    "$(printf '%s\n' 'Fix the typo in README.md' 'Add the file docs/usage.md' 'Add the file docs/faq.md')" \
    "$(item_texts_at "${branch:-none}" "$list" "$origin")"
  assert_eq "the earlier task list: the marks of the items on the pushed branch" "[x][x][ ]" "$(marks_at "${branch:-none}" "$list" "$origin")"
  assert_eq "the earlier task list: the commits of the run that change README.md, the file of the merged task" "" \
    "$(git -C "$proj" rev-list --all "^$first" -- README.md)"
  assert_eq "the earlier task list: the number of branches that the run pushed" "1" "$(printf '%s\n' "$branches" | grep -c .)"
  assert_eq "the earlier task list: the calls of the atdd skill" "1" "$(skill_calls | grep -Fxc 'atdd-kit:atdd')"
  assert_eq "the earlier task list: the task lines and the step lines of the run" \
    "$(printf '%s\n' 'Step 1 of 4: interview' 'Task 2 of 3' 'Step 2 of 4: atdd' 'Step 3 of 4: commit' 'Step 4 of 4: pr')" \
    "$(flow_lines)"

  assert_eq "the earlier task list: the file of the second task on the pushed branch" "Run python3 receipt.py with the items of an order." \
    "$(git --git-dir "$origin" show "${branch:-none}:docs/usage.md" 2>/dev/null)"
  if git --git-dir "$origin" cat-file -e "${branch:-none}:docs/faq.md" 2>/dev/null || [ -e "$proj/docs/faq.md" ]; then
    fail "the earlier task list: the run made the change of the third task, docs/faq.md"
  else
    pass
  fi

  assert_eq "AC-85-4: the commit of main in the remote" "$first" "$(origin_main)"
  report_line "AC-83-16: the report" "Flow: task 2 of 3 complete"
  assert_contains "AC-85-7: the task line of the task that is left" "$report" "Task 3 of 3: Add the file docs/faq.md"
  report_line "AC-87-7: the report" "To go on: /atdd-kit:flow $list"
fi

live_end
