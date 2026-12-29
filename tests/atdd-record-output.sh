#!/usr/bin/env bash
# A regression test for what record.sh prints about the command that it ran
# (specs/completion-check/spec.md): the exit code of the command, and the last
# 30 lines of its output, with the lines of standard error.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"

new_cart output
add_ac 1
reset_records
add_test 1 tests/one.test.sh

# The command prints 41 lines: the numbers 1 to 40, and one line to standard error.
shown="$(bash "$record" red "$spec" AC-1 tests/one.test.sh -- 'seq 1 40; echo to-stderr >&2; sh tests/one.test.sh' 2>&1)"
assert_eq "exit code" 0 "$?"
assert_contains "the exit code of the command" "$shown" "Exit code: 1"
assert_contains "the line of standard error" "$shown" "  | to-stderr"
assert_contains "the last line of standard output" "$shown" "  | 40"
assert_contains "line 30 from the end" "$shown" "  | 12"
assert_not_contains "line 31 from the end" "$shown" "  | 11"

finish
