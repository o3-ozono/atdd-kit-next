#!/usr/bin/env bash
# AC-9 of spec-page: the page loads nothing from the network.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/page.sh"

new_page offline
add_ac 3
sed 's#show 3#show https://example.com/a.png and [a link](https://example.com)#' "$spec" > spec.new && mv spec.new "$spec"
reset_records
# The sheet also holds addresses, in a phrase and in an output.
write_task <<'JSON'
{
  "title": "The cart shows https://example.com/b.png",
  "why": {"summary": ["It reads https://example.com/f.png."]},
  "how": {"details": [
    {"table": "Steps of the cart", "columns": ["Step", "After"],
     "rows": [["Step 3", {"text": "Shows <img src=\"https://example.com/c.png\">"}]]},
    {"output": "What the cart prints", "after": "<img src=\"https://example.com/d.png\"> url(https://example.com/e.png)"}
  ]}
}
JSON
run_page
assert_contains "AC-9: the address is text" "$(shown full-ac-3)" "https://example.com/a.png"
assert_contains "AC-9: the address in the sheet is text" "$(shown how-part-1)" "https://example.com/c.png"
assert_contains "AC-9: the address in an output is text" "$(shown how-part-2)" "https://example.com/d.png"
assert_eq "AC-9: exit code" "0" "$page_code"
assert_eq "AC-9: nothing is loaded" "" "$(python3 "$page_text" loads "$html_file" 2>&1)"

finish
