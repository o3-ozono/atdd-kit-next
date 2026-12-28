#!/usr/bin/env bash
# AC-6 of specs/completion-check/spec.md: a guard is recorded before the fix, not after it.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"

new_bug late
touch impl-1
guard tests/total.test.sh
assert_eq "late: exit code" 1 "$guard_code"
assert_contains "late: message" "$guard_out" "before the fix"
run_check "$spec" --all 'sh all.sh'
assert_eq "late: no guard row" "" "$(state_of guard-1)"

# With two ACs, one of them is still red after the first was implemented.
new_bug half
add_ac 2
add_test 2 tests/second.test.sh
red 2 tests/second.test.sh
touch impl-1
guard tests/total.test.sh
assert_eq "half: exit code" 0 "$guard_code"

# The guard may come before the first red record.
new_cart first
add_ac 1
reset_records
touch works-total
add_guard_test total tests/total.test.sh
see_guard_broken total tests/total.test.sh
guard tests/total.test.sh
assert_eq "first: exit code" 0 "$guard_code"

finish
