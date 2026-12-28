#!/usr/bin/env bash
# AC-5 of specs/completion-check/spec.md: a broken or rewritten guard fails the check.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"

# The fix repairs the bug and breaks the behavior next to it.
new_bug broken
guard tests/total.test.sh
touch impl-1
rm works-total
run_check "$spec" --no-all
assert_eq "broken: state of the AC" "verified" "$(state_of AC-1)"
assert_eq "broken: state of the guard" "FAIL" "$(state_of guard-1)"
assert_contains "broken: result" "$out" "Result: not complete"
assert_eq "broken: exit code" 1 "$code"

# The guarding test was rewritten so that it passes.
new_bug rewritten
guard tests/total.test.sh
touch impl-1
rm works-total
printf 'exit 0\n' > tests/total.test.sh
run_check "$spec" --all 'sh all.sh'
assert_eq "rewritten: state of the guard" "FAIL" "$(state_of guard-1)"
assert_contains "rewritten: the file is named" "$out" "tests/total.test.sh"
assert_eq "rewritten: exit code" 1 "$code"

finish
