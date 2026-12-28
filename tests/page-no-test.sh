#!/usr/bin/env bash
# AC-34 of spec-page: an AC without a test is marked, with its reason and steps in its row.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/page.sh"

new_page hand
run_page
assert_eq "AC-34: exit code" "0" "$page_code"
row="$(shown ac-2)"
# The mark stands between the ID and the response.
mid="${row#*AC-2}"
mid="${mid%%The system SHALL*}"
assert_contains "AC-34: the mark" "$mid" "No test"
assert_contains "AC-34: the reason" "$row" "No test can decide whether the size is easy to read."
assert_contains "AC-34: the steps" "$row" "Open the cart on a phone and read the total."
assert_not_contains "AC-34: an AC with a test" "$(shown ac-1)" "No test"

# The mark does not depend on the words of the reason.
sed 's/^Not verified: .*/Not verified: Nobody can measure it./' "$spec" > spec.new && mv spec.new "$spec"
run_page
assert_contains "AC-34: the mark with another reason" "$(shown ac-2)" "No test"
assert_contains "AC-34: the other reason" "$(shown ac-2)" "Nobody can measure it."

finish
