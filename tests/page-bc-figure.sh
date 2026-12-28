#!/usr/bin/env bash
# AC-26 of spec-page: a BC reads as preconditions, operation, postconditions, and then invariants.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/page.sh"

new_page figure
add_bc 2
run_page
assert_eq "AC-26: exit code" "0" "$page_code"
in_order "AC-26: BC-1" "$(shown bc-1)" "BC-1" "Precondition" "the quantity is 1 or more." "add an item to the cart" \
  "Postcondition" "the total grows by the price." "Invariant" "no quantity is above the stock."
in_order "AC-26: a BC with one term" "$(shown bc-2)" "BC-2" "run step 2" "Postcondition" "step 2 is done."
assert_not_contains "AC-26: no empty precondition" "$(shown bc-2)" "Precondition"
assert_not_contains "AC-26: no empty invariant" "$(shown bc-2)" "Invariant"

finish
