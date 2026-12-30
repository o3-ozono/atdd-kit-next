#!/usr/bin/env bash
# AC-99-5 of specs/flow/spec.md: the request asks for two changes that do not
# depend on each other, and the flow ends with the report. The atdd skill takes
# the first task, checks its item in the task list, and ends the run. No commit
# tells a later run which task is done, so the task list has to.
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
run_flow "$split_request"

if [ "$live_ran" -eq 1 ]; then
  lists="$(cd "$proj" && ls docs/issues/*/tasks.md 2>/dev/null)"
  assert_eq "AC-99-5: the number of task lists in the folder of the sample" "1" "$(printf '%s\n' "$lists" | grep -c .)"
  list="$(printf '%s\n' "$lists" | sed -n 1p)"
  items="$(grep -E '^- \[[ x]\] ' "$proj/${list:-none}" 2>/dev/null)"
  assert_eq "AC-99-5: the marks of the items" "[x][ ]" \
    "$(printf '%s\n' "$items" | sed -E 's/^- (\[[ x]\]) .*$/\1/' | tr -d '\n')"
  in_folder=0
  [ -f "$proj/docs/usage.md" ] && in_folder=$((in_folder + 1))
  grep -q 'reciept' "$proj/README.md" || in_folder=$((in_folder + 1))
  assert_eq "AC-99-5: the changes in the folder of the sample" "1" "$in_folder"
  assert_eq "AC-99-4: the commits that the run made" "0" "$(new_commits)"
  assert_eq "AC-99-5: the task lines and the step lines of the run" "$(expected_flow_lines 2 1)" "$(flow_lines)"
  report_line "AC-99-5: the report" "Flow: task 1 of 2 complete"
  report_line "AC-99-5: the report" "To go on: /atdd-kit:atdd ${list:-docs/issues/}"
fi

live_end
