#!/usr/bin/env bash
# AC-87-19 of specs/flow/spec.md: when lines.sh cannot run Python 3, or the
# event that it gets is no JSON object, it exits with 0 and prints nothing.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/lines.sh"

read_flow s1
call s1 Bash "git status"
assert_refused "the line waits"

# raw <event> <text>: pass a text as the event. Sets call_out and call_code.
raw() {
  call_out="$(printf '%s' "$2" | bash "$lines" "$1" 2>&1)"
  call_code=$?
}

# The event is no JSON object.
for kind in read text tool; do
  for text in '' 'not json' '[1, 2]' '"a text"' '{"session_id": "s1", '; do
    raw "$kind" "$text"
    assert_eq "AC-87-19: $kind with the event '$text': exit code" 0 "$call_code"
    assert_eq "AC-87-19: $kind with the event '$text': output" "" "$call_out"
  done
done
# The same texts with the words that lines.sh looks for before it starts Python.
raw read 'steps.sh 1. interview not json'
assert_eq "AC-87-19: read with a text that holds the words: exit code" 0 "$call_code"
assert_eq "AC-87-19: read with a text that holds the words: output" "" "$call_out"
# An object without what the hook reads.
raw tool '{}'
assert_run "AC-87-19: an object without the ID of the session"
raw tool '{"session_id": "s1"}'
assert_run "AC-87-19: an object without a tool"
raw tool '{"session_id": "s1", "tool_name": "Bash", "tool_input": "git status"}'
assert_run "AC-87-19: a tool whose input is no object"
raw tool '{"session_id": "../s1", "tool_name": "Bash", "tool_input": {"command": "git status"}}'
assert_run "AC-87-19: an ID of a session that is no name of a file"
raw text '{"session_id": "s1", "delta": 5}'
assert_eq "AC-87-19: a text that is no string: exit code" 0 "$call_code"
assert_eq "AC-87-19: a text that is no string: output" "" "$call_out"
raw read '{"session_id": "s1", "tool_name": "Bash", "tool_input": {"command": "bash steps.sh"}, "tool_response": 7, "note": "1. interview"}'
assert_eq "AC-87-19: an output that is no text: exit code" 0 "$call_code"
assert_eq "AC-87-19: an output that is no text: output" "" "$call_out"

# Python 3 cannot run: every event exits with 0 and prints nothing.
export ATDD_KIT_PYTHON=no-such-python-command
call s1 Bash "git status"
assert_run "AC-87-19: no Python: a tool call while the line waits"
call_out="$(event text s1 "$short_line" | bash "$lines" text 2>&1)"
call_code=$?
assert_eq "AC-87-19: no Python: a text, exit code" 0 "$call_code"
assert_eq "AC-87-19: no Python: a text, output" "" "$call_out"
call_out="$(event read s1 "$read_command" "$short_flow" | bash "$lines" read 2>&1)"
call_code=$?
assert_eq "AC-87-19: no Python: after a Bash call, exit code" 0 "$call_code"
assert_eq "AC-87-19: no Python: after a Bash call, output" "" "$call_out"
unset ATDD_KIT_PYTHON

# The line still waits: the events above changed nothing.
call s1 Bash "git status"
assert_refused "the line still waits"

# An unknown event name.
raw other '{"session_id": "s1"}'
assert_eq "AC-87-19: an unknown event: exit code" 0 "$call_code"
assert_eq "AC-87-19: an unknown event: output" "" "$call_out"

finish
