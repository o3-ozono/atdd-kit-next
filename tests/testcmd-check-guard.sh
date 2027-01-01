#!/usr/bin/env bash
# AC-117-13 of specs/test-commands/spec.md: `check.sh --guard <name>` without
# --all and --no-all runs the selection command of the settings one time, and
# not the command of `test_command`.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/testcmd.sh"

new_cart guard
counted_commands
touch works-total
add_guard_test total tests/total.test.sh
bash "$record" guard tidy tests/total.test.sh -- 'sh tests/total.test.sh' >/dev/null 2>&1
assert_eq "AC-117-13: the guard is recorded" 0 "$?"
set_lines 'test_command: sh every.sh' 'test_select_command: sh select.sh'
run_chosen --guard tidy
assert_eq "AC-117-13: exit code" 0 "$code"
assert_eq "AC-117-13: the runs of the selection command" 1 "$(runs_of select)"
assert_eq "AC-117-13: the runs of the command of test_command" 0 "$(runs_of every)"
has_line "AC-117-13: the line of the selected tests" "$out" "Selected tests: pass (sh select.sh)"
has_line "AC-117-13: the result" "$out" "Result: complete"

finish
