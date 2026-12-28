#!/usr/bin/env bash
# AC-32 of spec-page: the top of the page says what the reader decides with it.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/page.sh"

new_page purpose
run_page
assert_eq "AC-32: exit code" "0" "$page_code"
assert_eq "AC-32: one element" "1" "$(python3 "$page_text" count "$html_file" purpose 2>&1)"
assert_contains "AC-32: compare with the request" "$(shown purpose)" "request"
assert_contains "AC-32: point out what differs" "$(shown purpose)" "differ"
first_row="$(grep -bo 'id="[ab]c-[0-9]*"' "$html_file" | head -n 1 | cut -d: -f1)"
at="$(grep -bo 'id="purpose"' "$html_file" | head -n 1 | cut -d: -f1)"
if [ "${at:-999999999}" -lt "${first_row:-0}" ]; then pass; else fail "AC-32: the sentence is not above the rows"; fi

finish
