#!/usr/bin/env bash
# AC-117-7 of specs/test-commands/spec.md: without --all and --no-all, and with
# `test_command` alone in the settings, check.sh runs that command one time and
# answers complete when it passes and no row fails.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/testcmd.sh"

verified_cart every
set_lines 'test_command: sh every.sh'
run_chosen "$spec"
assert_eq "AC-117-7: exit code" 0 "$code"
assert_eq "AC-117-7: the runs of the command of test_command" 1 "$(runs_of every)"
assert_eq "AC-117-7: the runs of another command" 0 "$(runs_of select)"
has_line "AC-117-7: the line of all tests" "$out" "All tests: pass (sh every.sh)"
assert_eq "AC-117-7: the state of the AC" "verified" "$(state_of AC-1)"
has_line "AC-117-7: the result" "$out" "Result: complete"

# The value none of the other key names no selection command.
verified_cart none
set_lines 'test_select_command: none' 'test_command: sh every.sh'
run_chosen "$spec"
assert_eq "AC-117-7: none: exit code" 0 "$code"
assert_eq "AC-117-7: none: the runs of the command of test_command" 1 "$(runs_of every)"
has_line "AC-117-7: none: the line of all tests" "$out" "All tests: pass (sh every.sh)"

# A row that fails keeps the task open, also when the command passes.
verified_cart row-fails
set_lines 'test_command: sh every.sh'
rm impl-1
run_chosen "$spec"
assert_eq "AC-117-7: a row fails: exit code" 1 "$code"
has_line "AC-117-7: a row fails: the line of all tests" "$out" "All tests: pass (sh every.sh)"
has_line "AC-117-7: a row fails: the result" "$out" "Result: not complete"

finish
