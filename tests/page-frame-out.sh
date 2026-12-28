#!/usr/bin/env bash
# AC-18 of spec-page: the ACs outside the preconditions of a BC stand in a frame that says so.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/page.sh"

new_page out
add_ac 3
sed '/^Check: examples$/d' "$spec" > spec.new && mv spec.new "$spec"
add_bc 2
list_acs "ACs in range: AC-1" "ACs out of range: AC-2, AC-3"
run_page
assert_eq "AC-18: exit code" "0" "$page_code"
assert_eq "AC-18: the AC in range" "frame-bc-2" "$(frame_of ac-1)"
assert_eq "AC-18: the first AC out of range" "frame-out-bc-2" "$(frame_of ac-2)"
assert_eq "AC-18: the second AC out of range" "frame-out-bc-2" "$(frame_of ac-3)"
assert_contains "AC-18: the title" "$(shown frame-out-bc-2)" "Situations that do not satisfy the preconditions of BC-2"
assert_not_contains "AC-18: no such frame for BC-1" "$(shown)" "the preconditions of BC-1"
assert_not_contains "AC-18: the line is not a text of the page" "$(shown)" "ACs out of range:"

finish
