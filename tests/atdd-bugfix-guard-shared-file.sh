#!/usr/bin/env bash
# AC-7 of specs/completion-check/spec.md: an AC and a guard can share one test file.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"

only_guards="grep works tests/cart.test.sh | sh"

new_cart ac-first
add_ac 1
reset_records
touch works-total
add_test 1 tests/cart.test.sh
red 1 tests/cart.test.sh
add_guard_test total tests/cart.test.sh
see_guard_broken total tests/cart.test.sh "$only_guards"
guard tests/cart.test.sh "$only_guards"
touch impl-1
run_check "$spec" --all 'sh all.sh'
assert_eq "AC first: state of the AC" "verified" "$(state_of AC-1)"
assert_eq "AC first: state of the guard" "verified" "$(state_of guard-1)"
assert_contains "AC first: result" "$out" "Result: complete"

new_cart guard-first
add_ac 1
reset_records
touch works-total
add_guard_test total tests/cart.test.sh
see_guard_broken total tests/cart.test.sh "$only_guards"
guard tests/cart.test.sh "$only_guards"
add_test 1 tests/cart.test.sh
red 1 tests/cart.test.sh
touch impl-1
run_check "$spec" --all 'sh all.sh'
assert_eq "guard first: state of the AC" "verified" "$(state_of AC-1)"
assert_eq "guard first: state of the guard" "verified" "$(state_of guard-1)"
assert_contains "guard first: result" "$out" "Result: complete"

finish
