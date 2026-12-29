#!/usr/bin/env bash
# AC-42-7 of specs/spec-page/spec.md: when the hook has refused tool calls in
# two rounds since the latest Bash call that started a wait, it does not refuse
# a tool call that arrives after the second round, and it stops waiting for
# every page of the session.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/page.sh"
. "$root/tests/helpers/place.sh"

new_page rounds
test_file="$PWD/tests/test_cart.py"
# The time after which the hook of a call starts in a new round.
next_round() { sleep 2.1; }

build_page s1
# Round 1: the calls of one reply arrive together and are all refused.
call s1 Write "$test_file"
assert_refused "round 1, first call"
call s1 Write "$PWD/tests/test_stock.py"
assert_refused "round 1, second call"
call s1 Bash "git status"
assert_refused "round 1, third call"
next_round
# Round 2.
call s1 Write "$test_file"
assert_refused "round 2, first call"
call s1 Bash "git status"
assert_refused "round 2, second call"
# A call that works on pages is no call of a round.
call s1 Write "$PWD/.atdd-kit/page/specs__cart__spec.ja.json"
assert_run "a call that works on pages after round 2"
next_round
# After the second round: not refused, and nothing waits from here on.
call s1 Write "$test_file"
assert_run "the call after the second round"
call s1 Bash "git status"
assert_run "a later call, less than 2 seconds after it"
next_round
call s1 Write "$test_file"
assert_run "a later call in another round"

# A build between the rounds starts the count again.
build_page s1
call s1 Write "$test_file"
assert_refused "count again: round 1"
next_round
build_page s1
call s1 Write "$test_file"
assert_refused "count again: round 1 after the second build"
next_round
call s1 Write "$test_file"
assert_refused "count again: round 2 after the second build"
next_round
call s1 Write "$test_file"
assert_run "count again: the call after the second round"

# Two pages wait: the call after the second round ends the wait for both.
build_page s1
mkdir -p specs/stock
sed 's/^# cart/# stock/' "$spec" > specs/stock/spec.md
stock_out="$(python3 "$page" specs/stock/spec.md 2>&1)"
event built s1 "python3 \"$page\" specs/stock/spec.md" "$stock_out" | bash "$place" built
call s1 Write "$test_file"
assert_refused "two pages: round 1"
next_round
call s1 Write "$test_file"
assert_refused "two pages: round 2"
next_round
call s1 Write "$test_file"
assert_run "two pages: the call after the second round"
call s1 Write "$test_file"
assert_run "two pages: nothing waits"

finish
