#!/usr/bin/env bash
# AC-118-12 of specs/failures-before/spec.md: when only the command of the
# completion check fails and a row has the state failed-before, check.sh prints
# one line that starts with `Only the command fails:`, and answers not complete.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/testcmd.sh"
. "$root/tests/helpers/before.sh"

# Every AC of the task is verified, and the command for all tests fails.
before_cart only
verify_ac 1
record_old
run_check "$spec" --all 'sh all.sh'
assert_eq "AC-118-12: a verified AC: the state of the AC" "verified" "$(state_of AC-1)"
assert_eq "AC-118-12: a verified AC: exit code" 1 "$code"
assert_eq "AC-118-12: a verified AC: the lines that start with the text" 1 "$(lines_from "$out" "Only the command fails:")"
has_line "AC-118-12: a verified AC: the result" "$out" "Result: not complete"

# An AC of an earlier task fails only because the command fails. Its row
# depends on the command, so the line still comes.
new_cart earlier
old_test
add_ac 1
commit_all "before the task"
add_ac 2
reset_records
verify_ac 2
forget_runs
record_old
run_check "$spec" --all 'sh all.sh'
assert_eq "AC-118-12: an AC of an earlier task: the state of that AC" "FAIL" "$(state_of AC-1)"
assert_eq "AC-118-12: an AC of an earlier task: the state of the AC of the task" "verified" "$(state_of AC-2)"
assert_eq "AC-118-12: an AC of an earlier task: exit code" 1 "$code"
assert_eq "AC-118-12: an AC of an earlier task: the lines that start with the text" 1 "$(lines_from "$out" "Only the command fails:")"
has_line "AC-118-12: an AC of an earlier task: the result" "$out" "Result: not complete"

finish
