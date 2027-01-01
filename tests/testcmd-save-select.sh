#!/usr/bin/env bash
# AC-117-2 of specs/test-commands/spec.md: `tests.sh select` writes the line of
# `test_select_command` to the settings file, also with the word `none`, creates
# the file when it is missing, and prints what it saved.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/testcmd.sh"

new_cart no-file
rm -rf .atdd-kit
run_tests_sh select 'sh ci/changed.sh'
assert_eq "AC-117-2: no settings file: exit code" 0 "$code"
assert_eq "AC-117-2: no settings file: the output" "saved test_select_command: sh ci/changed.sh" "$out"
assert_eq "AC-117-2: no settings file: the file" "test_select_command: sh ci/changed.sh" "$(cat "$cfg" 2>/dev/null)"

# The word none is a value of this key.
new_cart none
set_lines 'test_command: make test'
run_tests_sh select none
assert_eq "AC-117-2: none: exit code" 0 "$code"
assert_eq "AC-117-2: none: the output" "saved test_select_command: none" "$out"
assert_eq "AC-117-2: none: the file" "$(printf 'spec_approval: none\ntest_command: make test\ntest_select_command: none')" "$(cat "$cfg")"

# The new line stands in place of the first line of the key, and the line of
# the other key stays.
new_cart replace
set_lines 'test_select_command: none' 'test_command: make test' 'test_select_command: old'
run_tests_sh select '  make quick '
assert_eq "AC-117-2: two lines of the key: exit code" 0 "$code"
assert_eq "AC-117-2: two lines of the key: the output" "saved test_select_command: make quick" "$out"
assert_eq "AC-117-2: two lines of the key: the file" "$(printf 'spec_approval: none\ntest_select_command: make quick\ntest_command: make test')" "$(cat "$cfg")"

finish
