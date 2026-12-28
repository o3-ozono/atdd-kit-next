#!/usr/bin/env bash
# AC-4 of specs/completion-check/spec.md: check.sh shows a guard next to the ACs.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"

new_bug kept
guard tests/total.test.sh
assert_eq "kept: exit code of the guard record" 0 "$guard_code"
touch impl-1
run_check "$spec" --all 'sh all.sh'
assert_eq "kept: state of the AC" "verified" "$(state_of AC-1)"
assert_eq "kept: state of the guard" "verified" "$(state_of guard-1)"
assert_contains "kept: result" "$out" "Result: complete"
assert_eq "kept: exit code" 0 "$code"

# A second guard gets its own row.
new_bug two-guards
guard tests/total.test.sh
touch works-remove
add_guard_test remove tests/remove.test.sh
see_guard_broken remove tests/remove.test.sh
guard tests/remove.test.sh
touch impl-1
run_check "$spec" --all 'sh all.sh'
assert_eq "two guards: state of the first guard" "verified" "$(state_of guard-1)"
assert_eq "two guards: state of the second guard" "verified" "$(state_of guard-2)"

# A new task does not keep the guards of the earlier one.
reset_records
run_check "$spec" --all 'sh all.sh'
assert_eq "next task: no guard row" "" "$(state_of guard-1)"

finish
