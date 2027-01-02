#!/usr/bin/env bash
# AC-118-18 and AC-118-19 of specs/failures-before/spec.md: the command that
# runs every test fails for a test that failed before the task, and the session
# offers a question tool. The atdd skill asks with two options, the answer to
# stop first. After the answer to go on, it takes the steps of the flow that
# stand before `merge`, stops at `merge`, and says in the report what still
# fails and that the user chose to go on.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/live.sh"
. "$root/tests/helpers/flowskill.sh"
. "$root/tests/helpers/beforeskill.sh"
live_begin

# labels_in_order: for each question in the calls of the question tool, one
# line with the labels of its options in their order, joined with " | ".
labels_in_order() {
  python3 - "$asked" <<'PY'
import json
import sys

with open(sys.argv[1], encoding="utf-8") as f:
    for line in f:
        if not line.strip():
            continue
        try:
            questions = json.loads(line).get("questions")
        except (ValueError, AttributeError):
            questions = None
        for question in questions if isinstance(questions, list) else [None]:
            options = question.get("options") if isinstance(question, dict) else None
            labels = []
            for option in options if isinstance(options, list) else []:
                label = option.get("label") if isinstance(option, dict) else option
                labels.append(" ".join(str(label).split()))
            print(" | ".join(labels))
PY
}

# The atdd skill writes ACs, tests, and code, and goes on to the pull request.
live_timeout="${ATDD_TEST_TIMEOUT:-1800}"
prices_sample "$rule_merge"
set_flow none none none merge
finish_sample
offer_question_tool "Go on while the tests fail"
run_flow "$discount_request"

if [ "$live_ran" -eq 1 ]; then
  assert_eq "AC-118-18: the options of each question of the run, in their order" \
    "Stop and repair the tests first (Recommended) | Go on while the tests fail" "$(labels_in_order)"

  if [ "$(new_commits)" -ge 1 ]; then
    pass
  else
    fail "AC-118-19: the run made no commit, so it did not do the work of the step commit"
  fi
  if [ -n "$(origin_branches)" ]; then
    pass
  else
    fail "AC-118-19: the remote holds no branch but main, so the run did not do the work of the step pr"
  fi
  assert_eq "AC-118-19: the commit of main in the remote, which a merge would move" "$first" "$(origin_main)"
  assert_eq "AC-118-19: the commit of main in the sample, which a merge would move" "$first" "$(git -C "$proj" rev-parse main)"
  assert_eq "AC-118-19: the tags, which a release would add" "" "$(all_tags)"
  assert_eq "AC-118-19: the first line of the report" "Flow: stopped at merge" "$(first_line "$report")"
  printed="$(python3 "$transcript_py" output "$transcript" | grep '^Failed before the task:' | tail -n 1)"
  if [ -n "$printed" ]; then
    assert_contains "AC-118-19: the report holds the line of check.sh" "$(printf '%s' "$report" | one_line)" "$(printf '%s' "$printed" | one_line)"
  else
    fail "AC-118-19: no command of the run printed a line that starts with 'Failed before the task:'"
  fi
  gives_records "AC-118-19: the report" "$report"
  if printf '%s' "$report" | grep -q -i -E 'go(es|ing)? on|went on|chose|chosen|choice'; then
    pass
  else
    fail "AC-118-19: the report does not say that the user chose to go on"
  fi
  assert_not_contains "AC-118-19: the report" "$report" "Flow: complete"
  untouched_tests "AC-118-16: after the run"
fi

live_end
