#!/usr/bin/env bash
# AC-107-10 to AC-107-13 of specs/xcode-test/spec.md: the script fails when it cannot read the
# result, and starts no xcodebuild when a call cannot give one.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/xcode-fake.sh"

for how in fail text; do
  export FAKE_XCRUN="$how"
  run_case passed
  assert_eq "AC-107-10 ($how): the exit code" 1 "$code"
  has_line "AC-107-10 ($how): the reason" "$out" "The result bundle cannot be read."
  assert_eq "AC-107-10 ($how): the last line" "Result: failed" "$(last_line "$out")"
done
unset FAKE_XCRUN

# refused <name> <part of the message>: the last call started no xcodebuild.
refused() {
  assert_eq "$1: the exit code" 2 "$code"
  assert_contains "$1: the message" "$err" "$2"
  assert_eq "$1: the calls of xcodebuild" "" "$(cat "$calls")"
}
export FAKE_XCODE_CASE=passed
run_script -scheme Sample -only-testing:SampleTests
refused "AC-107-11: no action" "test-without-building"
run_script build -scheme Sample
refused "AC-107-11: another action" "test-without-building"
run_script
refused "AC-107-11: no argument" "test-without-building"
run_script test -scheme Sample -resultBundlePath mine.xcresult
refused "AC-107-11: a result bundle of the caller" "-resultBundlePath"

run_script test -scheme Sample "-only-testing:@$work/no-such-list"
refused "AC-107-12: a list that does not exist" "$work/no-such-list"

# A folder with python3 alone, so that PATH has no xcodebuild.
mkdir "$work/only-python"
ln -s "$(python3 -c 'import sys; print(sys.executable)')" "$work/only-python/python3"
err="$(PATH="$work/only-python" "$work/only-python/python3" -B "$script" test -scheme Sample 2>&1 >/dev/null)"
code=$?
assert_eq "AC-107-13: the exit code" 2 "$code"
assert_contains "AC-107-13: the message" "$err" "xcodebuild"

finish
