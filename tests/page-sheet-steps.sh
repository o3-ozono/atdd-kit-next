#!/usr/bin/env bash
# AC-64-8 of spec-page: a list of steps of the sheet is shown in its order, with a label in each step that the task adds or changes.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/page.sh"

new_page steps
second_task
write_task <<'JSON'
{
  "how": {"details": [
    {"steps": "How the cart runs", "items": [
      "Open the cart",
      {"text": "Run step 1", "change": "changed", "note": "Now it shows nothing"},
      {"text": "Run step 3", "change": "added"},
      "Close the cart"
    ]}
  ]}
}
JSON
run_page
assert_eq "AC-64-8: exit code" "0" "$page_code"
in_order "AC-64-8: the title and the steps" "$(shown how-part-1)" "How the cart runs" "Open the cart" "Run step 1" "Run step 3" "Close the cart"
assert_eq "AC-64-8: a numbered list" "1" "$(python3 "$page_text" tags "$html_file" | grep -cx ol)"
step="$(shown how-part-1-step-2)"
assert_contains "AC-64-8: a changed step" "$step" "Changed"
assert_not_contains "AC-64-8: a changed step is not added" "$step" "Added"
assert_contains "AC-64-8: the note of the changed step" "$step" "Now it shows nothing"
step="$(shown how-part-1-step-3)"
assert_contains "AC-64-8: an added step" "$step" "Added"
assert_not_contains "AC-64-8: an added step is not changed" "$step" "Changed"
for n in 1 4; do
  step="$(shown "how-part-1-step-$n")"
  assert_not_contains "AC-64-8: step $n has no label Added" "$step" "Added"
  assert_not_contains "AC-64-8: step $n has no label Changed" "$step" "Changed"
done
assert_eq "AC-64-8: no fifth step" "0" "$(count_of how-part-1-step-5)"

finish
