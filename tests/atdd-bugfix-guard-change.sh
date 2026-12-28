#!/usr/bin/env bash
# AC-8 of specs/completion-check/spec.md: an approved change to a guarding test.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"

new_bug approved
guard tests/total.test.sh
touch impl-1 works-sum
rm works-total
: > tests/total.test.sh
add_guard_test sum tests/total.test.sh
bash "$record" change "$spec" guard-1 tests/total.test.sh -- 'sh tests/total.test.sh' >/dev/null 2>&1
assert_eq "approved: exit code of the change record" 0 "$?"
run_check "$spec" --all 'sh all.sh'
assert_eq "approved: state of the guard" "verified" "$(state_of guard-1)"
assert_contains "approved: the change is shown" "$(printf '%s\n' "$out" | grep '^guard-1')" "changed after it was recorded"
assert_contains "approved: result" "$out" "Result: complete"

# There is nothing to change without a guard.
bash "$record" change "$spec" guard-2 tests/total.test.sh -- 'sh tests/total.test.sh' >/dev/null 2>&1
assert_eq "unknown guard: exit code" 2 "$?"

finish
