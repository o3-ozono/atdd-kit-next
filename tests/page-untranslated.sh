#!/usr/bin/env bash
# AC-7 of spec-page: a sentence without a translation of its current text stays in the original.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/page.sh"

new_page stale
run_page --lang ja
assert_contains "AC-7: the original on the page" "$(shown full-ac-1)" "WHEN step 1 runs, the system SHALL show 1."
assert_contains "AC-7: the list" "$page_out" "untranslated: WHEN step 1 runs, the system SHALL show 1."
assert_contains "AC-7: the list has the steps" "$page_out" "untranslated: Open the cart on a phone and read the total."
assert_eq "AC-7: the entry" "[]" "$(entry "WHEN step 1 runs, the system SHALL show 1.")"

translate "WHEN step 1 runs, the system SHALL show 1." "手順 1 を実行すると 1 を表示する。"
sed 's/SHALL show 1\./SHALL show 1 twice./' "$spec" > spec.new && mv spec.new "$spec"
run_page --lang ja
assert_contains "AC-7: the changed sentence" "$(shown full-ac-1)" "SHALL show 1 twice."
assert_not_contains "AC-7: the old translation" "$(shown)" "手順 1 を実行すると"
assert_contains "AC-7: the changed sentence is listed" "$page_out" "untranslated: WHEN step 1 runs, the system SHALL show 1 twice."
assert_eq "AC-7: the new entry" "[]" "$(entry "WHEN step 1 runs, the system SHALL show 1 twice.")"
assert_eq "AC-7: the old entry stays" "[手順 1 を実行すると 1 を表示する。]" "$(entry "WHEN step 1 runs, the system SHALL show 1.")"

run_page --lang en
assert_not_contains "AC-7: the same language" "$page_out" "untranslated"

# Only the sentences of the ACs and the BCs of the task need a translation.
new_page earlier
second_task
run_page --lang ja
assert_contains "AC-7: a changed AC is listed" "$page_out" "untranslated: WHEN step 1 ends, the system SHALL show 1."
assert_contains "AC-7: an added AC is listed" "$page_out" "untranslated: WHEN step 3 runs, the system SHALL show 3."
assert_not_contains "AC-7: an AC that stood is not listed" "$page_out" "untranslated: WHEN step 4 runs"
assert_not_contains "AC-7: a BC that stood is not listed" "$page_out" "untranslated: the total grows by the price."
assert_not_contains "AC-7: an assumption is not listed" "$page_out" "untranslated: Prices are in one currency."
assert_not_contains "AC-7: the description is not listed" "$page_out" "untranslated: The cart holds the items of one user."
assert_eq "AC-7: no entry for an AC that stood" "none" "$(entry "WHEN step 4 runs, the system SHALL show 4.")"

finish
