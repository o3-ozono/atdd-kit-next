#!/usr/bin/env bash
# AC-32-6 of specs/completion-check/spec.md: check.sh says in the row of a guard
# that its tests failed against broken code when record.sh guard recorded the
# guard after record.sh broken had recorded a run for the guards of the spec
# file with the same command and the same test files.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"

says="failed against broken code"

# row_of <n>: the row that check.sh printed for guard-<n>.
row_of() { printf '%s\n' "$out" | grep "^guard-$1 "; }

new_added seen
see_guard_broken total tests/total.test.sh
guard tests/total.test.sh
assert_eq "seen: the guard is recorded" 1 "$(records_of guard -)"
touch impl-1
run_check "$spec" --all 'sh all.sh'
assert_eq "seen: state of the guard" "verified" "$(state_of guard-1)"
assert_contains "seen: the row" "$(row_of 1)" "$says"
assert_contains "seen: result" "$out" "Result: complete"

# Of two guards, only the one that was recorded after such a run says so.
new_bug two-guards
guard tests/total.test.sh
touch works-remove
add_guard_test remove tests/remove.test.sh
see_guard_broken remove tests/remove.test.sh
guard tests/remove.test.sh
assert_eq "two guards: both are recorded" 2 "$(records_of guard -)"
touch impl-1
run_check "$spec" --all 'sh all.sh'
assert_not_contains "two guards: the row of the guard without a run" "$(row_of 1)" "broken code"
assert_contains "two guards: the row of the guard with a run" "$(row_of 2)" "$says"

# A guard whose test files are all in the last commit says so as well when a
# run was recorded for it.
new_bug existing
see_guard_broken total tests/total.test.sh
guard tests/total.test.sh
touch impl-1
run_check "$spec" --all 'sh all.sh'
assert_contains "existing: the row" "$(row_of 1)" "$says"

# The row still says so after an approved change to the guarding test.
new_added changed
see_guard_broken total tests/total.test.sh
guard tests/total.test.sh
touch impl-1
printf '# total still works, also with tax\n' >> tests/total.test.sh
bash "$record" change "$spec" guard-1 tests/total.test.sh -- 'sh tests/total.test.sh' >/dev/null 2>&1
run_check "$spec" --all 'sh all.sh'
assert_eq "changed: state of the guard" "verified" "$(state_of guard-1)"
assert_contains "changed: the row names the run" "$(row_of 1)" "$says"
assert_contains "changed: the row names the change" "$(row_of 1)" "changed after it was recorded"

finish
