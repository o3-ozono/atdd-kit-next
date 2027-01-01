#!/usr/bin/env bash
# AC-117-3 of specs/test-commands/spec.md: `tests.sh show` prints the value of
# `test_command`, the value of `test_select_command`, and the command that
# check.sh chooses, with `not set` and `no command` where there is none.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/testcmd.sh"

# shows <name> <value of test_command> <value of test_select_command> <completion check>
shows() {
  run_tests_sh show
  assert_eq "AC-117-3: $1: exit code" 0 "$code"
  assert_eq "AC-117-3: $1: the output" "$(printf 'test_command: %s\ntest_select_command: %s\ncompletion check: %s' "$2" "$3" "$4")" "$out"
}

new_cart no-file
rm -rf .atdd-kit
shows "no settings file" "not set" "not set" "no command"
assert_no_file "AC-117-3: no settings file: show creates no file" "$cfg"

new_cart no-line
shows "no line of the keys" "not set" "not set" "no command"

new_cart every
set_lines 'test_command: make test'
shows "test_command alone" "make test" "not set" "make test"

new_cart both
set_lines 'test_select_command: sh ci/changed.sh' 'test_command: make test'
shows "both keys" "make test" "sh ci/changed.sh" "sh ci/changed.sh"

new_cart none
set_lines 'test_command: make test' 'test_select_command: none'
shows "none" "make test" "none" "make test"

# Without test_command, check.sh chooses no command, also with a selection command.
new_cart select-alone
set_lines 'test_select_command: make quick'
shows "test_select_command alone" "not set" "make quick" "no command"

# An empty value is no value.
new_cart empty
set_lines 'test_command:   ' 'test_select_command:'
shows "empty values" "not set" "not set" "no command"

# A text in one pair of quotes gives the text between the quotes, and the white
# space around the text does not count.
new_cart quotes
set_lines 'test_command:    "make test"  ' "test_select_command: 'make quick # fast'"
shows "values in quotes" "make test" "make quick # fast" "make quick # fast"

# A text that holds more quotes is not in one pair of quotes, and the text after
# a # belongs to the value.
new_cart more-quotes
set_lines "test_command: 'a' 'b'" 'test_select_command: make quick # fast'
shows "more quotes" "'a' 'b'" "make quick # fast" "make quick # fast"

# The first line of a key gives its value.
new_cart twice
set_lines 'test_command: first' 'test_command: second'
shows "two lines of the key" "first" "not set" "first"

finish
