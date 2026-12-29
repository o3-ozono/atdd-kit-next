#!/usr/bin/env bash
# AC-26 of spec-page: a BC reads as the name of its operation, its preconditions, its postconditions, and then its invariants.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/page.sh"

new_page figure
add_bc 2
# The terms of BC-3 stand in another order in the spec file.
printf '\n### BC-3 empty the cart\n- Invariant: the cart belongs to one user.\n- Postcondition: the total is 0.\n- Precondition: the cart exists.\n\nCheck: examples\n' >> "$spec"
run_page
assert_eq "AC-26: exit code" "0" "$page_code"
in_order "AC-26: BC-1" "$(shown full-bc-1)" "BC-1" "add an item to the cart" "Precondition" "the quantity is 1 or more." \
  "Postcondition" "the total grows by the price." "Invariant" "no quantity is above the stock."
in_order "AC-26: a BC with one term" "$(shown full-bc-2)" "BC-2" "run step 2" "Postcondition" "step 2 is done."
assert_not_contains "AC-26: no empty precondition" "$(shown full-bc-2)" "Precondition"
assert_not_contains "AC-26: no empty invariant" "$(shown full-bc-2)" "Invariant"
in_order "AC-26: the order does not follow the spec file" "$(shown full-bc-3)" "BC-3" "empty the cart" "Precondition" "the cart exists." \
  "Postcondition" "the total is 0." "Invariant" "the cart belongs to one user."

finish
