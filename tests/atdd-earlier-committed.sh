#!/usr/bin/env bash
# AC-1 of specs/completion-check/spec.md: a second task on a spec file is complete
# in a fresh clone, where the ACs of the first task have no records.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"

# First task: AC-1 is red, then implemented, and everything is committed.
new_cart first
add_ac 1
add_test 1 tests/one.test.sh
red 1 tests/one.test.sh
touch impl-1
commit_all "first task"
git clone -q "$proj" "$work/clone"

# Second task in the clone: AC-2 is red, then implemented.
cd "$work/clone" || exit 1
assert_no_file "clone: the records are not in the clone" .atdd-kit/run
add_ac 2
reset_records
add_test 2 tests/two.test.sh
red 2 tests/two.test.sh
touch impl-2
run_check "$spec" --all 'sh all.sh'
assert_eq "clone: state of the AC of the first task" "earlier" "$(state_of AC-1)"
assert_eq "clone: state of the AC of the second task" "verified" "$(state_of AC-2)"
assert_contains "clone: result" "$out" "Result: complete"
assert_eq "clone: exit code" 0 "$code"

finish
