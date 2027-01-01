#!/usr/bin/env bash
# AC-117-1 of specs/test-commands/spec.md: `tests.sh all` writes the line of
# `test_command` to the settings file, creates the file when it is missing, and
# prints what it saved.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/testcmd.sh"

# No settings file: the call creates it.
new_cart no-file
rm -rf .atdd-kit
run_tests_sh all 'sh ci/test.sh'
assert_eq "AC-117-1: no settings file: exit code" 0 "$code"
assert_eq "AC-117-1: no settings file: the output" "saved test_command: sh ci/test.sh" "$out"
assert_file "AC-117-1: no settings file: the call creates it" "$cfg"
assert_eq "AC-117-1: no settings file: the file" "test_command: sh ci/test.sh" "$(cat "$cfg" 2>/dev/null)"

# A file with other lines keeps them, and the new line is the last one.
new_cart other-lines
set_lines 'spec_language: en' 'flow_until: pr'
cp "$cfg" "$work/before"
run_tests_sh all 'make test'
assert_eq "AC-117-1: other lines: exit code" 0 "$code"
assert_eq "AC-117-1: other lines: the file" "$(cat "$work/before"; echo 'test_command: make test')" "$(cat "$cfg")"

# The new line stands in place of the first line of the key, and no other line
# of the key stays.
new_cart replace
set_lines 'test_command: old one' 'spec_language: en' 'test_command: old two'
run_tests_sh all 'npm test'
assert_eq "AC-117-1: two lines of the key: exit code" 0 "$code"
assert_eq "AC-117-1: two lines of the key: the file" "$(printf 'spec_approval: none\ntest_command: npm test\nspec_language: en')" "$(cat "$cfg")"

# The white space around the argument is left out.
new_cart trim
run_tests_sh all "   python3 -m unittest -q 	 "
assert_eq "AC-117-1: white space: the output" "saved test_command: python3 -m unittest -q" "$out"
assert_eq "AC-117-1: white space: the line" 1 "$(holds_line 'test_command: python3 -m unittest -q')"

# Characters that a shell or awk reads in a special way are saved as they are.
new_cart special
arg='sh -c "cd app && npm test" # all of them \n \\ $HOME & x'
run_tests_sh all "$arg"
assert_eq "AC-117-1: special characters: exit code" 0 "$code"
assert_eq "AC-117-1: special characters: the output" "saved test_command: $arg" "$out"
assert_eq "AC-117-1: special characters: the line" 1 "$(holds_line "test_command: $arg")"

finish
