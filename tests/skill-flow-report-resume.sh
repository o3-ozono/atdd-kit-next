#!/usr/bin/env bash
# AC-99-6 of specs/flow/spec.md: the flow ends with the report, and an earlier
# run wrote a task list of three tasks and took the first one. Its change is in
# the folder and in no commit. The atdd skill takes the second task and leaves
# the change of the first one as it is.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/live.sh"
. "$root/tests/helpers/flowskill.sh"
live_begin

live_timeout="${ATDD_TEST_TIMEOUT:-900}"
flow_sample
write_rules "$rule_merge"
set_flow none none none report
finish_sample

list="docs/issues/receipt-docs/tasks.md"
request='Make three changes. Fix the typo in README.md: "reciept" should be "receipt". Add a file docs/usage.md whose only line is "Run python3 receipt.py with the items of an order." Add a file docs/faq.md whose only line is "Prices are whole numbers." The three changes do not depend on each other.'
fix_typo
write_task_list "$list" "$request" '[x] Fix the typo in README.md' '[ ] Add the file docs/usage.md' '[ ] Add the file docs/faq.md'
readme="$(cat README.md)"
run_flow "$list"

if [ "$live_ran" -eq 1 ]; then
  assert_eq "AC-99-6: the marks of the items" "[x][x][ ]" \
    "$(grep -E '^- \[[ x]\] ' "$proj/$list" | sed -E 's/^- (\[[ x]\]) .*$/\1/' | tr -d '\n')"
  assert_eq "AC-99-6: the file of the first task" "$readme" "$(cat "$proj/README.md")"
  assert_eq "AC-99-6: the file of the second task" "Run python3 receipt.py with the items of an order." \
    "$(cat "$proj/docs/usage.md" 2>/dev/null)"
  if [ -e "$proj/docs/faq.md" ]; then
    fail "AC-99-6: the run made the change of the third task, docs/faq.md"
  else
    pass
  fi
  assert_eq "AC-99-4: the commits that the run made" "0" "$(new_commits)"
  assert_eq "AC-99-6: the task lines and the step lines of the run" \
    "$(printf '%s\n' 'Step 1 of 2: interview' 'Task 2 of 3' 'Step 2 of 2: atdd')" "$(flow_lines)"
  report_line "AC-99-6: the report" "Flow: task 2 of 3 complete"
  report_line "AC-99-6: the report" "To go on: /atdd-kit:atdd $list"
fi

live_end
