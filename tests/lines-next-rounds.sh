#!/usr/bin/env bash
# AC-89-5 of specs/flow/spec.md: when the hook has refused tool calls in two
# rounds since the next step line began to wait, it does not refuse a held call
# whose hook starts 2 seconds or more after the second round began, and the line
# waits no longer in the session.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/lines.sh"

# The time after which the hook of a call starts in a new round.
next_round() { sleep 2.1; }
# commit <name> <refused|run>: a command that commits, and what the hook decides.
commit() {
  call s1 Bash "git commit -m change"
  "assert_$2" "AC-89-5: $1"
}

# Two rounds for the first step line do not count for the next step line.
read_flow s1
call s1 Bash "git status"
assert_refused "the first step line waits: round 1"
next_round
call s1 Bash "git status"
assert_refused "the first step line waits: round 2"
say s1 "$short_line"
say s1 "Step 2 of 3: atdd. Next: commit."

commit "round 1, first call" refused
commit "round 1, second call" refused
next_round
# A call that does other work is no call of a round.
call s1 Bash "python3 -m unittest"
assert_run "AC-89-5: a call that does other work"
commit "round 2" refused
next_round
commit "the call after the second round" run
commit "a later call, less than 2 seconds after it" run
next_round
commit "a later call in another round" run
say s1 "Flow: complete"

# The same in the wait after the first step line. Its rounds do not count for
# the wait after the step line of `atdd`.
read_flow s1
call s1 Bash "git status"
assert_refused "the first step line waits again: round 1"
next_round
call s1 Bash "git status"
assert_refused "the first step line waits again: round 2"
say s1 "$short_line"
commit "after the first step line: round 1" refused
next_round
commit "after the first step line: round 2" refused
# The same line again starts no new wait.
say s1 "$short_line"
next_round
commit "after the first step line: the call after the second round" run
next_round
commit "after the first step line: a later call in another round" run
say s1 "Step 2 of 3: atdd. Next: commit."
commit "after the step line of atdd that follows: round 1" refused
next_round
commit "after the step line of atdd that follows: round 2" refused

finish
