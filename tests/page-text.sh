#!/usr/bin/env bash
# AC-11 of spec-page: the text of the page is written to a file for a writing check.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/page.sh"

new_page text
reset_records
write_task <<'JSON'
{
  "title": "The cart shows the result of step 1",
  "why": {"summary": ["Nobody sees the result."]},
  "how": {"details": [
    {"table": "Steps of the cart", "columns": ["Step", "After"],
     "rows": [["Step 1", {"text": "Shows the number 1"}]]},
    {"output": "What the cart prints", "now": "old output line", "after": "new output line"}
  ]}
}
JSON
run_page --lang ja
translate "WHEN step 1 runs, the system SHALL show 1." "手順 1 を実行すると <1> を表示する。"
run_page --lang ja
assert_eq "AC-11: exit code" "0" "$page_code"
assert_file "AC-11: the text" "$text_file"
text="$(cat "$text_file" 2>/dev/null)"
assert_contains "AC-11: the translation" "$text" "手順 1 を実行すると <1> を表示する。"
assert_contains "AC-11: a sentence without a translation" "$text" "the total grows by the price."
assert_contains "AC-11: a label" "$text" "テストなし"
assert_contains "AC-11: the title of the sheet" "$text" "The cart shows the result of step 1"
assert_contains "AC-11: a sentence of a summary" "$text" "Nobody sees the result."
assert_contains "AC-11: a cell of the sheet" "$text" "Shows the number 1"
assert_contains "AC-11: the title of an output" "$text" "What the cart prints"
assert_not_contains "AC-11: no original of a translation" "$text" "WHEN step 1 runs"
assert_not_contains "AC-11: no text of now of an output" "$text" "old output line"
assert_not_contains "AC-11: no text of after of an output" "$text" "new output line"
assert_not_contains "AC-11: no markup" "$text" "</"
assert_not_contains "AC-11: no style" "$text" "font-size"
assert_contains "AC-11: the page has the original" "$(shown)" "WHEN step 1 runs"
assert_contains "AC-11: the page has the output" "$(shown)" "new output line"

finish
