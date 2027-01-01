#!/usr/bin/env bash
# AC-117-5 of specs/test-commands/spec.md: `tests.sh` refuses an argument that
# cannot be saved, and the word `none` for `tests.sh all`. It leaves the settings
# file as it is, names the reason on the standard error, and exits with 2.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/testcmd.sh"

# refused <name> <all|select> <argument>: in a project with a settings file, and
# in a project without one.
refused() {
  n=$((${n:-0} + 1))
  new_cart "with-file-$n"
  set_lines 'test_command: make test' 'test_select_command: make quick' 'flow_until: pr'
  cp "$cfg" "$work/before"
  run_tests_sh "$2" "$3"
  assert_eq "AC-117-5: $1: exit code" 2 "$code"
  has_line "AC-117-5: $1: the standard error" "$err" "tests.sh:"
  assert_eq "AC-117-5: $1: the standard output" "" "$out"
  assert_eq "AC-117-5: $1: the settings file" "$(cat "$work/before")" "$(cat "$cfg")"
  new_cart "no-file-$n"
  rm -rf .atdd-kit
  run_tests_sh "$2" "$3"
  assert_eq "AC-117-5: $1, no settings file: exit code" 2 "$code"
  has_line "AC-117-5: $1, no settings file: the standard error" "$err" "tests.sh:"
  assert_no_file "AC-117-5: $1, no settings file: the call creates no file" "$cfg"
}

two_lines='make test
make lint'
for sub in all select; do
  refused "$sub: an empty argument" "$sub" ''
  refused "$sub: white space alone" "$sub" '   '
  refused "$sub: two lines" "$sub" "$two_lines"
  refused "$sub: an argument in double quotes" "$sub" '"make test"'
  refused "$sub: an argument in single quotes" "$sub" "'make test'"
  refused "$sub: quotes inside white space" "$sub" ' "make test" '
done
refused "all: the word none" all none
refused "all: the word none inside white space" all ' none '

# The reason names what is wrong.
new_cart reason
run_tests_sh all none
assert_contains "AC-117-5: the reason for none" "$err" "none"
run_tests_sh select '"make quick"'
assert_contains "AC-117-5: the reason for quotes" "$err" "quotes"

finish
