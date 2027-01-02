#!/usr/bin/env bash
# AC-118-9 of specs/failures-before/spec.md: check.sh runs the command of
# each before record one time in the working tree and prints the row
# before-<n>: failed-before while the command fails, passes-now when it passes.
# The row holds the start of the hash of the recorded commit and the command,
# and the line after the row holds the reason.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/testcmd.sh"
. "$root/tests/helpers/before.sh"

# shown <name> <row> <state> <command> <reason>: check.sh printed that row.
shown() {
  assert_eq "AC-118-9: $1: the state of $2" "$3" "$(state_of "$2")"
  assert_contains "AC-118-9: $1: the row $2 holds the start of the hash" "$(row_of "$2")" "$commit"
  assert_contains "AC-118-9: $1: the row $2 holds the command" "$(row_of "$2")" "$4"
  assert_contains "AC-118-9: $1: the line after the row $2 holds the reason" "$(row_after "$2")" "$5"
}

new_cart rows
old_test
old_test older
commit_all "before the task"
commit="$(git rev-parse HEAD | cut -c 1-7)"
add_ac 1
reset_records
record_old
run_before "$spec" "the second reason" -- "sh tests/older.test.sh"
assert_eq "AC-118-9: the before records" 2 "$(before_records)"

# Both commands fail.
forget_runs
run_check "$spec" --no-all
shown "both fail" before-1 failed-before "$old" "$reason"
shown "both fail" before-2 failed-before "sh tests/older.test.sh" "the second reason"
assert_eq "AC-118-9: both fail: the runs of the first command" 1 "$(old_runs)"
assert_eq "AC-118-9: both fail: the runs of the second command" 1 "$(old_runs older)"

# The second command passes now.
: > fixed-older
forget_runs
run_check "$spec" --no-all
shown "one passes" before-1 failed-before "$old" "$reason"
shown "one passes" before-2 passes-now "sh tests/older.test.sh" "the second reason"
assert_eq "AC-118-9: one passes: the runs of the first command" 1 "$(old_runs)"
assert_eq "AC-118-9: one passes: the runs of the second command" 1 "$(old_runs older)"

# A later commit does not change the commit of the row.
commit_all "a later commit"
run_check "$spec" --no-all
shown "after a later commit" before-1 failed-before "$old" "$reason"

finish
