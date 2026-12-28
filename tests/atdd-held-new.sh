#!/usr/bin/env bash
# AC-16 of specs/completion-check/spec.md: record.sh held records nothing for an
# AC that did not stand before the task.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"

new_reworded new
add_ac 3
add_test 3 tests/three.test.sh
touch impl-3
held 3 tests/three.test.sh
assert_eq "new: exit code" 1 "$held_code"
assert_contains "new: message" "$held_out" "needs red"
assert_contains "new: nothing was recorded" "$held_out" "Nothing was recorded"
assert_eq "new: held records of the AC" 0 "$(held_records 3)"

# A project without a commit has no AC that stood before the task.
new_cart first
add_ac 1
reset_records
add_test 1 tests/one.test.sh
touch impl-1
held 1 tests/one.test.sh
assert_eq "first: exit code" 1 "$held_code"
assert_contains "first: message" "$held_out" "needs red"
assert_eq "first: held records of the AC" 0 "$(held_records 1)"

finish
