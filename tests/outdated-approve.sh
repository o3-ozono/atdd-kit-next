#!/usr/bin/env bash
# AC-119-7 of specs/outdated-tests/spec.md: record.sh approve approves each
# outdated record that the spec file has at that time.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/approval.sh"
. "$root/tests/helpers/outdated.sh"

new_shop approve
project_waits
add_ac 3
add_test 3 tests/three.test.sh
outdated rewrite tests/one.test.sh 'expects 1, and the task shows 1 with tax'
outdated remove tests/two.test.sh 'checks step 2, which the task drops'
rows
assert_eq "before the approval: the first record" "FAIL" "$(state_of outdated-1)"
assert_eq "before the approval: the second record" "FAIL" "$(state_of outdated-2)"

approve
assert_eq "AC-119-7: exit code of record.sh approve" 0 "$approve_code"
rows
assert_eq "AC-119-7: the first record is approved" "not-rewritten" "$(state_of outdated-1)"
assert_eq "AC-119-7: the second record is approved" "not-removed" "$(state_of outdated-2)"
try red "$spec" AC-3 tests/three.test.sh -- 'sh tests/three.test.sh'
assert_eq "AC-119-7: a test is recorded after the approval" 0 "$try_code"

# A record that is written later is not approved, and the others stay approved.
outdated rewrite tests/total.test.sh 'expects the total without tax'
rows
assert_eq "a later record is not approved" "FAIL" "$(state_of outdated-3)"
assert_eq "a later record: the first record stays approved" "not-rewritten" "$(state_of outdated-1)"
approve
rows
assert_eq "AC-119-7: the later record is approved by the next approval" "not-rewritten" "$(state_of outdated-3)"

# A record whose action changes later is not approved. A note alone can change.
outdated rewrite tests/two.test.sh 'the task keeps step 2 with another number'
rows
assert_eq "an action that changed is not approved" "FAIL" "$(state_of outdated-2)"
approve
outdated rewrite tests/two.test.sh 'another note for the same action'
rows
assert_eq "AC-119-7: a note that changed leaves the record approved" "not-rewritten" "$(state_of outdated-2)"

# record.sh reset starts a new task: no outdated record is left.
reset_records
rows
assert_eq "after record.sh reset: the rows of outdated records" "" "$(outdated_rows)"
outdated rewrite tests/one.test.sh 'a record of the next task'
rows
assert_eq "after record.sh reset: a new record is not approved" "FAIL" "$(state_of outdated-1)"

finish
