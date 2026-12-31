#!/usr/bin/env bash
# AC-64-18 of specs/spec-page/spec.md: the IDs of the ACs and the BCs stand in the full text part only.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/page.sh"

# ids_outside: the IDs on the page that do not stand in the full text part.
ids_outside() {
  { shown | grep -oE '[AB]C-[0-9]+' | sort; } > all.ids
  { shown full | grep -oE '[AB]C-[0-9]+' | sort; } > full.ids
  comm -23 all.ids full.ids
}

new_page ids
write_task <<'JSON'
{"what": {"all": ["Shows the number"], "details": [{"steps": "Order", "items": ["Run step 1"]}]}}
JSON
run_page
assert_eq "AC-64-18: exit code" "0" "$page_code"
assert_eq "AC-64-18: no ID outside the full text part" "" "$(ids_outside)"
assert_not_contains "AC-64-18: no ID in the open text" "$(shown_open)" "AC-"
for id in AC-1 AC-2 BC-1; do
  assert_contains "AC-64-18: $id in the full text part" "$(shown full)" "$id"
done

# The IDs of removed ACs also stand in the full text part only.
second_task
python3 - "$spec" <<'PY'
import re, sys
with open(sys.argv[1], encoding="utf-8") as f:
    s = f.read()
s = re.sub(r"\n### AC-4\n.*?(?=\n### |\Z)", "", s, flags=re.S)
with open(sys.argv[1], "w", encoding="utf-8") as f:
    f.write(s)
PY
run_page
assert_eq "AC-64-18: exit code with a removed AC" "0" "$page_code"
assert_contains "AC-64-18: a removed ID in the full text part" "$(shown full)" "AC-4"
assert_eq "AC-64-18: no ID outside the full text part with a removed AC" "" "$(ids_outside)"

finish
