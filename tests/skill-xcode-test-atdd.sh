#!/usr/bin/env bash
# AC-107-17 of specs/xcode-test/spec.md: the atdd skill takes a request in a
# project whose tests run with xcodebuild, in a session that also has the plugin
# atdd-kit-ios. The test command of each red record holds the path of the script.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/live.sh"
. "$root/tests/helpers/xcode-sample.sh"
with_atdd=1
. "$root/tests/helpers/xcode-skill.sh"
need_xcode
live_begin

xcode_project
# One test of this file fails on purpose. The project of a user starts green.
rm "$proj/Tests/SampleTests/OldTests.swift"
commit_sample
run_claude "/atdd-kit:atdd Add a public function minus(_ a: Int, _ b: Int) -> Int to the package. It returns a - b, also when the result is negative. Nothing else is open." \
  --plugin-dir "$root/plugins/atdd-kit"

if [ "$live_ran" -eq 1 ]; then
  # A record starts with the line `record TAB red TAB <ID>`, and the line after
  # it holds the test command.
  red="$(cat "$proj"/.atdd-kit/run/*.records 2>/dev/null | awk -F '\t' 'on && $1 == "cmd" { print $2; on = 0 } $1 == "record" { on = ($2 == "red") }')"
  if [ -n "$red" ]; then pass; else fail "AC-107-17: the run recorded no test as red. Transcript: $transcript"; fi
  assert_eq "AC-107-17: the red records without the script" "" "$(printf '%s\n' "$red" | grep -vF 'xcode_test.py')"
fi

live_end
