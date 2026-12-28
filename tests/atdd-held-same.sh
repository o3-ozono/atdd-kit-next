#!/usr/bin/env bash
# AC-17 of specs/completion-check/spec.md: record.sh held records nothing for an
# AC that stands with the same text as before the task.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"

new_reworded same
held 2 tests/two.test.sh
assert_eq "same: exit code" 1 "$held_code"
assert_contains "same: message" "$held_out" "needs no record"
assert_contains "same: nothing was recorded" "$held_out" "Nothing was recorded"
assert_eq "same: held records of the AC" 0 "$(held_records 2)"

finish
