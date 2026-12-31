#!/usr/bin/env bash
# AC-64-9 of spec-page: the full text of each AC and BC of the task stands in one folded part at the end of the section what, or below the heading of the page without a sheet.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/page.sh"

new_page folded
write_task <<'JSON'
{"what": {"all": ["Shows the number"], "details": [{"table": "Steps of the cart", "columns": ["Step", "After"], "rows": [["Step 1", "Shows 1"]]}]}}
JSON
run_page
assert_eq "AC-64-9: exit code" "0" "$page_code"
full="$(shown full)"
assert_contains "AC-64-9: the full text of an AC" "$full" "WHEN step 1 runs, the system SHALL show 1."
assert_contains "AC-64-9: the full text of an AC without a test" "$full" "The system SHALL show the total in a size that is easy to read."
assert_contains "AC-64-9: the full text of a BC" "$full" "the total grows by the price."
for id in ac-1 ac-2 bc-1; do
  assert_eq "AC-64-9: $id is folded" "yes" "$(folded "full-$id")"
done
in_order "AC-64-9: at the end of the section what" "$(shown what)" "Every step tells its number." "Shows the number" "Steps of the cart" "WHEN step 1 runs"
in_order "AC-64-9: above the section test" "$(shown)" "WHEN step 1 runs" "How it is tested"
case "$(shown what)" in
  *"$full") pass ;;
  *) fail "AC-64-9: the section what goes on below the full text" ;;
esac
assert_eq "AC-64-9: one folded part" "1" "$(count_of full)"
assert_eq "AC-64-9: one line for one built page" "" "$(printf '%s\n' "$page_out" | grep -v '^Page: \|^Text: ')"

# A task without a sheet file has the same folded part.
rm "$sheet_file"
run_page
assert_eq "AC-64-9: exit code without a sheet file" "0" "$page_code"
for id in ac-1 ac-2 bc-1; do
  assert_eq "AC-64-9: $id is folded without a sheet file" "yes" "$(folded "full-$id")"
done
in_order "AC-64-9: below the heading that names the feature" "$(shown)" "ACs and BCs of cart" "WHEN step 1 runs"

# An AC that stood before the task is not of the task, so the part does not hold it.
second_task
run_page
full="$(shown full)"
assert_contains "AC-64-9: a changed AC" "$full" "WHEN step 1 ends"
assert_eq "AC-64-9: an added AC" "yes" "$(folded full-ac-3)"
assert_eq "AC-64-9: an AC that stood" "0" "$(count_of full-ac-4)"
assert_eq "AC-64-9: a BC that stood" "0" "$(count_of full-bc-1)"

finish
