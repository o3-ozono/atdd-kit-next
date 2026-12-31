#!/usr/bin/env bash
# AC-111-4, AC-111-5, and AC-111-6 of specs/spec-page/spec.md: the page shows the
# path of the section how, the conditions of the section what, and what no test
# checks, without a click.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/page.sh"

new_page lists
write_task <<'JSON'
{
  "how": {"path": ["Shop", "Payment", "Stock"]},
  "what": {"all": ["Paid once", "Stock is right", "Mail is sent"]},
  "test": {"untested": ["The color of the button", "The speed"]}
}
JSON
run_page
assert_eq "AC-111-4: exit code" "0" "$page_code"
assert_eq "AC-111-4: the path" "Shop → Payment → Stock" "$(shown how-path)"
assert_contains "AC-111-4: the path is open and in the section how" "$(shown_open how)" "Shop → Payment → Stock"

in_order "AC-111-5: the conditions are open, in the order of the sheet" "$(shown_open what)" "Paid once" "Stock is right" "Mail is sent"
for condition in "Paid once" "Stock is right" "Mail is sent"; do
  assert_eq "AC-111-5: once: $condition" "1" "$(shown | grep -o "$condition" | wc -l | tr -d ' ')"
done

in_order "AC-111-6: what no test checks is open" "$(shown_open test)" "Not tested" "The color of the button" "The speed"
assert_not_contains "AC-111-6: no word for an empty list" "$(shown test)" "Nothing"

# Without a path and conditions the page has no place for them. The list of what
# no test checks is always there.
write_task <<'JSON'
{"test": {"untested": []}}
JSON
run_page
assert_eq "AC-111-6: exit code with an empty list" "0" "$page_code"
assert_eq "AC-111-4: no path" "0" "$(count_of how-path)"
assert_not_contains "AC-111-4: no sign" "$(shown)" "→"
assert_eq "AC-111-5: no conditions" "0" "$(count_of what-all)"
in_order "AC-111-6: an empty list" "$(shown_open test)" "Not tested" "Nothing"

run_page --lang ja
in_order "AC-111-6: an empty list in Japanese" "$(shown_open test)" "確かめないこと" "なし"

finish
