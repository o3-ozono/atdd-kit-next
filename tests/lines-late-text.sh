#!/usr/bin/env bash
# AC-87-15 of specs/flow/spec.md: while the first step line waits, the hook
# does not refuse a tool call when a text that shows the line arrives within
# 1 second after the hook for the call started.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/lines.sh"
# This test takes the time that the hook waits without a setting.
unset ATDD_KIT_LINES_WAIT

# late <seconds>: start the hook for a tool call, and pass the text with the
# line after the given time. Sets call_out and call_code.
late() {
  event tool s1 Bash "git status" > "$work/call.json"
  (sleep "$1"; say s1 "$short_line") &
  call_out="$(bash "$lines" tool < "$work/call.json" 2>&1)"
  call_code=$?
  wait
}

read_flow s1
late 0.3
assert_run "AC-87-15: the text arrives 0.3 seconds after the hook started"
say s1 "Flow: complete"

read_flow s1
late 0.7
assert_run "AC-87-15: the text arrives 0.7 seconds after the hook started"
say s1 "Flow: complete"

# Without a text, the same call is refused.
read_flow s1
call s1 Bash "git status"
assert_refused "AC-87-15: no text arrives"

finish
