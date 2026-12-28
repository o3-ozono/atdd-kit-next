#!/usr/bin/env bash
# AC-9 of spec-page: the page loads nothing from the network.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/page.sh"

new_page offline
add_ac 3
sed 's#show 3#show https://example.com/a.png and [a link](https://example.com)#' "$spec" > spec.new && mv spec.new "$spec"
reset_records
run_page
assert_contains "AC-9: the address is text" "$(shown ac-3)" "https://example.com/a.png"
assert_eq "AC-9: exit code" "0" "$page_code"
assert_eq "AC-9: nothing is loaded" "" "$(python3 "$page_text" loads "$html_file" 2>&1)"

finish
