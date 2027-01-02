#!/usr/bin/env bash
# AC-119-12 of specs/outdated-tests/spec.md: a row of an outdated record whose
# file the task left as it is does not keep check.sh from answering complete.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/approval.sh"
. "$root/tests/helpers/outdated.sh"

new_shop complete
outdated rewrite tests/one.test.sh 'expects 1, and the task shows 1 with tax'
outdated remove tests/total.test.sh 'checks the total without tax'
run_check "$spec" --all 'sh all.sh'
assert_eq "AC-119-12: the file to rewrite is as in the last commit" "not-rewritten" "$(state_of outdated-1)"
assert_eq "AC-119-12: the file to remove is still there" "not-removed" "$(state_of outdated-2)"
assert_eq "AC-119-12: exit code" 0 "$code"
assert_eq "AC-119-12: the result" "Result: complete" "$(result)"

# The same holds when the task has rewritten one file and removed the other.
rewrite_one
rm tests/total.test.sh
run_check "$spec" --all 'sh all.sh'
assert_eq "AC-119-12: the file to rewrite differs" "rewritten" "$(state_of outdated-1)"
assert_eq "AC-119-12: the file to remove is gone" "removed" "$(state_of outdated-2)"
assert_eq "AC-119-12: after the changes: exit code" 0 "$code"
assert_eq "AC-119-12: after the changes: the result" "Result: complete" "$(result)"

# Another row that fails still makes the task not complete.
add_ac 3
run_check "$spec" --all 'sh all.sh'
assert_eq "AC-119-12: with an AC without a test: exit code" 1 "$code"

finish
