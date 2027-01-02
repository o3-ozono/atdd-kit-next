#!/usr/bin/env bash
# AC-119-6 of specs/outdated-tests/spec.md: while the project waits for the
# approval and an outdated record of the spec file is not approved, record.sh
# records no test for the spec file and names each such record.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/approval.sh"
. "$root/tests/helpers/outdated.sh"

# refused <name> <record>...: the last call of try recorded nothing and named
# each of the records.
refused() {
  refused_name="$1"
  shift
  assert_eq "AC-119-6: $refused_name: exit code" 1 "$try_code"
  for refused_record in "$@"; do
    assert_contains "AC-119-6: $refused_name: the name of the record" "$try_out" "$refused_record"
  done
  assert_eq "AC-119-6: $refused_name: the number of records" "$records_before" "$(all_records)"
}

# try_all <name> <record>...: every call that records a test is refused.
try_all() {
  all_name="$1"
  shift
  records_before="$(all_records)"
  try red "$spec" AC-3 tests/three.test.sh -- 'sh tests/three.test.sh'
  refused "$all_name: red" "$@"
  try held "$spec" AC-1 tests/one.test.sh -- 'sh tests/one.test.sh'
  refused "$all_name: held" "$@"
  try broken "$spec" AC-1 tests/one.test.sh -- 'sh tests/one.test.sh'
  refused "$all_name: broken" "$@"
  try broken "$spec" guard tests/total.test.sh -- 'sh tests/total.test.sh'
  refused "$all_name: broken for a guard" "$@"
  try change "$spec" AC-3 tests/three.test.sh -- 'sh tests/three.test.sh'
  refused "$all_name: change" "$@"
  try guard "$spec" tests/total.test.sh -- 'sh tests/total.test.sh'
  refused "$all_name: guard" "$@"
}

new_shop refuse
project_waits
add_ac 3
add_test 3 tests/three.test.sh
approve
assert_eq "the ACs are approved: exit code" 0 "$approve_code"

outdated rewrite tests/one.test.sh 'expects 1, and the task shows 1 with tax'
try_all "one record" outdated-1
outdated remove tests/two.test.sh 'checks step 2, which the task drops'
try_all "two records" outdated-1 outdated-2

# Only the records that are not approved are named.
approve
outdated rewrite tests/total.test.sh 'expects the total without tax'
try_all "a record after the approval" outdated-3
assert_not_contains "AC-119-6: a record after the approval: an approved record is not named" "$try_out" "outdated-1"
assert_not_contains "AC-119-6: a record after the approval: the other approved record is not named" "$try_out" "outdated-2"

# A record whose action changed after the approval is not approved.
approve
outdated remove tests/one.test.sh 'the task drops step 1'
try_all "an action that changed after the approval" outdated-1
assert_not_contains "AC-119-6: an action that changed: an approved record is not named" "$try_out" "outdated-3"

finish
