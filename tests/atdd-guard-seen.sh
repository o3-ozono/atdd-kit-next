#!/usr/bin/env bash
# AC-32-4 of specs/completion-check/spec.md: record.sh guard records a guard
# with a test file that is not in the last commit, after record.sh broken
# recorded a run for the guards of the spec file with the same command and the
# same test files.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"

# Git does not track the test file.
new_added untracked
see_guard_broken total tests/total.test.sh
assert_eq "untracked: exit code of record.sh broken" 0 "$broken_code"
guard tests/total.test.sh
assert_eq "untracked: exit code" 0 "$guard_code"
assert_contains "untracked: the message" "$guard_out" "Recorded guard-1"
assert_eq "untracked: guard records" 1 "$(records_of guard -)"
touch impl-1
run_check "$spec" --all 'sh all.sh'
assert_eq "untracked: state of the guard" "verified" "$(state_of guard-1)"
assert_contains "untracked: result" "$out" "Result: complete"

# The test file is in the last commit, and a test was added to it.
new_bug changed
touch works-remove
add_guard_test remove tests/total.test.sh
see_guard_broken remove tests/total.test.sh
assert_eq "changed: exit code of record.sh broken" 0 "$broken_code"
guard tests/total.test.sh
assert_eq "changed: exit code" 0 "$guard_code"
assert_eq "changed: guard records" 1 "$(records_of guard -)"

# The project has no commit.
new_cart no-commit
add_ac 1
reset_records
touch works-total
add_guard_test total tests/total.test.sh
see_guard_broken total tests/total.test.sh
assert_eq "no commit: exit code of record.sh broken" 0 "$broken_code"
guard tests/total.test.sh
assert_eq "no commit: exit code" 0 "$guard_code"
assert_eq "no commit: guard records" 1 "$(records_of guard -)"

# The order of the test files does not count.
new_added order
touch works-remove
add_guard_test remove tests/remove.test.sh
both='sh tests/total.test.sh && sh tests/remove.test.sh'
mv works-remove works-remove.off
bash "$record" broken "$spec" guard tests/total.test.sh tests/remove.test.sh -- "$both" >/dev/null 2>&1
assert_eq "order: exit code of record.sh broken" 0 "$?"
mv works-remove.off works-remove
bash "$record" guard "$spec" tests/remove.test.sh tests/total.test.sh -- "$both" >/dev/null 2>&1
assert_eq "order: exit code" 0 "$?"
assert_eq "order: guard records" 1 "$(records_of guard -)"

finish
