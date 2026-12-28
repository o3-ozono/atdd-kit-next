#!/usr/bin/env bash
# AC-21-2 of specs/completion-check/spec.md: record.sh broken records nothing
# for a command that passes, and says that the test does not fail against the
# broken code.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"

# The behavior is not broken, so the test passes.
new_reworded_unseen passing
broken_out="$(bash "$record" broken "$spec" AC-1 tests/one.test.sh -- 'sh tests/one.test.sh' 2>&1)"
assert_eq "passing: exit code" 1 "$?"
assert_contains "passing: the message" "$broken_out" "does not fail against the broken code"
assert_contains "passing: nothing was recorded" "$broken_out" "Nothing was recorded"
assert_eq "passing: broken records of the AC" 0 "$(records_of broken AC-1)"

finish
