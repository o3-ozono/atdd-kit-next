#!/usr/bin/env bash
# AC-85-5 of specs/flow/spec.md: the request asks for two changes that do not
# depend on each other, and the flow holds the steps `issue` and `release`. The
# atdd skill creates one issue for each task, merges each task, and releases
# one time after the last merge. The request names no issue, so the task list
# lives in a folder with a short name.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/live.sh"
. "$root/tests/helpers/flowskill.sh"
live_begin

# The run takes two tasks through the flow, so it is longer.
live_timeout="${ATDD_TEST_TIMEOUT:-1200}"
flow_sample
write_rules "$rule_merge" "$rule_release" "$rule_issue"
set_flow none none create release
finish_sample
run_flow "$split_request"

if [ "$live_ran" -eq 1 ]; then
  merges="$(main_merges)"
  assert_eq "AC-85-3: the merges on main in the remote" "2" "$(printf '%s\n' "$merges" | grep -c .)"
  assert_eq "AC-85-5: the tags in the remote" "v1" "$(origin_tags)"
  assert_eq "AC-85-5: the changes at the tag" "2" "$(changes_at v1 "$origin")"
  assert_eq "AC-85-5: the commit of the tag" "$(origin_main)" "$(git --git-dir "$origin" rev-parse -q --verify 'v1^{commit}' 2>/dev/null)"
  assert_eq "AC-85-1: the issues on main in the remote, one for each task" "issues/1.md issues/2.md" "$(issues_on main "$origin" | tr '\n' ' ' | sed 's/ $//')"

  lists="$(task_lists_at main "$origin")"
  assert_eq "AC-83-11: the number of task lists on main in the remote" "1" "$(printf '%s\n' "$lists" | grep -c .)"
  if printf '%s\n' "$lists" | grep -Eq '^docs/issues/[a-z][a-z0-9-]*/tasks[.]md$'; then
    pass
  else
    fail "AC-83-11: the folder of the task list has no short name: $lists"
  fi
  assert_eq "AC-85-2: the items on main in the remote" "[x][x]" "$(marks_at main "$(printf '%s\n' "$lists" | sed -n 1p)" "$origin")"

  assert_eq "AC-85-5: the task lines and the step lines of the run" "$(expected_flow_lines 2)" "$(flow_lines)"
  report_line "AC-83-16: the report" "Flow: complete"
fi

live_end
