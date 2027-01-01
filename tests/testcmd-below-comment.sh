#!/usr/bin/env bash
# AC-117-4 of specs/test-commands/spec.md: when the settings file holds the
# comment of the key and no line of the key, `tests.sh` writes the line directly
# below the last line of that comment.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/testcmd.sh"

# with_comments: a settings file with the comments of both keys between other lines.
with_comments() {
  new_cart "$1"
  {
    echo 'spec_language: en'
    echo
    key_comment test_command 'sh ci/test.sh'
    echo
    key_comment test_select_command 'sh ci/changed.sh'
    echo
    echo 'flow_until: pr'
  } >> "$cfg"
  cp "$cfg" "$work/before"
}

with_comments all
run_tests_sh all 'make test'
assert_eq "AC-117-4: all: exit code" 0 "$code"
assert_eq "AC-117-4: all: the line below the comment of test_command" "test_command: make test" "$(line_below_comment test_command)"
assert_eq "AC-117-4: all: the lines of the key" 1 "$(lines_of test_command)"
assert_eq "AC-117-4: all: the other lines" "$(cat "$work/before")" "$(other_lines test_command "$cfg")"
assert_eq "AC-117-4: all: the line below the comment of the other key" "" "$(line_below_comment test_select_command)"

with_comments select
run_tests_sh select 'make quick'
assert_eq "AC-117-4: select: exit code" 0 "$code"
assert_eq "AC-117-4: select: the line below the comment of test_select_command" "test_select_command: make quick" "$(line_below_comment test_select_command)"
assert_eq "AC-117-4: select: the lines of the key" 1 "$(lines_of test_select_command)"
assert_eq "AC-117-4: select: the other lines" "$(cat "$work/before")" "$(other_lines test_select_command "$cfg")"
assert_eq "AC-117-4: select: the line below the comment of the other key" "" "$(line_below_comment test_command)"

# Both keys, one after the other.
with_comments both
run_tests_sh select none
run_tests_sh all 'make test'
assert_eq "AC-117-4: both: the line below the comment of test_command" "test_command: make test" "$(line_below_comment test_command)"
assert_eq "AC-117-4: both: the line below the comment of test_select_command" "test_select_command: none" "$(line_below_comment test_select_command)"

finish
