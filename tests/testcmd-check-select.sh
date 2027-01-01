#!/usr/bin/env bash
# AC-117-9 of specs/test-commands/spec.md: with a selection command in the
# settings, check.sh runs the selection command one time and not the command of
# `test_command`, says that all tests were not run, and answers complete.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/testcmd.sh"

verified_cart select
set_lines 'test_command: sh every.sh' 'test_select_command: sh select.sh'
run_chosen "$spec"
assert_eq "AC-117-9: exit code" 0 "$code"
assert_eq "AC-117-9: the runs of the selection command" 1 "$(runs_of select)"
assert_eq "AC-117-9: the runs of the command of test_command" 0 "$(runs_of every)"
has_line "AC-117-9: the line of the selected tests" "$out" "Selected tests: pass (sh select.sh)"
has_line "AC-117-9: the line of all tests" "$out" "All tests: not run"
assert_contains "AC-117-9: the line of all tests names the command" "$(line_with "$out" "All tests: not run")" "sh every.sh"
no_line "AC-117-9: no line says that all tests pass" "$out" "All tests: pass"
assert_eq "AC-117-9: the state of the AC" "verified" "$(state_of AC-1)"
has_line "AC-117-9: the result" "$out" "Result: complete"

# A row that fails keeps the task open, also when the selection command passes.
verified_cart row-fails
set_lines 'test_command: sh every.sh' 'test_select_command: sh select.sh'
rm impl-1
run_chosen "$spec"
assert_eq "AC-117-9: a row fails: exit code" 1 "$code"
has_line "AC-117-9: a row fails: the line of the selected tests" "$out" "Selected tests: pass (sh select.sh)"

finish
