#!/usr/bin/env bash
# AC-64-2 of spec-page: the top of the page shows the kind, the title, and the request of the sheet, in this order.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/page.sh"

new_page top
write_task <<'JSON'
{"kind": "New feature #8", "title": "The cart shows the result of step 1", "request": "Show me what step 1 did."}
JSON
run_page
assert_eq "AC-64-2: exit code" "0" "$page_code"
top="$(shown top)"
in_order "AC-64-2: the kind, the title, and the request" "$top" "New feature #8" "The cart shows the result of step 1" "Show me what step 1 did."
in_order "AC-64-2: above the sections" "$(shown_open)" "New feature #8" "The cart shows the result of step 1" "Show me what step 1 did." "Why" "The user runs each step alone today."
assert_eq "AC-64-2: the kind" "New feature #8" "$(shown kind)"
assert_eq "AC-64-2: the title" "The cart shows the result of step 1" "$(shown headline)"
assert_contains "AC-64-2: the request" "$(shown request)" "Show me what step 1 did."
assert_not_contains "AC-64-2: the top holds no AC" "$top" "WHEN step 1 runs"

# A task without a sheet has none of them.
rm "$sheet_file"
run_page
assert_eq "AC-64-2: exit code without a sheet" "0" "$page_code"
for anchor in kind headline request; do
  assert_eq "AC-64-2: no element $anchor without a sheet" "0" "$(count_of "$anchor")"
done

finish
