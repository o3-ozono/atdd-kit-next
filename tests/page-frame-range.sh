#!/usr/bin/env bash
# AC-17 of spec-page: the ACs in the range of a BC stand in the frame of that BC.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/page.sh"

new_page range
add_ac 3
add_bc 2
sed 's/^Check: examples$/&\
ACs in range: AC-1/' "$spec" > spec.new
# The second BC takes the line as a list item.
python3 - spec.new "$spec" <<'PY'
import sys
s = open(sys.argv[1], encoding="utf-8").read()
at = s.rindex("ACs in range: AC-1")
open(sys.argv[2], "w", encoding="utf-8").write(s[:at] + "- ACs in range: AC-3, AC-2" + s[at + len("ACs in range: AC-1"):])
PY
run_page
assert_eq "AC-17: exit code" "0" "$page_code"
assert_eq "AC-17: the frame of BC-1" "frame-bc-1" "$(frame_of bc-1)"
assert_eq "AC-17: the frame of AC-1" "frame-bc-1" "$(frame_of ac-1)"
assert_eq "AC-17: the frame of BC-2" "frame-bc-2" "$(frame_of bc-2)"
assert_eq "AC-17: the frame of AC-2" "frame-bc-2" "$(frame_of ac-2)"
assert_eq "AC-17: the frame of AC-3" "frame-bc-2" "$(frame_of ac-3)"
assert_not_contains "AC-17: the line is not a text of the page" "$(shown)" "ACs in range:"

finish
