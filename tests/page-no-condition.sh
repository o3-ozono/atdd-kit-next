#!/usr/bin/env bash
# AC-24 of spec-page: an AC without a condition holds in every situation.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/page.sh"

new_page always
run_page
in_order "AC-24: the original" "$(shown ac-2)" "In every situation" "AC-2" "The system SHALL show the total"
assert_not_contains "AC-24: an AC with a condition" "$(shown ac-1)" "In every situation"
run_page --lang ja
translate "The system SHALL show the total in a size that is easy to read." "合計を読みやすい大きさで表示する。"
run_page --lang ja
assert_eq "AC-24: exit code" "0" "$page_code"
in_order "AC-24: the translation" "$(shown ac-2)" "どの場面でも" "AC-2" "合計を読みやすい大きさで表示する。"

finish
