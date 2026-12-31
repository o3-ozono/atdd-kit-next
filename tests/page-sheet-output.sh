#!/usr/bin/env bash
# AC-64-6 and AC-64-7 of spec-page: an output of the sheet is shown as the command prints it, now and after the task, with its marked parts.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/page.sh"

new_page output
write_task <<'JSON'
{
  "how": {"details": [
    {"output": "What `cart 1` prints", "now": "$ cart 1\nerror: no step",
     "after": "$ cart 1\n[[1]] item in [[the cart]]"},
    {"output": "What the total prints", "after": "total: 0"}
  ]}
}
JSON
run_page
assert_eq "AC-64-6: exit code" "0" "$page_code"
part="$(shown how-part-1)"
in_order "AC-64-6: the title, now, and after" "$part" "What" "prints" "Before the change" "\$ cart 1" "error: no step" "After the change" "\$ cart 1" "item in"
lines="$(tr '\n' '~' < "$html_file")"
assert_contains "AC-64-6: the line break of now" "$lines" "cart 1~error: no step"
assert_contains "AC-64-6: the line break of after" "$lines" "cart 1~"
other="$(shown how-part-2)"
in_order "AC-64-6: an output with after only" "$other" "What the total prints" "After the change" "total: 0"
assert_not_contains "AC-64-6: no label without a text of now" "$other" "Before the change"

assert_contains "AC-64-7: the marked parts stay in the text" "$part" "1 item in the cart"
assert_not_contains "AC-64-7: no opening sign" "$part" "[["
assert_not_contains "AC-64-7: no closing sign" "$part" "]]"
assert_eq "AC-64-7: two marked parts" "2" "$(python3 "$page_text" tags "$html_file" | grep -cx mark)"

finish
