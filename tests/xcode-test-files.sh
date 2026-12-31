#!/usr/bin/env bash
# AC-107-6 and AC-107-7 of specs/xcode-test/spec.md: the script hands its arguments to xcodebuild
# and keeps the result bundle and the log of each run in a folder of its own.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/xcode-fake.sh"

run_case passed
assert_eq "AC-107-6: the arguments of the caller come first" \
  "$(cat "$recorded/passed/args")
-resultBundlePath" "$(sed '$d' "$calls")"
bundle="$(path_after 'Result bundle')"
log="$(path_after Log)"
assert_eq "AC-107-7: the place of the result bundle" "$(tail -n 1 "$calls")" "$bundle"
if [ -d "$bundle" ]; then pass; else fail "AC-107-7: no result bundle at '$bundle'"; fi
assert_file "AC-107-7: the log" "$log"
assert_eq "AC-107-7: the log holds both streams" \
  "$(cat "$recorded/passed/output.txt")
fake xcodebuild: a line to standard error" "$(cat "$log")"
assert_not_contains "AC-107-7: the output of xcodebuild is not printed" "$out" "Test Suite"

# A second run leaves the files of the first one alone.
before="$(cat "$log")"
run_case passed
if [ "$(dirname "$bundle")" != "$(dirname "$(path_after 'Result bundle')")" ]; then
  pass
else
  fail "AC-107-6: two runs used the folder '$(dirname "$bundle")'"
fi
assert_eq "AC-107-6: the log of the first run" "$before" "$(cat "$log")"

# The places are printed after a failed build too.
run_case broken
if [ -d "$(path_after 'Result bundle')" ]; then pass; else fail "AC-107-7: no result bundle after a failed build"; fi
assert_file "AC-107-7: the log after a failed build" "$(path_after Log)"

finish
