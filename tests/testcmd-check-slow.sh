#!/usr/bin/env bash
# AC-117-15 of specs/test-commands/spec.md: when the command of `test_command`
# took more seconds than the limit and `test_select_command` is not set, check.sh
# prints a line `Slow run:` with the seconds, the limit, and `tests.sh select`.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/testcmd.sh"

# numbers_of <line>: the numbers in a line, each between two spaces.
numbers_of() { printf ' %s ' "$(printf '%s\n' "$1" | grep -o -E '[0-9]+' | paste -sd ' ' -)"; }

verified_cart slow
set_lines 'test_command: sh every.sh'
echo 3 > every.wait
ATDD_KIT_SLOW_SECONDS=2
export ATDD_KIT_SLOW_SECONDS
started="$(date +%s)"
run_chosen "$spec"
took="$(($(date +%s) - started))"
unset ATDD_KIT_SLOW_SECONDS
assert_eq "AC-117-15: exit code" 0 "$code"
has_line "AC-117-15: the line of all tests" "$out" "All tests: pass (sh every.sh)"
has_line "AC-117-15: the line of the slow run" "$out" "Slow run:"
slow="$(line_with "$out" "Slow run:")"
assert_contains "AC-117-15: the line names the way to select" "$slow" "tests.sh select"
assert_contains "AC-117-15: the line holds the limit" "$(numbers_of "$slow")" " 2 "
# The command slept 3 seconds, and the whole call took $took seconds.
seconds=""
for n in $(numbers_of "$slow"); do
  if [ "$n" -ge 3 ] && [ "$n" -le "$took" ]; then seconds="$n"; fi
done
[ -n "$seconds" ] && pass || fail "AC-117-15: the line holds no number of seconds from 3 to $took: $slow"
has_line "AC-117-15: the result" "$out" "Result: complete"

# Without the environment variable the limit is 180 seconds.
verified_cart default-limit
set_lines 'test_command: sh every.sh'
echo 1 > every.wait
run_chosen "$spec"
no_line "AC-117-15: a run of 1 second with the limit of 180 seconds" "$out" "Slow run:"

finish
