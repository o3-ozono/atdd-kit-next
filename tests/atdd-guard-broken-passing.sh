#!/usr/bin/env bash
# AC-32-2 of specs/completion-check/spec.md: with the word guard in place of an
# ID, record.sh broken records nothing for a command that passes, and says that
# the test does not fail against the broken code.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"

# The behavior is not broken, so the guarding test passes.
new_added passing
broken_out="$(bash "$record" broken "$spec" guard tests/total.test.sh -- 'sh tests/total.test.sh' 2>&1)"
assert_eq "passing: exit code" 1 "$?"
assert_contains "passing: the message" "$broken_out" "does not fail against the broken code"
assert_contains "passing: nothing was recorded" "$broken_out" "Nothing was recorded"
assert_eq "passing: broken records of the guards" 0 "$(records_of broken guard)"

finish
