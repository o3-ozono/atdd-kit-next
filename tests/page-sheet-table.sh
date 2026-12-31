#!/usr/bin/env bash
# AC-64-3, AC-64-4, and AC-64-5 of spec-page: a table of the sheet is shown with its rows, its cells, and the IDs that the cells name.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/page.sh"

new_page table
write_task <<'JSON'
{
  "how": {"details": [
    {
      "table": "Steps of the cart",
      "columns": ["Step", "Now", "After"],
      "rows": [
        ["Step 0", "Shows 0", {"same": true}],
        ["Step 1", "Shows nothing", {"text": "Shows 1"}],
        ["Step 2", {"text": "Shows 2", "same": true},
         {"text": "Shows the total", "not": "show 2", "note": "In a large size"}]
      ],
      "note": "Step 0 is the start."
    },
    {
      "table": "Totals",
      "columns": ["Case", "After"],
      "rows": [["Empty cart", "Shows the number 0"]]
    }
  ]}
}
JSON
run_page
assert_eq "AC-64-3: exit code" "0" "$page_code"
part="$(shown how-part-1)"
in_order "AC-64-3: the title and the columns" "$part" "Steps of the cart" "Step" "Now" "After"
in_order "AC-64-3: the rows in the order of the sheet" "$part" "Step 0" "Step 1" "Step 2" "Step 0 is the start."
in_order "AC-64-3: the cells of row 1" "$(shown how-part-1-row-1)" "Step 0" "Shows 0"
in_order "AC-64-3: the cells of row 2" "$(shown how-part-1-row-2)" "Step 1" "Shows nothing" "Shows 1"
row="$(shown how-part-1-row-3)"
in_order "AC-64-3: the cells of row 3" "$row" "Step 2" "Shows 2" "Shows the total"
assert_contains "AC-64-3: the note of a cell" "$row" "In a large size"
assert_eq "AC-64-3: no fourth row" "0" "$(count_of how-part-1-row-4)"
in_order "AC-64-3: the second table" "$(shown how-part-2)" "Totals" "Case" "After" "Empty cart" "Shows the number 0"
in_order "AC-64-3: the tables in the order of the sheet" "$(shown)" "Steps of the cart" "Totals"

assert_contains "AC-64-4: a cell that is marked as unchanged" "$(shown how-part-1-row-1)" "Unchanged"
assert_contains "AC-64-4: such a cell with a text" "$row" "Unchanged"
assert_not_contains "AC-64-4: a row without such a cell" "$(shown how-part-1-row-2)" "Unchanged"

in_order "AC-64-5: the sign and the phrase stand before the text" "$row" "✕" "show 2" "Shows the total"
assert_not_contains "AC-64-5: a row without such a phrase" "$(shown how-part-1-row-2)" "✕"

finish
