#!/usr/bin/env bash
# AC-114-8 of specs/spec-approval/spec.md: while no AC and no BC of the spec file
# is unapproved, or the settings turn the wait off, record.sh records or refuses
# a test under its usual conditions alone.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/approval.sh"

# usual <name>: a failing test of AC-1 is recorded as red, and a passing one is not.
usual() {
  records_before="$(all_records)"
  try red "$spec" AC-1 tests/one.test.sh -- 'sh tests/one.test.sh'
  assert_eq "$1: a failing test, exit code" 0 "$try_code"
  assert_eq "$1: a failing test, records" "$((records_before + 1))" "$(all_records)"
  touch impl-1
  try red "$spec" AC-1 tests/one.test.sh -- 'sh tests/one.test.sh'
  assert_eq "$1: a passing test, exit code" 1 "$try_code"
  assert_contains "$1: a passing test, message" "$try_out" "not red"
  assert_eq "$1: a passing test, records" "$((records_before + 1))" "$(all_records)"
  rm impl-1
}

new_cart usual
add_ac 1
add_test 1 tests/one.test.sh
project_waits
reset_records
approve
assert_eq "record.sh approve: exit code" 0 "$approve_code"
usual "after the approval"

# A line that is no part of the terms opens nothing.
sed 's/^Layer: unit$/Layer: Unit Test/' "$spec" > spec.new && mv spec.new "$spec"
usual "after a change to the line Layer"

# The text that was approved counts again when a change to it is undone.
cp "$spec" spec.kept
reword 1
records_before="$(all_records)"
try red "$spec" AC-1 tests/one.test.sh -- 'sh tests/one.test.sh'
assert_open "after a change to the text"
mv spec.kept "$spec"
usual "after the change was undone"

# The settings turn the wait off: no approval is recorded.
new_cart off
add_ac 1
add_test 1 tests/one.test.sh
for line in 'spec_approval: none' 'spec_approval: "none"' "spec_approval: 'none'  # a comment"; do
  project_waits "$line"
  reset_records
  usual "$line"
done

# A spec file that the task leaves as it is needs no approval.
new_cart earlier
touch works-total
add_guard_test total tests/total.test.sh
add_ac 1
commit_all "before the task"
project_waits
reset_records
guard tests/total.test.sh
assert_eq "a spec file without a change: exit code of the guard" 0 "$guard_code"

finish
