#!/usr/bin/env bash
# 15-AC-1 of specs/skill-tests/spec.md: with events whose message is a text in
# the transcript, transcript.py events, steps, and output exit with 0 and print
# what they print for the same transcript without those events.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/transcript-sample.sh"
transcript_py="$root/tests/helpers/transcript.py"

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
write_transcript "$work/plain.jsonl"
write_transcript "$work/mixed.jsonl" text-message
assert_eq "the mixed transcript holds three events whose message is a text" 3 "$(grep -c '"message": "' "$work/mixed.jsonl")"

for part in events steps output; do
  expected="$(python3 "$transcript_py" "$part" "$work/plain.jsonl" 2>&1)"
  [ -n "$expected" ] && pass || fail "$part: the transcript without such an event prints nothing"
  got="$(python3 "$transcript_py" "$part" "$work/mixed.jsonl" 2>&1)"
  assert_eq "$part: exit code" 0 "$?"
  assert_eq "$part: the same lines as without those events" "$expected" "$got"
done

finish
