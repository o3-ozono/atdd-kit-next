#!/usr/bin/env bash
# AC-118-11 of specs/failures-before/spec.md: when the command of the
# completion check failed and a row has the state failed-before, check.sh prints
# one line that starts with `Failed before the task:` and names each such row,
# and answers not complete.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/testcmd.sh"
. "$root/tests/helpers/before.sh"

new_cart failed-line
old_test
old_test older
commit_all "before the task"
add_ac 1
reset_records
verify_ac 1
record_old
run_before "$spec" "the second reason" -- "sh tests/older.test.sh"

# Both recorded commands fail, and so does the command for all tests.
run_check "$spec" --all 'sh all.sh'
assert_eq "AC-118-11: two rows: exit code" 1 "$code"
assert_eq "AC-118-11: two rows: the lines that start with the text" 1 "$(lines_from "$out" "Failed before the task:")"
line="$(line_with "$out" "Failed before the task:")"
assert_contains "AC-118-11: two rows: the line names the first row" "$line" "before-1"
assert_contains "AC-118-11: two rows: the line names the second row" "$line" "before-2"
has_line "AC-118-11: two rows: the result" "$out" "Result: not complete"

# The second command passes now. The line names the first row only.
: > fixed-older
run_check "$spec" --all 'sh all.sh'
assert_eq "AC-118-11: one row: exit code" 1 "$code"
assert_eq "AC-118-11: one row: the lines that start with the text" 1 "$(lines_from "$out" "Failed before the task:")"
line="$(line_with "$out" "Failed before the task:")"
assert_contains "AC-118-11: one row: the line names the row that still fails" "$line" "before-1"
assert_not_contains "AC-118-11: one row: the line does not name the row that passes now" "$line" "before-2"
has_line "AC-118-11: one row: the result" "$out" "Result: not complete"

finish
