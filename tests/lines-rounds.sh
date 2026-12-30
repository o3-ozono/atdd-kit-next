#!/usr/bin/env bash
# AC-87-16 of specs/flow/spec.md: when the hook has refused tool calls in two
# rounds since the latest Bash call that started the wait, it does not refuse a
# call whose hook starts 2 seconds or more after the second round began, and
# the first step line waits no longer in the session.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/lines.sh"

# The time after which the hook of a call starts in a new round.
next_round() { sleep 2.1; }

read_flow s1
# Round 1: the calls of one reply arrive together and are all refused.
call s1 Bash "git status"
assert_refused "AC-87-16: round 1, first call"
call s1 Write "$PWD/README.md"
assert_refused "AC-87-16: round 1, second call"
call s1 Skill "atdd-kit:atdd"
assert_refused "AC-87-16: round 1, third call"
next_round
# Round 2.
call s1 Bash "git status"
assert_refused "AC-87-16: round 2, first call"
call s1 Edit "$PWD/README.md"
assert_refused "AC-87-16: round 2, second call"
# A call that reads the flow is no call of a round.
call s1 Bash 'bash "/plugin/skills/setup/scripts/flow.sh" show'
assert_run "AC-87-16: a call that reads the flow after round 2"
next_round
# After the second round: not refused, and nothing waits from here on.
call s1 Bash "git status"
assert_run "AC-87-16: the call after the second round"
call s1 Write "$PWD/README.md"
assert_run "AC-87-16: a later call, less than 2 seconds after it"
next_round
call s1 Skill "atdd-kit:atdd"
assert_run "AC-87-16: a later call in another round"

# A Bash call that starts the wait between the rounds starts the count again.
read_flow s1
call s1 Bash "git status"
assert_refused "AC-87-16: count again: round 1"
next_round
read_flow s1
call s1 Bash "git status"
assert_refused "AC-87-16: count again: round 1 after steps.sh ran again"
next_round
call s1 Bash "git status"
assert_refused "AC-87-16: count again: round 2 after steps.sh ran again"
next_round
call s1 Bash "git status"
assert_run "AC-87-16: count again: the call after the second round"

finish
