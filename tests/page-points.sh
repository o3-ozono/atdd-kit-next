#!/usr/bin/env bash
# AC-64-17 and AC-64-18 of spec-page: each part of the sheet stands under the label "Point to check" with its number, and the IDs stand in the folded part only.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/page.sh"

# open_text: the text of the page without its folded part.
open_text() {
  python3 - "$html_file" <<'PY' > open.html
import re, sys
with open(sys.argv[1], encoding="utf-8") as f:
    print(re.sub(r'<details id="full">.*?</details>', "", f.read(), flags=re.S))
PY
  python3 "$page_text" text open.html
}

new_page points
write_sheet <<'JSON'
{
  "kind": "New feature #7",
  "title": "The cart runs its steps",
  "parts": [
    {"table": "The cart shows the number of the step", "columns": ["Step", "After"], "rows": [["Step 1", "Shows 1"]]},
    {"output": "The cart prints the total", "after": "total: 0"},
    {"steps": "The cart closes after the last step", "items": ["Run step 1", "Close the cart"]}
  ]
}
JSON
run_page
assert_eq "AC-64-17: exit code" "0" "$page_code"
points="$(shown points)"
in_order "AC-64-17: the labels with the numbers, and the titles" "$points" \
  "Point to check 1" "The cart shows the number of the step" \
  "Point to check 2" "The cart prints the total" \
  "Point to check 3" "The cart closes after the last step"
for n in 1 2 3; do
  assert_contains "AC-64-17: the label stands in part $n" "$(shown "part-$n")" "Point to check $n"
done
assert_eq "AC-64-17: one label for each part" "3" "$(printf '%s\n' "$points" | grep -o 'Point to check' | wc -l | tr -d ' ')"
assert_not_contains "AC-64-17: no label above all the parts" "$(shown)" "Points to check"
assert_eq "AC-64-17: the number of part 1" "1" "$(shown part-1-number)"
assert_eq "AC-64-17: the number of part 3" "3" "$(shown part-3-number)"
assert_eq "AC-64-17: no fourth part" "0" "$(count_of part-4)"
in_order "AC-64-17: below the title, above the full text" "$(shown)" "The cart runs its steps" "Point to check 1" "WHEN step 1 runs"

# A page in Japanese shows the Japanese label.
run_page --lang ja
assert_eq "AC-64-17: exit code in Japanese" "0" "$page_code"
in_order "AC-64-17: the Japanese labels" "$(shown points)" "確認ポイント 1" "The cart shows the number of the step" "確認ポイント 2" "確認ポイント 3"
run_page

visible="$(open_text)"
assert_contains "AC-64-18: the text outside the folded part" "$visible" "The cart shows the number of the step"
assert_eq "AC-64-18: no ID outside the folded part" "" "$(printf '%s\n' "$visible" | grep -oE '[AB]C-[0-9]+' | head -n 3)"
for id in AC-1 AC-2 BC-1; do
  assert_contains "AC-64-18: $id in the folded part" "$(shown full)" "$id"
done

# The IDs of removed ACs and BCs also stand in the folded part only.
second_task
python3 - "$spec" <<'PY'
import re, sys
with open(sys.argv[1], encoding="utf-8") as f:
    s = f.read()
s = re.sub(r"\n### AC-4\n.*?(?=\n### |\Z)", "", s, flags=re.S)
with open(sys.argv[1], "w", encoding="utf-8") as f:
    f.write(s)
PY
run_page
assert_eq "AC-64-18: exit code with a removed AC" "0" "$page_code"
assert_contains "AC-64-18: a removed ID in the folded part" "$(shown full)" "AC-4"
assert_eq "AC-64-18: no ID outside the folded part with a removed AC" "" "$(open_text | grep -oE '[AB]C-[0-9]+' | head -n 3)"

# A sheet without parts has no label.
write_sheet <<'JSON'
{"title": "The cart runs its steps", "parts": []}
JSON
run_page
assert_eq "AC-64-17: no label without parts" "0" "$(count_of points)"
assert_not_contains "AC-64-17: no label in the text without parts" "$(shown)" "Point to check"

finish
