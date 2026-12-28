#!/usr/bin/env bash
# AC-22 of specs/completion-check/spec.md: check.sh shows an ID with an issue
# number in front as verified when its test was red and passes now.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"

new_cart check
add_id 12-AC-1 1
add_id 12-BC-1 2
reset_records
add_id_test 12-AC-1 1 tests/one.test.sh
add_id_test 12-BC-1 2 tests/two.test.sh
red_id 12-AC-1 tests/one.test.sh
red_id 12-BC-1 tests/two.test.sh
touch impl-1 impl-2
run_check "$spec" --all 'sh all.sh'
assert_eq "check: state of the AC" "verified" "$(state_of 12-AC-1)"
assert_eq "check: state of the BC" "verified" "$(state_of 12-BC-1)"
assert_eq "check: exit code" 0 "$code"
assert_contains "check: result" "$out" "Result: complete"

# A spec file whose only AC has an issue number has an AC.
assert_not_contains "check: the spec file has an AC" "$out" "no AC heading"

finish
