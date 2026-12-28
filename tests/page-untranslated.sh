#!/usr/bin/env bash
# AC-7 of spec-page: a sentence without a translation of its current text stays in the original.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/page.sh"

new_page stale
run_page --lang ja
assert_contains "AC-7: the original on the page" "$(shown ac-1)" "WHEN step 1 runs, the system SHALL show 1."
assert_contains "AC-7: the list" "$page_out" "untranslated: WHEN step 1 runs, the system SHALL show 1."
assert_contains "AC-7: the list has the steps" "$page_out" "untranslated: Open the cart on a phone and read the total."
assert_eq "AC-7: the entry" "[]" "$(entry "WHEN step 1 runs, the system SHALL show 1.")"

translate "WHEN step 1 runs, the system SHALL show 1." "手順 1 を実行すると 1 を表示する。"
sed 's/SHALL show 1\./SHALL show 1 twice./' "$spec" > spec.new && mv spec.new "$spec"
run_page --lang ja
assert_contains "AC-7: the changed sentence" "$(shown ac-1)" "SHALL show 1 twice."
assert_not_contains "AC-7: the old translation" "$(shown)" "手順 1 を実行すると"
assert_contains "AC-7: the changed sentence is listed" "$page_out" "untranslated: WHEN step 1 runs, the system SHALL show 1 twice."
assert_eq "AC-7: the new entry" "[]" "$(entry "WHEN step 1 runs, the system SHALL show 1 twice.")"
assert_eq "AC-7: the old entry stays" "[手順 1 を実行すると 1 を表示する。]" "$(entry "WHEN step 1 runs, the system SHALL show 1.")"

run_page --lang en
assert_not_contains "AC-7: the same language" "$page_out" "untranslated"

finish
