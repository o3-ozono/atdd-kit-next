#!/usr/bin/env bash
# AC-117-14 of specs/test-commands/spec.md: with `--all '<command>'` or with
# `--no-all`, check.sh runs neither command of the settings.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/testcmd.sh"

verified_cart all
set_lines 'test_command: sh every.sh' 'test_select_command: sh select.sh'
run_chosen "$spec" --all 'sh other.sh'
assert_eq "AC-117-14: --all: exit code" 0 "$code"
assert_eq "AC-117-14: --all: the runs of the command that --all gives" 1 "$(runs_of other)"
assert_eq "AC-117-14: --all: the runs of the command of test_command" 0 "$(runs_of every)"
assert_eq "AC-117-14: --all: the runs of the selection command" 0 "$(runs_of select)"
has_line "AC-117-14: --all: the line of all tests" "$out" "All tests: pass (sh other.sh)"
no_line "AC-117-14: --all: no line of selected tests" "$out" "Selected tests:"

verified_cart no-all
set_lines 'test_command: sh every.sh' 'test_select_command: sh select.sh'
run_chosen "$spec" --no-all
assert_eq "AC-117-14: --no-all: exit code" 0 "$code"
assert_eq "AC-117-14: --no-all: the runs of the command of test_command" 0 "$(runs_of every)"
assert_eq "AC-117-14: --no-all: the runs of the selection command" 0 "$(runs_of select)"
has_line "AC-117-14: --no-all: the line of all tests" "$out" "All tests: not run (--no-all)"
no_line "AC-117-14: --no-all: no line of selected tests" "$out" "Selected tests:"

# The same project without the two arguments runs the selection command of the
# settings, so the arguments are what keeps the commands of the settings away.
verified_cart chosen
set_lines 'test_command: sh every.sh' 'test_select_command: sh select.sh'
run_chosen "$spec"
assert_eq "AC-117-14: without the arguments: the runs of the selection command" 1 "$(runs_of select)"
assert_eq "AC-117-14: without the arguments: the runs of the command that --all would give" 0 "$(runs_of other)"

# The same holds without a line of test_command: the call is no usage error.
verified_cart all-without-key
run_chosen "$spec" --all 'sh other.sh'
assert_eq "AC-117-14: --all without the key: exit code" 0 "$code"
assert_eq "AC-117-14: --all without the key: the runs of the command that --all gives" 1 "$(runs_of other)"

finish
