#!/usr/bin/env bash
# A regression test for the run against broken code that record.sh guard looks
# for (specs/completion-check/spec.md): a guard whose test files are all in the
# last commit is recorded without such a run, and so is a guard with a name,
# for a change that keeps the behavior.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"

# The guarding test stood before the task.
new_bug existing
guard tests/total.test.sh
assert_eq "existing: exit code" 0 "$guard_code"
assert_contains "existing: the message" "$guard_out" "Recorded guard-1"
assert_eq "existing: guard records" 1 "$(records_of guard -)"
assert_eq "existing: no run against broken code is recorded" 0 "$(records_of broken guard)"
touch impl-1
run_check "$spec" --all 'sh all.sh'
assert_eq "existing: state of the guard" "verified" "$(state_of guard-1)"
assert_contains "existing: result" "$out" "Result: complete"

# Two guarding tests stood before the task, each in its own file.
new_cart two-files
touch works-total works-remove
add_guard_test total tests/total.test.sh
add_guard_test remove tests/remove.test.sh
commit_all "before the task"
add_ac 1
reset_records
add_test 1 tests/bug.test.sh
red 1 tests/bug.test.sh
bash "$record" guard "$spec" tests/total.test.sh tests/remove.test.sh -- 'sh tests/total.test.sh && sh tests/remove.test.sh' >/dev/null 2>&1
assert_eq "two files: exit code" 0 "$?"
assert_eq "two files: guard records" 1 "$(records_of guard -)"

# A guard with a name takes a test file that is not in the last commit.
new_added named
named_out="$(bash "$record" guard tidy tests/total.test.sh -- 'sh tests/total.test.sh' 2>&1)"
assert_eq "named: exit code" 0 "$?"
assert_contains "named: the message" "$named_out" "Recorded the guarding tests"
run_check --guard tidy --no-all
assert_contains "named: result" "$out" "Result: complete"

# The same holds in a project without a commit.
new_cart named-no-commit
touch works-total
add_guard_test total tests/total.test.sh
bash "$record" guard tidy tests/total.test.sh -- 'sh tests/total.test.sh' >/dev/null 2>&1
assert_eq "named, no commit: exit code" 0 "$?"

finish
