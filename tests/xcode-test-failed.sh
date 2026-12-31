#!/usr/bin/env bash
# AC-107-4, AC-107-8, and AC-107-9 of specs/xcode-test/spec.md: the script names each failed test,
# the exit code of xcodebuild, and the errors of a build that failed.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/xcode-fake.sh"

run_case failed
assert_eq "AC-107-4: the exit code" 1 "$code"
assert_eq "AC-107-4: the lines for the failed tests" \
  'Failed: SampleTests/OldTests/testFails: XCTAssertEqual failed: ("3") is not equal to ("4")' \
  "$(printf '%s\n' "$out" | grep '^Failed:')"
has_line "AC-107-8: the exit code of xcodebuild" "$out" "xcodebuild exited with 65."
assert_eq "AC-107-8: the last line" "Result: failed" "$(last_line "$out")"
assert_not_contains "AC-107-9: a run with tests prints no line of the log" "$out" "error:"

run_case broken
assert_eq "AC-107-8: the exit code when no test failed" 1 "$code"
assert_not_contains "AC-107-8: no test failed" "$out" "Failed:"
has_line "AC-107-8: the exit code of xcodebuild when no test failed" "$out" "xcodebuild exited with 65."
assert_eq "AC-107-8: the last line when no test failed" "Result: failed" "$(last_line "$out")"
assert_eq "AC-107-9: the lines with error:" \
  "$(grep -F 'error:' "$recorded/broken/output.txt" | awk '!seen[$0]++')" \
  "$(printf '%s\n' "$out" | grep -F 'error:')"
assert_contains "AC-107-9: the record holds an error" "$out" "Broken.swift:1:"

finish
