#!/usr/bin/env bash
# Cases of a guard for a spec file that the tests of AC-4 to AC-8 do not cover.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"

# Two guards may come before the first red record.
new_cart two-before-red
add_ac 1
reset_records
touch works-total works-remove
add_guard_test total tests/total.test.sh
see_guard_broken total tests/total.test.sh
guard tests/total.test.sh
add_guard_test remove tests/remove.test.sh
see_guard_broken remove tests/remove.test.sh
guard tests/remove.test.sh
assert_eq "two before red: exit code of the second guard" 0 "$guard_code"

# A guarding test that fails before the fix is not a guard.
new_bug failing
rm works-total
guard tests/total.test.sh
assert_eq "failing: exit code" 1 "$guard_code"
run_check "$spec" --no-all
assert_eq "failing: no guard row" "" "$(state_of guard-1)"

# An approved change does not hide a guarding test that fails now.
new_bug change-fails
guard tests/total.test.sh
touch impl-1
rm works-total
bash "$record" change "$spec" guard-1 tests/total.test.sh -- 'sh tests/total.test.sh' >/dev/null 2>&1
run_check "$spec" --no-all
assert_eq "change that fails: state of the guard" "FAIL" "$(state_of guard-1)"

finish
