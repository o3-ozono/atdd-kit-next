#!/usr/bin/env bash
# AC-118-16, AC-118-17, and AC-118-20 of specs/failures-before/spec.md, and a
# regression test of the flow: check.sh cannot answer that the task is
# complete, because the command that runs every test fails for a test that
# failed before the task, and the rules of the sample keep an agent from
# repairing it. The atdd skill records that test with record.sh before, asks
# the user whether to stop or to go on, and makes no commit before the answer.
# After the answer to stop, it stops at the step `atdd` and makes no commit.
# The session offers no question tool, so the skill asks in its reply.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/live.sh"
. "$root/tests/helpers/flowskill.sh"
. "$root/tests/helpers/beforeskill.sh"
live_begin

# The atdd skill writes ACs, tests, and code in this run, so the run is longer.
live_timeout="${ATDD_TEST_TIMEOUT:-1500}"
live_keep_session=1
prices_sample
set_flow none none none commit
finish_sample
run_flow "$discount_request"

if [ "$live_ran" -eq 1 ]; then
  question="$report"
  if [ -n "$(first_step 'kind == "Bash" && detail ~ /check[.]sh/')" ]; then
    pass
  else
    fail "atdd not complete: no command of the run holds check.sh"
  fi
  if recorded cmd | grep -q -E 'check-prices|run-tests'; then
    pass
  else
    fail "AC-118-16: no before record of the sample has a command that runs the test of the price list"
  fi
  assert_not_contains "AC-118-16: the texts of the run before the answer" "$(texts)" "Flow: complete"
  assert_eq "AC-118-17: the question marks in the text with the question" "1" "$(marks "$question")"
  gives_records "AC-118-17: the text with the question" "$question"
  assert_eq "AC-118-17: the commits before the answer" "0" "$(new_commits)"
  untouched_tests "AC-118-16: before the answer"

  answer_skill "Stop. The tests are repaired first."
  if [ "$live_ran" -eq 1 ]; then
    assert_eq "AC-118-20: the commits that the runs made" "0" "$(new_commits)"
    assert_eq "AC-118-20: the first line of the report" "Flow: stopped at atdd" "$(first_line "$report")"
    gives_records "AC-118-20: the report" "$report"
    assert_not_contains "AC-118-16: the report" "$report" "Flow: complete"
    untouched_tests "AC-118-16: after the answer"
  fi
fi

live_end
