#!/usr/bin/env bash
# AC-15 of specs/completion-check/spec.md: record.sh held records nothing for a
# test that fails, and points to record.sh red.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"

new_reworded failing
rm impl-1
held 1 tests/one.test.sh
assert_eq "failing: exit code" 1 "$held_code"
assert_contains "failing: message" "$held_out" "record.sh red"
assert_contains "failing: nothing was recorded" "$held_out" "Nothing was recorded"
assert_eq "failing: held records of the AC" 0 "$(held_records 1)"

finish
