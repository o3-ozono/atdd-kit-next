#!/usr/bin/env bash
# AC-18 of specs/completion-check/spec.md: an AC is recorded as held before the
# implementation, not after it.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"

new_reworded late
add_ac 3
add_test 3 tests/three.test.sh
red 3 tests/three.test.sh
touch impl-3
held 1 tests/one.test.sh
assert_eq "late: exit code" 1 "$held_code"
assert_contains "late: message" "$held_out" "before the implementation"
assert_contains "late: nothing was recorded" "$held_out" "Nothing was recorded"
assert_eq "late: held records of the AC" 0 "$(held_records 1)"

# With two red ACs, one of them still fails after the first was implemented.
new_reworded half
add_ac 3
add_ac 4
add_test 3 tests/three.test.sh
add_test 4 tests/four.test.sh
red 3 tests/three.test.sh
red 4 tests/four.test.sh
touch impl-3
held 1 tests/one.test.sh
assert_eq "half: exit code" 0 "$held_code"
assert_eq "half: held records of the AC" 1 "$(held_records 1)"

finish
