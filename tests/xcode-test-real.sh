#!/usr/bin/env bash
# AC-107-14 of specs/xcode-test/spec.md: the script gives the same verdicts with
# the xcodebuild of Xcode as with the recorded output. It builds a small Swift
# package for macOS, so it needs no simulator. Without Xcode it prints SKIP.
# When a new Xcode makes this test fail, record its output again with
# tests/helpers/xcode-record.sh.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/xcode-sample.sh"
if ! have_xcode; then
  echo "SKIP: xcode-test-real needs Xcode."
  exit 0
fi
script="$root/plugins/atdd-kit-ios/skills/xcode-test/scripts/xcode_test.py"
work="$(mktemp -d)" || exit 1
work="$(cd "$work" && pwd -P)" || exit 1
trap 'rm -rf "$work"' EXIT
mkdir "$work/tmp"
xcode_sample "$work/sample"
cp -R "$work/sample" "$work/broken"
break_sample "$work/broken"

# real <name> <package> <action> <selection>...: one run with the output in $work/<name>.txt.
real() {
  local name="$1" package="$2" action="$3"
  shift 3
  (cd "$work/$package" && TMPDIR="$work/tmp" python3 -B "$script" "$action" -scheme Sample \
    -destination platform=macOS -derivedDataPath dd "$@") > "$work/$name.txt" 2>&1
  echo $? > "$work/$name.code"
}

# The first run builds the package. The runs after it use that build.
real passes sample test -only-testing:SampleTests/OldTests/testPlus '-only-testing:SampleTests/NewSuite/sums()' &
real broken broken test -only-testing:SampleTests &
wait
real none sample test-without-building -only-testing:SampleTests/NewSuite/sums &
real fails sample test-without-building -only-testing:SampleTests/OldTests/testFails &
wait

# verdict <name> <exit code> <line>
verdict() {
  assert_eq "AC-107-14 ($1): the exit code" "$2" "$(cat "$work/$1.code")"
  assert_contains "AC-107-14 ($1): the output" "$(cat "$work/$1.txt")" "$3"
}
verdict passes 0 "Tests: 2 passed, 0 failed, 0 expected failures, 0 skipped"
verdict none 1 "Not run: SampleTests/NewSuite/sums"
verdict fails 1 "Failed: SampleTests/OldTests/testFails: XCTAssertEqual failed"
verdict broken 1 "Broken.swift:1:"

finish
