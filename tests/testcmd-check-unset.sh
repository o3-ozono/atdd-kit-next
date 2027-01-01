#!/usr/bin/env bash
# AC-117-11 of specs/test-commands/spec.md: without --all and --no-all, and
# without `test_command` in the settings, check.sh runs no command, names the key
# and `tests.sh all` on the standard error, gives no result, and exits with 2.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/testcmd.sh"

# stops <name> <argument of check.sh>...
stops() {
  local name="$1"
  shift
  run_chosen "$@"
  assert_eq "AC-117-11: $name: exit code" 2 "$code"
  assert_eq "AC-117-11: $name: the runs of the test of the AC" 0 "$(runs_of ac)"
  assert_eq "AC-117-11: $name: the runs of the selection command" 0 "$(runs_of select)"
  assert_eq "AC-117-11: $name: the runs of the command for every test" 0 "$(runs_of every)"
  has_line "AC-117-11: $name: the standard error" "$err" "check.sh:"
  assert_contains "AC-117-11: $name: the line of check.sh names the key" "$(line_with "$err" "check.sh:")" "test_command"
  assert_contains "AC-117-11: $name: the standard error names the way to save" "$err" "tests.sh all"
  no_line "AC-117-11: $name: no result on the standard output" "$out" "Result:"
  no_line "AC-117-11: $name: no result on the standard error" "$err" "Result:"
}

verified_cart no-line
stops "no line of the key" "$spec"

verified_cart no-file
rm -f "$cfg"
stops "no settings file" "$spec"

verified_cart empty
set_lines 'test_command:  '
stops "an empty value" "$spec"

# A selection command alone does not help.
verified_cart select-alone
set_lines 'test_select_command: sh select.sh'
stops "a selection command alone" "$spec"

# The same holds for the guarding tests of a name.
verified_cart guard
touch works-total
add_guard_test total tests/total.test.sh
bash "$record" guard tidy tests/total.test.sh -- 'sh tests/total.test.sh' >/dev/null 2>&1
stops "a guard with a name" --guard tidy

finish
