#!/usr/bin/env bash
# AC-117-16 of specs/test-commands/spec.md: when the value of
# `test_select_command` is the word `none`, check.sh prints no line `Slow run:`
# after a run of the command of `test_command` that took longer than the limit.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/testcmd.sh"

verified_cart slow-none
set_lines 'test_command: sh every.sh' 'test_select_command: none'
echo 2 > every.wait
ATDD_KIT_SLOW_SECONDS=0
export ATDD_KIT_SLOW_SECONDS
run_chosen "$spec"
assert_eq "AC-117-16: exit code" 0 "$code"
assert_eq "AC-117-16: the runs of the command of test_command" 1 "$(runs_of every)"
has_line "AC-117-16: the line of all tests" "$out" "All tests: pass (sh every.sh)"
no_line "AC-117-16: no line of a slow run" "$out" "Slow run:"

# The same run without the line of the key prints the line, so the value none
# is what keeps it away.
verified_cart slow-unset
set_lines 'test_command: sh every.sh'
echo 2 > every.wait
run_chosen "$spec"
has_line "AC-117-16: without the key, the same run prints the line" "$out" "Slow run:"
unset ATDD_KIT_SLOW_SECONDS

finish
