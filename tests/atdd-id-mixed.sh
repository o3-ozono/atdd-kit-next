#!/usr/bin/env bash
# AC-24 of specs/completion-check/spec.md: check.sh shows one row for each ID of
# a spec file that holds IDs with and without an issue number.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"

# AC-1 stood before the task. 12-AC-1 is new and red. 2-AC-1 is new without a record.
new_cart mixed
add_ac 1
add_test 1 tests/one.test.sh
touch impl-1
commit_all "first task"
add_id 12-AC-1 2
add_id 2-AC-1 3
reset_records
add_id_test 12-AC-1 2 tests/two.test.sh
red_id 12-AC-1 tests/two.test.sh
touch impl-2
run_check "$spec" --all 'sh all.sh'
assert_eq "mixed: rows of AC-1" 1 "$(rows_of AC-1)"
assert_eq "mixed: rows of 12-AC-1" 1 "$(rows_of 12-AC-1)"
assert_eq "mixed: rows of 2-AC-1" 1 "$(rows_of 2-AC-1)"
assert_eq "mixed: state of AC-1" "earlier" "$(state_of AC-1)"
assert_eq "mixed: state of 12-AC-1" "verified" "$(state_of 12-AC-1)"
assert_eq "mixed: state of 2-AC-1" "FAIL" "$(state_of 2-AC-1)"
assert_eq "mixed: exit code" 1 "$code"

finish
