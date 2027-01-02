#!/usr/bin/env bash
# AC-119-13 of specs/outdated-tests/spec.md: while the project waits, the row of
# an outdated record that the user has not approved fails, and check.sh answers
# not complete.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/approval.sh"
. "$root/tests/helpers/outdated.sh"

# not_approved <name> <row>: the row fails, and the task is not complete.
not_approved() {
  assert_eq "AC-119-13: $1: the state" "FAIL" "$(state_of "$2")"
  assert_contains "AC-119-13: $1: the row" "$(row_of "$2")" "not approved"
  assert_eq "AC-119-13: $1: exit code" 1 "$code"
  assert_eq "AC-119-13: $1: the result" "Result: not complete" "$(result)"
}

new_shop unapproved
project_waits
run_check "$spec" --all 'sh all.sh'
assert_eq "no record: exit code" 0 "$code"

outdated rewrite tests/one.test.sh 'expects 1, and the task shows 1 with tax'
run_check "$spec" --all 'sh all.sh'
not_approved "a record before the approval" outdated-1
assert_contains "AC-119-13: a record before the approval: the file" "$(row_of outdated-1)" "tests/one.test.sh"
assert_contains "AC-119-13: a record before the approval: the note" "$(note_of outdated-1)" "expects 1, and the task shows 1 with tax"

# The state stays FAIL when the task has changed the file already.
rewrite_one
outdated rewrite tests/one.test.sh 'expects 1, and the task shows 1 with tax'
run_check "$spec" --all 'sh all.sh'
not_approved "the file was changed before the approval" outdated-1

approve
run_check "$spec" --all 'sh all.sh'
assert_eq "after the approval: the state" "rewritten" "$(state_of outdated-1)"
assert_eq "after the approval: exit code" 0 "$code"

# A record that is written after the approval, next to an approved one.
outdated remove tests/total.test.sh 'checks the total without tax'
run_check "$spec" --all 'sh all.sh'
not_approved "a record after the approval" outdated-2
assert_eq "AC-119-13: a record after the approval: the approved record" "rewritten" "$(state_of outdated-1)"

# An action that changed after the approval.
approve
outdated rewrite tests/total.test.sh 'checks the total without tax'
run_check "$spec" --all 'sh all.sh'
not_approved "an action that changed after the approval" outdated-2

finish
