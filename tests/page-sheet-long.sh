#!/usr/bin/env bash
# AC-64-12 of spec-page: a phrase of the sheet that is longer than 80 characters is reported.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/page.sh"

new_page long
python3 - "$sheet_file" <<'PY'
import json, os, sys
os.makedirs(os.path.dirname(sys.argv[1]), exist_ok=True)
sheet = {
    "kind": "k" * 81,
    "title": "t" * 81,
    "request": "q" * 81,
    "why": {"from": "f" * 81, "summary": ["m" * 81, "l" * 80]},
    "test": {"summary": ["The cart starts."], "untested": ["d" * 81]},
    "what": {"summary": ["The cart runs."], "all": ["e" * 81], "details": [
        {"table": "T" * 81, "columns": ["c" * 81, "After"],
         "rows": [["r" * 80, {"text": "x" * 81, "not": "n" * 81, "note": "o" * 81}],
                  ["あ" * 81, "い" * 80]],
         "note": "p" * 81},
        {"output": "O" * 81, "now": "z" * 200, "after": "w" * 200},
    ]},
    "how": {"from": "Issue #7", "summary": ["One loop."], "path": ["h" * 81, "Cart"], "details": [
        {"steps": "S" * 81, "items": ["s" * 81, {"text": "u" * 80, "note": "v" * 81}]},
    ]},
}
with open(sys.argv[1], "w", encoding="utf-8") as f:
    json.dump(sheet, f, ensure_ascii=False)
PY
run_page
assert_eq "AC-64-12: exit code" "0" "$page_code"
for c in k t q f m d e h T c x n o あ p O S s v; do
  phrase="$(python3 -c 'import sys; print(sys.argv[1] * 81)' "$c")"
  assert_contains "AC-64-12: a phrase of 81 characters ($c)" "$page_out" "long: $phrase"
done
long_lines="$(printf '%s\n' "$page_out" | grep '^long: ')"
assert_eq "AC-64-12: one line for each long phrase" "19" "$(printf '%s\n' "$long_lines" | wc -l | tr -d ' ')"
for c in r い u l; do
  assert_not_contains "AC-64-12: a phrase of 80 characters ($c)" "$long_lines" "$c$c$c"
done
assert_not_contains "AC-64-12: the text of now of an output" "$long_lines" "zzz"
assert_not_contains "AC-64-12: the text of after of an output" "$long_lines" "www"
assert_contains "AC-64-12: the page still shows a long phrase" "$(shown what-part-1)" "$(python3 -c 'print("x" * 81)')"

finish
