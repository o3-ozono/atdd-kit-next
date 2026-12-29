#!/usr/bin/env bash
# AC-34 of spec-page: the full text of an AC without a test has the label, the reason, and the steps.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/page.sh"

new_page hand
run_page
assert_eq "AC-34: exit code" "0" "$page_code"
ac="$(shown full-ac-2)"
assert_contains "AC-34: the label" "$ac" "No test"
assert_contains "AC-34: the reason" "$ac" "No test can decide whether the size is easy to read."
assert_contains "AC-34: the steps" "$ac" "Open the cart on a phone and read the total."
assert_not_contains "AC-34: an AC with a test" "$(shown full-ac-1)" "No test"

# The label does not depend on the words of the reason.
sed 's/^Not verified: .*/Not verified: Nobody can measure it./' "$spec" > spec.new && mv spec.new "$spec"
run_page
assert_contains "AC-34: the label with another reason" "$(shown full-ac-2)" "No test"
assert_contains "AC-34: the other reason" "$(shown full-ac-2)" "Nobody can measure it."

finish
