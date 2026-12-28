#!/usr/bin/env bash
# AC-21-3 of specs/completion-check/spec.md: record.sh broken records nothing
# for a command that could not run, and says that the command could not run.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"

# Exit code 127: the shell finds no such command.
new_reworded_unseen missing
mv impl-1 impl-1.off
broken_out="$(bash "$record" broken "$spec" AC-1 tests/one.test.sh -- 'no-such-command-of-this-test tests/one.test.sh' 2>&1)"
[ "$?" -ne 0 ] && pass || fail "missing: record.sh broken ended with 0"
assert_contains "missing: the message" "$broken_out" "could not run"
assert_contains "missing: nothing was recorded" "$broken_out" "Nothing was recorded"
assert_eq "missing: broken records of the AC" 0 "$(records_of broken AC-1)"

# Exit code 126: the file is there, and it is not executable.
new_reworded_unseen not-executable
mv impl-1 impl-1.off
printf 'exit 1\n' > run-the-test
broken_out="$(bash "$record" broken "$spec" AC-1 tests/one.test.sh -- './run-the-test' 2>&1)"
[ "$?" -ne 0 ] && pass || fail "not executable: record.sh broken ended with 0"
assert_contains "not executable: the message" "$broken_out" "could not run"
assert_contains "not executable: nothing was recorded" "$broken_out" "Nothing was recorded"
assert_eq "not executable: broken records of the AC" 0 "$(records_of broken AC-1)"

finish
