#!/usr/bin/env bash
# AC-1 of spec-page: the page holds every assumption, AC, and BC of the spec file.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/page.sh"

new_page all
run_page
assert_eq "AC-1: exit code" "0" "$page_code"
assert_file "AC-1: the page" "$html_file"
all="$(shown)"
for part in "The cart holds the items of one user." "Prices are in one currency." \
  "WHEN step 1 runs, the system SHALL show 1." \
  "The system SHALL show the total in a size that is easy to read." \
  "No test can decide whether the size is easy to read." \
  "Open the cart on a phone and read the total." \
  "add an item to the cart" "the quantity is 1 or more." "the total grows by the price." \
  "no quantity is above the stock."; do
  assert_contains "AC-1: the page" "$all" "$part"
done
assert_contains "AC-1: the row of the AC" "$(shown ac-1)" "WHEN step 1 runs"
assert_contains "AC-1: the row of the BC" "$(shown bc-1)" "the total grows by the price."

finish
