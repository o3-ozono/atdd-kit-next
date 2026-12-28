#!/usr/bin/env bash
# AC-10 of spec-page: HTML in a sentence is shown as text.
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
s = s.replace("one currency", "one `<i>currency</i>`")
with open(sys.argv[1], "w", encoding="utf-8") as f:
    f.write(s)
PY
run_page --lang ja
assert_eq "AC-10: exit code" "0" "$page_code"
assert_contains "AC-10: the AC" "$(shown ac-1)" '<img src=x onerror="alert(1)">'
assert_contains "AC-10: the code in an assumption" "$(shown)" "<i>currency</i>"
translate "the total grows by the price." "<script>alert(2)</script>"
run_page --lang ja
assert_contains "AC-10: the translation" "$(shown bc-1)" "<script>alert(2)</script>"
tags="$(python3 "$page_text" tags "$html_file" 2>&1)"
for tag in img script b i; do
  assert_eq "AC-10: no element $tag" "" "$(printf '%s\n' "$tags" | grep -x "$tag")"
done

finish
