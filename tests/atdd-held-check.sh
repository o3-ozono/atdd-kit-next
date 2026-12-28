#!/usr/bin/env bash
# AC-13 of specs/completion-check/spec.md: check.sh shows an AC that was recorded
# with record.sh held as held, and answers complete when nothing else fails.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"

new_reworded check
held 1 tests/one.test.sh
run_check "$spec" --all 'sh all.sh'
assert_eq "check: state" "held" "$(state_of AC-1)"
assert_eq "check: state of the AC with the same text" "earlier" "$(state_of AC-2)"
assert_eq "check: exit code" 0 "$code"
assert_contains "check: result" "$out" "Result: complete"

# Another AC that fails keeps the task open, and the held AC stays held.
new_reworded other
held 1 tests/one.test.sh
add_ac 3
run_check "$spec" --all 'sh all.sh'
assert_eq "other: state" "held" "$(state_of AC-1)"
assert_eq "other: state of the new AC without red" "FAIL" "$(state_of AC-3)"
assert_eq "other: exit code" 1 "$code"

# A failing command for all tests keeps the task open as well.
new_reworded all
held 1 tests/one.test.sh
printf 'exit 1\n' > tests/zz.test.sh
run_check "$spec" --all 'sh all.sh'
assert_eq "all: state" "held" "$(state_of AC-1)"
assert_eq "all: exit code" 1 "$code"

finish
