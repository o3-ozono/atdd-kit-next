#!/usr/bin/env bash
# AC-42-6 of specs/spec-page/spec.md: while one page waits for its place, the
# hook does not refuse a tool call when a text that holds the place of the page
# arrives within 1 second after the hook for the call started.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/page.sh"
. "$root/tests/helpers/place.sh"
# This test takes the time that the hook waits without a setting.
unset ATDD_KIT_PLACE_WAIT

new_page late-text
test_file="$PWD/tests/test_cart.py"

# late <seconds>: start the hook for a tool call, and pass the text with the
# place after the given time. Sets call_out and call_code.
late() {
  event tool s1 Write "$test_file" > "$work/call.json"
  (sleep "$1"; say s1 "The page is at $html_file") &
  call_out="$(bash "$place" tool < "$work/call.json" 2>&1)"
  call_code=$?
  wait
}

build_page s1
late 0.3
assert_run "the text arrives 0.3 seconds after the hook started"

build_page s1
late 0.7
assert_run "the text arrives 0.7 seconds after the hook started"

# Without a text, the same call is refused.
build_page s1
call s1 Write "$test_file"
assert_refused "no text arrives"

finish
