#!/usr/bin/env bash
# AC-111-8 of specs/spec-page/spec.md: a page whose open text is wider than 1,200
# columns is written and reported. A full-width character counts as 2 columns,
# and spaces and line breaks count as none.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/page.sh"

# open_width: the width of the open text of the page in columns.
open_width() {
  shown_open | python3 -c '
import sys, unicodedata
text = "".join(sys.stdin.read().split())
print(sum(2 if unicodedata.east_asian_width(c) in "WF" else 1 for c in text))'
}

# with_request <letter> <n>: build the page of a sheet whose request is a letter
# n times. The details hold a long text that is not open.
with_request() {
  python3 -c '
import json, sys
part = {"output": "Printed", "after": "z" * 3000}
print(json.dumps({"request": sys.argv[1] * int(sys.argv[2]) + " x", "how": {"details": [part]}}))
' "$1" "$2" | write_task
  run_page
}

new_page long-page
with_request a 10
assert_eq "AC-111-8: exit code of a short page" "0" "$page_code"
assert_not_contains "AC-111-8: a short page is not reported" "$page_out" "long page:"
rest=$(($(open_width) - 10))
if [ "$rest" -gt 0 ] && [ "$rest" -lt 1000 ]; then pass; else fail "AC-111-8: the text around the request has $rest columns"; fi

with_request a $((1200 - rest))
assert_eq "AC-111-8: a page of 1,200 columns" "1200" "$(open_width)"
assert_not_contains "AC-111-8: 1,200 columns are not reported" "$page_out" "long page:"

with_request a $((1201 - rest))
assert_eq "AC-111-8: exit code of a long page" "0" "$page_code"
assert_eq "AC-111-8: the line for 1,201 columns" "long page: 1201" "$(printf '%s\n' "$page_out" | grep -o 'long page: [0-9]*')"
assert_contains "AC-111-8: the long page is written" "$(shown request)" "aaaaaaaaaa"

with_request あ $(((1202 - rest) / 2))
width="$(open_width)"
if [ "$width" -gt 1200 ]; then pass; else fail "AC-111-8: the page with full-width characters has $width columns"; fi
assert_eq "AC-111-8: a full-width character counts as 2 columns" "long page: $width" "$(printf '%s\n' "$page_out" | grep -o 'long page: [0-9]*')"

finish
