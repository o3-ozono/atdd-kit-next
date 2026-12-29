#!/usr/bin/env bash
# AC-64-16 of spec-page: a sheet with more than 5 parts is refused, and the page stays.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/page.sh"

# sheet_with <n>: write a sheet with n parts.
sheet_with() {
  python3 - "$sheet_file" "$1" <<'PY'
import json, os, sys
os.makedirs(os.path.dirname(sys.argv[1]), exist_ok=True)
parts = [{"steps": f"Point {n}", "items": [f"Step of point {n}"]} for n in range(1, int(sys.argv[2]) + 1)]
with open(sys.argv[1], "w", encoding="utf-8") as f:
    json.dump({"title": "The cart runs", "parts": parts}, f)
PY
}

new_page many
sheet_with 5
run_page
assert_eq "AC-64-16: 5 parts: exit code" "0" "$page_code"
assert_contains "AC-64-16: 5 parts: the fifth part" "$(shown part-5)" "Point 5"
built="$html_file"
cp "$built" page.before

sheet_with 6
run_page
if [ "$page_code" -ne 0 ]; then pass; else fail "AC-64-16: 6 parts: exit code 0"; fi
assert_eq "AC-64-16: 6 parts: one line" "1" "$(printf '%s\n' "$page_out" | wc -l | tr -d ' ')"
assert_contains "AC-64-16: 6 parts: the line" "$page_out" "page.py: "
assert_contains "AC-64-16: 6 parts: the number of parts" "$page_out" "6 parts"
assert_contains "AC-64-16: 6 parts: the limit" "$page_out" "more than 5 parts"
if cmp -s page.before "$built"; then pass; else fail "AC-64-16: 6 parts: the page changed"; fi

sheet_with 12
run_page
if [ "$page_code" -ne 0 ]; then pass; else fail "AC-64-16: 12 parts: exit code 0"; fi
assert_contains "AC-64-16: 12 parts: the number of parts" "$page_out" "12 parts"
if cmp -s page.before "$built"; then pass; else fail "AC-64-16: 12 parts: the page changed"; fi

finish
