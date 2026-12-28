#!/usr/bin/env bash
# AC-22 of spec-page: an arrow in a translation divides it into the condition and the response.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/page.sh"

new_page arrow
run_page --lang ja
translate "WHEN step 1 runs, the system SHALL show 1." "手順 1 を実行する → 1 → 2 の順に表示する"
translate "The system SHALL show the total in a size that is easy to read." "合計を表示する → 読みやすい大きさにする"
run_page --lang ja
assert_eq "AC-22: exit code" "0" "$page_code"
in_order "AC-22: the first arrow divides" "$(shown ac-1)" "手順 1 を実行する" "AC-1" "1 → 2 の順に表示する"
assert_not_contains "AC-22: the first arrow is not shown" "$(shown ac-1)" "実行する →"
in_order "AC-22: an AC without a condition" "$(shown ac-2)" "合計を表示する" "AC-2" "テストなし" "読みやすい大きさにする"
assert_not_contains "AC-22: nothing is undivided" "$page_out" "undivided:"

finish
