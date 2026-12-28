#!/usr/bin/env bash
# AC-20 of spec-page: while a BC lists no ACs, the page says that the BC of the other ACs is not given.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/page.sh"

title="ACs whose BC is not given in the spec file"

new_page silent
run_page
assert_eq "AC-20: exit code" "0" "$page_code"
assert_eq "AC-20: the frame of AC-1" "frame-none" "$(frame_of ac-1)"
assert_eq "AC-20: the frame of AC-2" "frame-none" "$(frame_of ac-2)"
assert_contains "AC-20: the title" "$(shown frame-none)" "$title"
assert_not_contains "AC-20: no claim about the BC" "$(shown)" "ACs without a BC"

# One BC with a line is not enough.
add_bc 2
list_acs "ACs in range: AC-1"
run_page
assert_eq "AC-20: a listed AC" "frame-bc-2" "$(frame_of ac-1)"
assert_contains "AC-20: the title with one silent BC" "$(shown frame-none)" "$title"

finish
