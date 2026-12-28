#!/usr/bin/env bash
# AC-19 of spec-page: an AC that no BC lists stands in the frame of the ACs without a BC.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/page.sh"

new_page none
list_acs "ACs in range: AC-1"
add_ac 3
add_bc 2
list_acs "ACs out of range: AC-3"
run_page
assert_eq "AC-19: exit code" "0" "$page_code"
assert_eq "AC-19: the AC without a BC" "frame-none" "$(frame_of ac-2)"
assert_eq "AC-19: an AC with a BC" "frame-bc-1" "$(frame_of ac-1)"
assert_contains "AC-19: the title" "$(shown frame-none)" "ACs without a BC"

# A spec file without a BC has only this frame.
new_cart plain
add_ac 1
run_page
assert_eq "AC-19: a spec file without a BC" "frame-none" "$(frame_of ac-1)"
assert_contains "AC-19: its title" "$(shown frame-none)" "ACs without a BC"

# Without such an AC, the frame is not there.
new_page full
list_acs "ACs in range: AC-1, AC-2"
run_page
assert_eq "AC-19: no empty frame" "0" "$(python3 "$page_text" count "$html_file" frame-none 2>&1)"
assert_eq "AC-19: the last AC" "frame-bc-1" "$(frame_of ac-2)"

finish
