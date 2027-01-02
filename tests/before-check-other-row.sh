#!/usr/bin/env bash
# AC-118-13 of specs/failures-before/spec.md: when a row fails that does not
# depend on the command of the completion check, check.sh prints no line that
# starts with `Only the command fails:`.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/testcmd.sh"
. "$root/tests/helpers/before.sh"

# The test of the AC of the task still fails.
before_cart red-ac
add_test 1 tests/ac-1.check.sh
red 1 tests/ac-1.check.sh
record_old
run_check "$spec" --all 'sh all.sh'
assert_eq "AC-118-13: a test of the task fails: the state of the AC" "FAIL" "$(state_of AC-1)"
no_line "AC-118-13: a test of the task fails" "$out" "Only the command fails:"
has_line "AC-118-13: a test of the task fails: the line of the rows" "$out" "Failed before the task:"
assert_eq "AC-118-13: a test of the task fails: exit code" 1 "$code"

# The AC of the task has no record.
before_cart no-record
record_old
run_check "$spec" --all 'sh all.sh'
assert_eq "AC-118-13: an AC without a record: the state of the AC" "FAIL" "$(state_of AC-1)"
no_line "AC-118-13: an AC without a record" "$out" "Only the command fails:"
assert_eq "AC-118-13: an AC without a record: exit code" 1 "$code"

# A guard of the spec file fails.
new_cart guard-fails
old_test
touch works-total
add_guard_test total tests/total.check.sh
commit_all "before the task"
add_ac 1
reset_records
add_test 1 tests/ac-1.check.sh
red 1 tests/ac-1.check.sh
guard tests/total.check.sh
: > impl-1
record_old
rm works-total
run_check "$spec" --all 'sh all.sh'
assert_eq "AC-118-13: a guard fails: the state of the guard" "FAIL" "$(state_of guard-1)"
no_line "AC-118-13: a guard fails" "$out" "Only the command fails:"
assert_eq "AC-118-13: a guard fails: exit code" 1 "$code"

finish
