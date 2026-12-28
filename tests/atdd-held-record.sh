#!/usr/bin/env bash
# AC-12 of specs/completion-check/spec.md: record.sh held records the test of an
# AC whose text changed in the task and whose test passes before the implementation.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"

new_reworded record
held 1 tests/one.test.sh
assert_eq "record: exit code" 0 "$held_code"
assert_contains "record: message" "$held_out" "Recorded AC-1 as held"
assert_eq "record: held records of the AC" 1 "$(held_records 1)"

# Without reset, the last commit tells what stood before the task.
new_cart no-reset
add_ac 1
add_test 1 tests/one.test.sh
touch impl-1
commit_all "first task"
reword 1
held 1 tests/one.test.sh
assert_eq "no reset: exit code" 0 "$held_code"
assert_eq "no reset: held records of the AC" 1 "$(held_records 1)"

finish
