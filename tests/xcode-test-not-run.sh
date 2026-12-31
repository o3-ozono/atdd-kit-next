#!/usr/bin/env bash
# AC-107-2 and AC-107-3 of specs/xcode-test/spec.md: the script fails when no test ran, and names each
# selection without a test that ran, although xcodebuild exits with 0.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/xcode-fake.sh"

# The function of Swift Testing is given without its parentheses.
run_case none
assert_eq "AC-107-2: xcodebuild exited with 0 in the record" 0 "$(cat "$recorded/none/exit")"
assert_eq "AC-107-2: the exit code" 1 "$code"
has_line "AC-107-2: the reason" "$out" "No test ran."
assert_eq "AC-107-2: the last line" "Result: failed" "$(last_line "$out")"
has_line "AC-107-3: the selection" "$out" "Not run: SampleTests/NewSuite/sums"

# A test that skips itself did not run.
run_case skipped
assert_eq "AC-107-2: the exit code with a skipped test" 1 "$code"
has_line "AC-107-2: the reason with a skipped test" "$out" "No test ran."
has_line "AC-107-3: the selection with a skipped test" "$out" "Not run: SampleTests/OldTests/testSkips"

# One selection of three matches. The last one is given as an argument of its own.
run_case partly
assert_eq "AC-107-3: xcodebuild exited with 0 in the record" 0 "$(cat "$recorded/partly/exit")"
assert_eq "AC-107-3: the exit code when another selection passed" 1 "$code"
assert_eq "AC-107-3: the lines for the selections" \
  "Not run: SampleTests/NoSuchTests
Not run: SampleTests/NewSuite/sums" "$(printf '%s\n' "$out" | grep '^Not run:')"
assert_not_contains "AC-107-3: a test ran" "$out" "No test ran."
assert_eq "AC-107-3: the last line" "Result: failed" "$(last_line "$out")"

# The build failed, so xcodebuild exited with 65.
run_case broken
assert_eq "AC-107-3: the exit code after a failed build" 1 "$code"
has_line "AC-107-3: the selection after a failed build" "$out" "Not run: SampleTests/OldTests/testPlus"

finish
