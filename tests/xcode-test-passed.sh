#!/usr/bin/env bash
# AC-107-1 and AC-107-5 of specs/xcode-test/spec.md: the script passes when each selection has a
# test that ran and nothing failed, and it prints the counts of the tests.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/xcode-fake.sh"

run_case passed
assert_eq "AC-107-1: the exit code" 0 "$code"
assert_eq "AC-107-1: the last line" "Result: passed" "$(last_line "$out")"
assert_not_contains "AC-107-1: no selection is missing" "$out" "Not run:"
has_line "AC-107-5: a run with a skipped test" "$out" "Tests: 5 passed, 0 failed, 0 expected failures, 1 skipped"

# An expected failure ran, so it is enough for the selection.
run_case expected
assert_eq "AC-107-1: the exit code with an expected failure" 0 "$code"
assert_eq "AC-107-1: the last line with an expected failure" "Result: passed" "$(last_line "$out")"
has_line "AC-107-5: an expected failure" "$out" "Tests: 0 passed, 0 failed, 1 expected failures, 0 skipped"

run_case every
has_line "AC-107-5: every test of the package" "$out" "Tests: 6 passed, 1 failed, 1 expected failures, 2 skipped"

finish
