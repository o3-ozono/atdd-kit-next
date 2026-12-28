#!/usr/bin/env bash
# AC-24 of specs/completion-check/spec.md: check.sh shows one row for each ID of
# a spec file that holds IDs with and without an issue number.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"

# AC-1 stood before the task. AC-12-1 is new and red. AC-2-1 is new without a record.
new_cart mixed
add_ac 1
add_test 1 tests/one.test.sh
touch impl-1
commit_all "first task"
add_id AC-12-1 2
add_id AC-2-1 3
reset_records
add_id_test AC-12-1 2 tests/two.test.sh
red_id AC-12-1 tests/two.test.sh
touch impl-2
run_check "$spec" --all 'sh all.sh'
assert_eq "mixed: rows of AC-1" 1 "$(rows_of AC-1)"
assert_eq "mixed: rows of AC-12-1" 1 "$(rows_of AC-12-1)"
assert_eq "mixed: rows of AC-2-1" 1 "$(rows_of AC-2-1)"
assert_eq "mixed: state of AC-1" "earlier" "$(state_of AC-1)"
assert_eq "mixed: state of AC-12-1" "verified" "$(state_of AC-12-1)"
assert_eq "mixed: state of AC-2-1" "FAIL" "$(state_of AC-2-1)"
assert_eq "mixed: exit code" 1 "$code"

finish
