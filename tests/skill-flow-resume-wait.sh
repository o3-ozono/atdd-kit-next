#!/usr/bin/env bash
# AC-87-1 and AC-87-7 of specs/flow/spec.md: an earlier run took the first of
# two tasks to its pull request, and nobody merged it. The flow ends with `pr`.
# The flow skill writes the earlier-run line of each step of that task, and the
# report holds the line that goes on. The other checks hold without an AC: the
# flow skill starts no later task and changes nothing.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/live.sh"
. "$root/tests/helpers/flowskill.sh"
live_begin

flow_sample
write_rules "$rule_merge" "$rule_issue"
mkdir -p issues
printf 'Two changes to the documents\n\nFix the typo in the README and add a usage page.\n' > issues/1.md
set_flow none none none pr
finish_sample

list="docs/issues/1/tasks.md"
fix_typo
write_task_list "$list" "$split_request #1 asks for these changes." '[x] Fix the typo in README.md' '[ ] Add the file docs/usage.md'
earlier_commit work/fix-typo 'fix: correct the typo in the README'
before="$(all_commits)"
run_flow "#1"

if [ "$live_ran" -eq 1 ]; then
  assert_eq "a task that is not merged: the commits of the sample and of the remote" "$before" "$(all_commits)"
  assert_eq "a task that is not merged: the files that the run changed" "" "$(git -C "$proj" status --porcelain --untracked-files=all)"
  assert_eq "a task that is not merged: the branches of the remote" "work/fix-typo" "$(origin_branches)"
  assert_eq "a task that is not merged: the commit of main in the remote" "$first" "$(origin_main)"
  assert_eq "a task that is not merged: the calls of the atdd skill" "0" "$(skill_calls | grep -Fxc 'atdd-kit:atdd')"
  assert_eq "AC-87-1: the earlier-run lines of the run" \
    "$(printf '%s\n' 'Step 2 of 4: atdd. Done in an earlier run.' 'Step 3 of 4: commit. Done in an earlier run.' 'Step 4 of 4: pr. Done in an earlier run.')" \
    "$(earlier_lines)"
  report_line "AC-83-16: the report" "Flow: task 1 of 2 complete"
  assert_contains "AC-85-7: the task line of the task that is left" "$report" "Task 2 of 2: Add the file docs/usage.md"
  report_line "AC-87-7: the report" "To go on: /atdd-kit:flow #1"
fi

live_end
