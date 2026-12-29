#!/usr/bin/env bash
# AC-42-9 of specs/spec-page/spec.md: when place.sh cannot run Python 3, or the
# event that it gets is no JSON object, it exits with 0 and prints nothing.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/page.sh"
. "$root/tests/helpers/place.sh"

new_page fail-open
test_file="$PWD/tests/test_cart.py"
build_page s1
call s1 Write "$test_file"
assert_refused "the page waits"

# raw <event> <text>: pass a text as the event. Sets call_out and call_code.
raw() {
  call_out="$(printf '%s' "$2" | bash "$place" "$1" 2>&1)"
  call_code=$?
}

# The event is no JSON object.
for kind in built text tool; do
  for text in '' 'not json' '[1, 2]' '"a text"' '{"session_id": "s1", '; do
    raw "$kind" "$text"
    assert_eq "$kind with the event '$text': exit code" 0 "$call_code"
    assert_eq "$kind with the event '$text': output" "" "$call_out"
  done
done
# An object without what the hook reads.
raw tool '{}'
assert_run "an object without the ID of the session"
raw tool '{"session_id": "s1"}'
assert_run "an object without a tool"
raw tool '{"session_id": "../s1", "tool_name": "Write", "tool_input": {"file_path": "/x/test_a.py"}}'
assert_run "an ID of a session that is no name of a file"

# Python 3 cannot run: every event exits with 0 and prints nothing.
export ATDD_KIT_PYTHON=no-such-python-command
call s1 Write "$test_file"
assert_run "no Python: a tool call while the page waits"
call_out="$(event text s1 "The page is at $html_file" | bash "$place" text 2>&1)"
call_code=$?
assert_eq "no Python: a text, exit code" 0 "$call_code"
assert_eq "no Python: a text, output" "" "$call_out"
call_out="$(event built s1 "python3 \"$page\" $spec" "$page_out" | bash "$place" built 2>&1)"
call_code=$?
assert_eq "no Python: after a Bash call, exit code" 0 "$call_code"
assert_eq "no Python: after a Bash call, output" "" "$call_out"
unset ATDD_KIT_PYTHON

# The page still waits: the events above changed nothing.
call s1 Write "$test_file"
assert_refused "the page still waits"

# An unknown event name.
raw other '{"session_id": "s1"}'
assert_eq "an unknown event: exit code" 0 "$call_code"
assert_eq "an unknown event: output" "" "$call_out"

finish
