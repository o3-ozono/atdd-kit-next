#!/usr/bin/env bash
# AC-39 of spec-page: the page shows ACs and BCs whose IDs carry an issue number.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/page.sh"

new_page ids
add_id AC-12-1 3
add_id AC-12-2 4
printf '\n### BC-12-1 run step 5\n- Postcondition: step 5 is done.\n\nCheck: examples\nACs in range: AC-12-1, AC-1\nACs out of range: AC-12-2\n' >> "$spec"
write_task <<'JSON'
{
  "how": {"details": [
    {"table": "Steps of the cart", "columns": ["Step", "After"],
     "rows": [["Step 3", {"text": "Shows 3"}]]},
    {"steps": "How the cart runs", "items": [{"text": "Run step 4"}]}
  ]}
}
JSON
run_page
assert_eq "AC-39: exit code" "0" "$page_code"
assert_contains "AC-39: the AC with a number" "$(shown full-ac-12-1)" "AC-12-1"
assert_contains "AC-39: the sentence of the AC" "$(shown full-ac-12-1)" "show 3"
assert_contains "AC-39: the BC with a number" "$(shown full-bc-12-1)" "BC-12-1"
assert_contains "AC-39: another AC with a number" "$(shown full-ac-12-2)" "AC-12-2"
assert_not_contains "AC-39: the lines are not a text of the page" "$(shown)" "ACs in range:"

# A spec file whose ACs all have an issue number has an AC.
new_cart only
mkdir -p .atdd-kit
printf 'spec_language: en\n' > .atdd-kit/config.yml
add_id AC-7-1 1
run_page
assert_eq "AC-39: only IDs with a number: exit code" "0" "$page_code"
assert_contains "AC-39: only IDs with a number: the AC" "$(shown full-ac-7-1)" "AC-7-1"

finish
