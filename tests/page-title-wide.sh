#!/usr/bin/env bash
# AC-67-4 of specs/spec-page/spec.md: the title of a part that is wider than 60
# columns is reported. A full-width character counts as 2 columns.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/page.sh"

# times <text> <n>: the text n times.
times() { python3 -c 'import sys; print(sys.argv[1] * int(sys.argv[2]))' "$1" "$2"; }

new_page title-wide
python3 - "$sheet_file" <<'PY'
import json, os, sys
os.makedirs(os.path.dirname(sys.argv[1]), exist_ok=True)
sheet = {
    "kind": "New feature #7",
    "title": "見" * 31,
    "request": "Run the steps.",
    "why": {"from": "Issue #7", "summary": ["ろ" * 31], "details": [
        {"table": "a" * 61, "columns": ["Step", "After"], "rows": [["Step 1", "あ" * 31]]},
        {"output": "b" * 60, "after": "total: 0"},
    ]},
    "how": {"from": "Issue #7", "summary": ["One loop."], "details": [
        {"steps": "か" * 31, "items": ["Run step 1"]},
        {"steps": "き" * 30, "items": ["Run step 2"]},
    ]},
    "what": {"summary": ["It runs."], "details": [
        {"table": "く" * 29 + "`c`", "columns": ["Step", "After"], "rows": [["Step 3", "Shows 3"]]},
    ]},
    "test": {"summary": ["A command runs it."], "untested": []},
}
with open(sys.argv[1], "w", encoding="utf-8") as f:
    json.dump(sheet, f, ensure_ascii=False)
PY
run_page
assert_eq "AC-67-4: exit code" "0" "$page_code"
long_lines="$(printf '%s\n' "$page_out" | grep '^long: ')"
assert_contains "AC-67-4: a title of 61 letters" "$long_lines" "long: $(times a 61)"
assert_contains "AC-67-4: a title of 31 full-width characters" "$long_lines" "long: $(times か 31)"
assert_contains "AC-67-4: a title of 29 full-width characters and 3 others" "$long_lines" "long: $(times く 29)\`c\`"
assert_eq "AC-67-4: one line for each wide title" "3" "$(printf '%s\n' "$long_lines" | grep -c .)"
assert_not_contains "AC-67-4: a title of 60 letters" "$long_lines" "bbb"
assert_not_contains "AC-67-4: a title of 30 full-width characters" "$long_lines" "ききき"
assert_not_contains "AC-67-4: the text of a cell is not a title of a part" "$long_lines" "あああ"
assert_not_contains "AC-67-4: the title of the sheet is not a title of a part" "$long_lines" "見見見"
assert_not_contains "AC-67-4: a sentence of a summary is not a title of a part" "$long_lines" "ろろろ"
assert_contains "AC-67-4: the page still shows a wide title" "$(shown how-part-1)" "$(times か 31)"

finish
