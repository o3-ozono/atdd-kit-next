#!/usr/bin/env bash
# AC-117-8 of specs/test-commands/spec.md: when the command of `test_command`
# fails, check.sh prints its exit code and answers not complete.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/testcmd.sh"

verified_cart every-fails
set_lines 'test_command: sh every.sh'
echo 3 > every.rc
run_chosen "$spec"
assert_eq "AC-117-8: exit code" 1 "$code"
assert_eq "AC-117-8: the runs of the command of test_command" 1 "$(runs_of every)"
has_line "AC-117-8: the line of all tests" "$out" "All tests: FAIL (exit 3) (sh every.sh)"
assert_eq "AC-117-8: the state of the AC" "verified" "$(state_of AC-1)"
has_line "AC-117-8: the result" "$out" "Result: not complete"
no_line "AC-117-8: no result complete" "$out" "Result: complete"

finish
