#!/usr/bin/env bash
# AC-10 of spec-page: HTML in a sentence, in a phrase of the sheet, and in an output is shown as text.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/page.sh"

new_page html
python3 - "$spec" <<'PY'
import sys
with open(sys.argv[1], encoding="utf-8") as f:
    s = f.read()
bad = '<img src=x onerror="alert(1)"> & </title><b>'
s = s.replace("# cart\n", f"# cart {bad}\n", 1)
s = s.replace("SHALL show 1.", f"SHALL show {bad}.")
s = s.replace("1 or more", "`<i>1</i>` or more")
with open(sys.argv[1], "w", encoding="utf-8") as f:
    f.write(s)
PY
write_task <<'JSON'
{
  "kind": "<b>kind</b>",
  "title": "<img src=y> title",
  "request": "<b>request</b>",
  "why": {"from": "<i>PRD</i>", "summary": ["<b>why</b>"], "details": [
    {"table": "<i>table</i>", "columns": ["<u>column</u>", "After"],
     "rows": [["<s>row</s>", {"text": "<script>alert(3)</script>", "not": "<em>not</em>", "note": "<a href=x>link</a>"}]],
     "note": "<q>note</q>"},
    {"output": "<h4>output</h4>", "now": "<svg onload=alert(4)>", "after": "[[<iframe>]] `<i>code</i>`"}
  ]},
  "how": {"path": ["<b>first</b>", "<b>second</b>"], "details": [
    {"steps": "<nav>steps</nav>", "items": [{"text": "<li>step</li>", "note": "<br>"}]}
  ]},
  "what": {"all": ["<b>condition</b>"]},
  "test": {"untested": ["<b>untested</b>"]}
}
JSON
run_page --lang ja
assert_eq "AC-10: exit code" "0" "$page_code"
assert_contains "AC-10: the AC" "$(shown full-ac-1)" '<img src=x onerror="alert(1)">'
assert_contains "AC-10: the code in a sentence" "$(shown full-bc-1)" "<i>1</i>"
translate "the total grows by the price." "<script>alert(2)</script>"
run_page --lang ja
assert_contains "AC-10: the translation" "$(shown full-bc-1)" "<script>alert(2)</script>"
all="$(shown)"
for part in "<b>kind</b>" "<img src=y> title" "<b>request</b>" "<i>PRD</i>" "<b>why</b>" "<b>first</b>" "<b>second</b>" "<b>condition</b>" "<b>untested</b>" \
  "<i>table</i>" "<u>column</u>" "<s>row</s>" "<script>alert(3)</script>" \
  "<em>not</em>" "<a href=x>link</a>" "<q>note</q>" "<h4>output</h4>" "<svg onload=alert(4)>" "<iframe>" "<i>code</i>" \
  "<nav>steps</nav>" "<li>step</li>" "<br>"; do
  assert_contains "AC-10: the sheet" "$all" "$part"
done
tags="$(python3 "$page_text" tags "$html_file" 2>&1)"
for tag in img script b i u s em a q h4 svg iframe nav br; do
  assert_eq "AC-10: no element $tag" "" "$(printf '%s\n' "$tags" | grep -x "$tag")"
done

finish
