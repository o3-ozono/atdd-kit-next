#!/usr/bin/env bash
# AC-19 of specs/completion-check/spec.md: a change to the test of a held AC
# that the user approved is recorded with record.sh change, and the AC stays held.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"

new_reworded change
held 1 tests/one.test.sh
# The test file stood before the task, so the task records it as outdated before
# it changes a line of it: see AC-119-14 of specs/outdated-tests/spec.md.
bash "$record" outdated "$spec" rewrite tests/one.test.sh 'expects 1, and will expect 1 with tax' > /dev/null 2>&1
printf '# AC-1 shows 1 with tax\n[ -f impl-1 ] || exit 1\n' > tests/one.test.sh
change_out="$(bash "$record" change "$spec" AC-1 tests/one.test.sh -- 'sh tests/one.test.sh' 2>&1)"
assert_eq "change: exit code of record.sh change" 0 "$?"
run_check "$spec" --all 'sh all.sh'
assert_eq "change: state" "held" "$(state_of AC-1)"
assert_contains "change: the detail says that the test changed" "$(printf '%s\n' "$out" | grep '^AC-1 ')" "changed after it was recorded"
assert_eq "change: exit code" 0 "$code"

# A change after that record fails the check again.
printf 'true\n' >> tests/one.test.sh
run_check "$spec" --all 'sh all.sh'
assert_eq "changed again: state" "FAIL" "$(state_of AC-1)"

finish
