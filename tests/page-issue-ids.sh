#!/usr/bin/env bash
# AC-39 of spec-page: the page shows ACs and BCs whose IDs have an issue number
# in front, and reads such IDs in the lines of a BC about ACs.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/page.sh"

new_page ids
add_id 12-AC-1 3
add_id 12-AC-2 4
printf '\n### 12-BC-1 run step 5\n- Postcondition: step 5 is done.\n\nCheck: examples\nACs in range: 12-AC-1, AC-1\nACs out of range: 12-AC-2\n' >> "$spec"
run_page
assert_eq "AC-39: exit code" "0" "$page_code"
assert_contains "AC-39: the AC with a number" "$(shown 12-ac-1)" "12-AC-1"
assert_contains "AC-39: the sentence of the AC" "$(shown 12-ac-1)" "show 3"
assert_contains "AC-39: the BC with a number" "$(shown 12-bc-1)" "12-BC-1"
assert_eq "AC-39: the AC with a number in range" "frame-12-bc-1" "$(frame_of 12-ac-1)"
assert_eq "AC-39: the AC without a number in range" "frame-12-bc-1" "$(frame_of ac-1)"
assert_eq "AC-39: the AC with a number out of range" "frame-out-12-bc-1" "$(frame_of 12-ac-2)"
assert_contains "AC-39: the title of the frame out of range" "$(shown frame-out-12-bc-1)" "the preconditions of 12-BC-1"
assert_not_contains "AC-39: the lines are not a text of the page" "$(shown)" "ACs in range:"

# A spec file whose ACs all have an issue number has an AC.
new_cart only
mkdir -p .atdd-kit
printf 'spec_language: en\n' > .atdd-kit/config.yml
add_id 7-AC-1 1
run_page
assert_eq "AC-39: only IDs with a number: exit code" "0" "$page_code"
assert_contains "AC-39: only IDs with a number: the AC" "$(shown 7-ac-1)" "7-AC-1"

finish
