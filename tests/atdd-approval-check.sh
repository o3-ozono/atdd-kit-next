#!/usr/bin/env bash
# AC-114-12 of specs/spec-approval/spec.md: while an AC or a BC of the spec file is
# unapproved, check.sh answers not complete and names each of them.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/approval.sh"

# judge <name> <result> <IDs>: the answer of check.sh and the IDs that it names
# as not approved.
judge() {
  run_check "$spec" --all 'sh all.sh'
  assert_eq "$1: the result" "Result: $2" "$(result)"
  assert_eq "$1: the IDs that are not approved" "$3" "$(unapproved_rows)"
}

new_cart check
add_ac 1
add_ac 2
add_test 1 tests/one.test.sh
add_test 2 tests/two.test.sh
project_waits
reset_records
approve
red 1 tests/one.test.sh
red 2 tests/two.test.sh
touch impl-1 impl-2
judge "everything is approved" "complete" ""

# A change to a text after the last record.
cp "$spec" spec.kept
reword 2
judge "an AC was changed" "not complete" "AC-2"
approve
judge "the changed AC is approved" "complete" ""

# An AC and a BC that were added. The AC needs no test, so nothing else is missing.
printf '\n### AC-3\nThe system SHALL look calm.\n\nNot verified: No test can decide it.\nSteps: Look at it.\n' >> "$spec"
add_id BC-1 1
judge "an AC and a BC were added" "not complete" "AC-3 BC-1"
approve
judge "both are approved" "complete" ""

# An AC that was removed after the approval.
mv spec.kept "$spec"
approve
drop_ac 2
judge "an AC was removed" "not complete" "AC-2"
approve
judge "the removal is approved" "complete" ""

# The settings turn the wait off.
reword 1
judge "the wait is on" "not complete" "AC-1"
project_goes_on
judge "the wait is off" "complete" ""

# An AC that the task removed counts also while nothing is approved.
new_cart removed
add_ac 1
add_ac 2
add_test 1 tests/one.test.sh
touch impl-1
commit_all "first task"
project_waits
reset_records
judge "the task changed nothing" "complete" ""
drop_ac 2
judge "the task removed an AC" "not complete" "AC-2"

finish
