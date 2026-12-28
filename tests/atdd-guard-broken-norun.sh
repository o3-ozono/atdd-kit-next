#!/usr/bin/env bash
# AC-32-3 of specs/completion-check/spec.md: with the word guard in place of an
# ID, record.sh broken records nothing for a command that could not run, and
# says that the command could not run.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"

# Exit code 127: the shell finds no such command.
new_added missing
mv works-total works-total.off
broken_out="$(bash "$record" broken "$spec" guard tests/total.test.sh -- 'no-such-command-of-this-test tests/total.test.sh' 2>&1)"
[ "$?" -ne 0 ] && pass || fail "missing: record.sh broken ended with 0"
assert_contains "missing: the message" "$broken_out" "could not run"
assert_contains "missing: nothing was recorded" "$broken_out" "Nothing was recorded"
assert_eq "missing: broken records of the guards" 0 "$(records_of broken guard)"

# Exit code 126: the file is there, and it is not executable.
new_added not-executable
mv works-total works-total.off
printf 'exit 1\n' > run-the-test
broken_out="$(bash "$record" broken "$spec" guard tests/total.test.sh -- './run-the-test' 2>&1)"
[ "$?" -ne 0 ] && pass || fail "not executable: record.sh broken ended with 0"
assert_contains "not executable: the message" "$broken_out" "could not run"
assert_contains "not executable: nothing was recorded" "$broken_out" "Nothing was recorded"
assert_eq "not executable: broken records of the guards" 0 "$(records_of broken guard)"

finish
