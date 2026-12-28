#!/usr/bin/env bash
# AC-14 of specs/completion-check/spec.md: an AC that was recorded with record.sh
# held fails the check when its test fails or was changed after the record.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"

new_reworded fails
held 1 tests/one.test.sh
assert_eq "fails: the record was made" 1 "$(held_records 1)"
rm impl-1
run_check "$spec" --all 'sh all.sh'
assert_eq "fails: state" "FAIL" "$(state_of AC-1)"
assert_eq "fails: exit code" 1 "$code"
assert_contains "fails: result" "$out" "Result: not complete"

new_reworded changed
held 1 tests/one.test.sh
assert_eq "changed: the record was made" 1 "$(held_records 1)"
printf '# AC-1 shows 1\ntrue\n' > tests/one.test.sh
run_check "$spec" --all 'sh all.sh'
assert_eq "changed: state" "FAIL" "$(state_of AC-1)"
assert_contains "changed: the detail names the file" "$(printf '%s\n' "$out" | grep '^AC-1 ')" "tests/one.test.sh"
assert_eq "changed: exit code" 1 "$code"

finish
