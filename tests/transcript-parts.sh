#!/usr/bin/env bash
# A regression test for what transcript.py takes from a transcript
# (specs/skill-tests/spec.md): the tool calls, the texts, the output of the
# Bash calls, the session, and the result of a transcript in which every
# message is an object.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/transcript-sample.sh"
transcript_py="$root/tests/helpers/transcript.py"

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
write_transcript "$work/plain.jsonl"
tab="$(printf '\t')"

events="$(python3 "$transcript_py" events "$work/plain.jsonl")"
assert_eq "events: exit code" 0 "$?"
assert_eq "events: the tool calls of the main agent" "1${tab}Read${tab}ok${tab}specs/cart/spec.md
2${tab}Bash${tab}error${tab}sh tests/one.test.sh
3${tab}Bash${tab}ok${tab}sh tests/all.sh" "$events"

steps="$(python3 "$transcript_py" steps "$work/plain.jsonl")"
assert_eq "steps: exit code" 0 "$?"
assert_eq "steps: the first step is the text" "1${tab}text${tab}-${tab}Task type: bug fix" "$(printf '%s\n' "$steps" | sed -n 1p)"
assert_eq "steps: the number of steps" 4 "$(printf '%s\n' "$steps" | wc -l | tr -d ' ')"
assert_not_contains "steps: no call of a subagent" "$steps" "${tab}ls"

output="$(python3 "$transcript_py" output "$work/plain.jsonl")"
assert_eq "output: exit code" 0 "$?"
assert_contains "output: the failing call" "$output" "FAIL: one"
assert_contains "output: the passing call" "$output" "OK: all"
assert_not_contains "output: no output of the Read call" "$output" "# cart"

assert_eq "session" "sample-session-1" "$(python3 "$transcript_py" session "$work/plain.jsonl")"
assert_eq "result" "Result: complete" "$(python3 "$transcript_py" result "$work/plain.jsonl")"

finish
