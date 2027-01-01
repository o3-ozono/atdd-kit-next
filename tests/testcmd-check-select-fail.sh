#!/usr/bin/env bash
# AC-117-10 of specs/test-commands/spec.md: when the selection command fails,
# check.sh prints its exit code and answers not complete.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/testcmd.sh"

verified_cart select-fails
set_lines 'test_command: sh every.sh' 'test_select_command: sh select.sh'
echo 4 > select.rc
run_chosen "$spec"
assert_eq "AC-117-10: exit code" 1 "$code"
assert_eq "AC-117-10: the runs of the selection command" 1 "$(runs_of select)"
assert_eq "AC-117-10: the runs of the command of test_command" 0 "$(runs_of every)"
has_line "AC-117-10: the line of the selected tests" "$out" "Selected tests: FAIL (exit 4) (sh select.sh)"
has_line "AC-117-10: the result" "$out" "Result: not complete"
no_line "AC-117-10: no result complete" "$out" "Result: complete"

finish
