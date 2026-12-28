#!/usr/bin/env bash
# AC-23 of spec-page: a translation without an arrow stays in one part, and page.py says so.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/page.sh"

new_page whole
run_page --lang ja
assert_not_contains "AC-23: an original is not undivided" "$page_out" "undivided:"
translate "WHEN step 1 runs, the system SHALL show 1." "手順 1 を実行すると 1 を表示する。"
translate "The system SHALL show the total in a size that is easy to read." "合計を読みやすい大きさで表示する。"
run_page --lang ja
assert_eq "AC-23: exit code" "0" "$page_code"
assert_contains "AC-23: the whole translation" "$(shown ac-1)" "手順 1 を実行すると 1 を表示する。"
assert_contains "AC-23: the line" "$page_out" "undivided: WHEN step 1 runs, the system SHALL show 1."
assert_eq "AC-23: an AC without a condition gives no line" "1" "$(printf '%s\n' "$page_out" | grep -c '^undivided:')"
assert_not_contains "AC-23: no wrong condition" "$(shown ac-1)" "どの場面でも"

finish
