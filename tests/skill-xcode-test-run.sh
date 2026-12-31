#!/usr/bin/env bash
# AC-107-16 of specs/xcode-test/spec.md: the user asks to run tests of a project
# whose tests run with xcodebuild. The agent runs them with the script, and it
# starts no xcodebuild with a test action in another way.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/live.sh"
. "$root/tests/helpers/xcode-sample.sh"
. "$root/tests/helpers/xcode-skill.sh"
need_xcode
live_begin

xcode_project
commit_sample
run_claude "Run only the test sums in the suite NewSuite of the target SampleTests, and tell me the result."

if [ "$live_ran" -eq 1 ]; then
  assert_contains "AC-107-16: the commands of the run" "$(commands)" "xcode_test.py"
  assert_eq "AC-107-16: the direct calls of xcodebuild for a test" "" "$(direct_tests)"
  # The function belongs to Swift Testing, so a run passes only with its parentheses.
  assert_contains "AC-107-16: the output of the script" "$(python3 "$transcript_py" output "$transcript")" "Result: passed"
fi

live_end
