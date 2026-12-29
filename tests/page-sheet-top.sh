#!/usr/bin/env bash
# AC-64-2 of spec-page: the top of the page shows the kind and the title of the sheet.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/page.sh"

new_page top
write_sheet <<'JSON'
{"kind": "New feature #7", "title": "The cart shows the result of step 1",
 "parts": [{"steps": "How the cart runs", "items": ["Run step 1"]}]}
JSON
run_page
assert_eq "AC-64-2: exit code" "0" "$page_code"
top="$(shown top)"
in_order "AC-64-2: the kind and the title" "$top" "New feature #7" "The cart shows the result of step 1"
in_order "AC-64-2: above the parts of the sheet" "$(shown)" "New feature #7" "The cart shows the result of step 1" "How the cart runs"
assert_eq "AC-64-2: the kind" "New feature #7" "$(shown kind)"
assert_eq "AC-64-2: the title" "The cart shows the result of step 1" "$(shown headline)"
assert_not_contains "AC-64-2: the top holds no AC" "$top" "WHEN step 1 runs"

# A sheet without a kind and a title.
write_sheet <<'JSON'
{"parts": []}
JSON
run_page
assert_eq "AC-64-2: exit code without a kind" "0" "$page_code"
assert_eq "AC-64-2: no kind" "0" "$(count_of kind)"
assert_eq "AC-64-2: no title" "0" "$(count_of headline)"

finish
