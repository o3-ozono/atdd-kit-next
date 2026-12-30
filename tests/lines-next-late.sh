#!/usr/bin/env bash
# AC-89-4 of specs/flow/spec.md: while the next step line waits, the hook does
# not refuse a held call when a text that shows the line arrives within 1 second
# after the hook for the call started.
# This test takes the time that the hook waits without a setting.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/lines.sh"
unset ATDD_KIT_LINES_WAIT

in_atdd s1
event tool s1 Bash "git commit -m change" > "$work/call.json"
(sleep 0.5; say s1 "Step 3 of 3: commit. This is the last step.") &
call_out="$(bash "$lines" tool < "$work/call.json" 2>&1)"
call_code=$?
wait
assert_run "AC-89-4: the text arrives 0.5 seconds after the hook started"
say s1 "Flow: complete"

# Without a text, the same call is refused.
in_atdd s1
call s1 Bash "git commit -m change"
assert_refused "AC-89-4: no text arrives"
say s1 "Flow: complete"

# The same in the wait after the first step line.
in_interview s1
event tool s1 Bash "git merge work/fix-typo" > "$work/call.json"
(sleep 0.5; say s1 "Step 2 of 3: atdd. Done in an earlier run.") &
call_out="$(bash "$lines" tool < "$work/call.json" 2>&1)"
call_code=$?
wait
assert_run "AC-89-4: after the first step line, the text arrives 0.5 seconds after the hook started"
say s1 "Flow: complete"
in_interview s1
call s1 Bash "git merge work/fix-typo"
assert_refused "AC-89-4: after the first step line, no text arrives"

finish
