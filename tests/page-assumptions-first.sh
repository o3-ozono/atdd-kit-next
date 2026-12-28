#!/usr/bin/env bash
# AC-33 of spec-page: the assumptions come before the rows of the ACs and the BCs.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/page.sh"

new_page above
run_page
assert_eq "AC-33: exit code" "0" "$page_code"
assert_contains "AC-33: the assumption" "$(shown assumptions)" "Prices are in one currency."
first_row="$(grep -bo 'id="[ab]c-[0-9]*"' "$html_file" | head -n 1 | cut -d: -f1)"
at="$(grep -bo 'id="assumptions"' "$html_file" | head -n 1 | cut -d: -f1)"
if [ "${at:-999999999}" -lt "${first_row:-0}" ]; then pass; else fail "AC-33: the assumptions are not above the rows"; fi

finish
