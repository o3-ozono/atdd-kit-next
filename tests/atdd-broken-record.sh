#!/usr/bin/env bash
# AC-21-1 of specs/completion-check/spec.md: record.sh broken records a run of
# the test of an AC or a BC whose command fails, and its message names
# record.sh held.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"

new_reworded_unseen record
see_broken 1 tests/one.test.sh
assert_eq "record: exit code" 0 "$broken_code"
assert_contains "record: the message" "$broken_out" "record.sh held"
assert_eq "record: broken records of the AC" 1 "$(records_of broken AC-1)"
# The run is neither a red record nor a held record, so the AC still needs one.
run_check "$spec" --all 'sh all.sh'
assert_eq "record: state of the AC" "FAIL" "$(state_of AC-1)"

# An ID with an issue number and the ID of a BC are taken in the same way.
new_cart ids
add_id AC-12-1 3
add_id BC-12-1 4
add_id_test AC-12-1 3 tests/three.test.sh
add_id_test BC-12-1 4 tests/four.test.sh
bash "$record" broken "$spec" AC-12-1 tests/three.test.sh -- 'sh tests/three.test.sh' >/dev/null 2>&1
assert_eq "AC with an issue number: exit code" 0 "$?"
assert_eq "AC with an issue number: broken records" 1 "$(records_of broken AC-12-1)"
bash "$record" broken "$spec" BC-12-1 tests/four.test.sh -- 'sh tests/four.test.sh' >/dev/null 2>&1
assert_eq "BC: exit code" 0 "$?"
assert_eq "BC: broken records" 1 "$(records_of broken BC-12-1)"

finish
