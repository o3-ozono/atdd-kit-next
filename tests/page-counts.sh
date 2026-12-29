#!/usr/bin/env bash
# AC-64-1 and AC-64-11 of spec-page: the top of the page counts the ACs and the BCs that the task added, changed, and removed, and the page names the removed ones.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/page.sh"

# Nothing stood before the task: AC-1, AC-2, and BC-1 are added.
new_page counts
run_page
assert_eq "AC-64-1: exit code" "0" "$page_code"
assert_eq "AC-64-1: added, when nothing stood" "Added 3" "$(shown count-added)"
assert_eq "AC-64-1: changed, when nothing stood" "Changed 0" "$(shown count-changed)"
assert_eq "AC-64-1: removed, when nothing stood" "Removed 0" "$(shown count-removed)"
assert_eq "AC-64-1: unchanged, when nothing stood" "Unchanged 0" "$(shown count-unchanged)"

# The second task changes AC-1 and adds AC-3. AC-2, AC-4, and BC-1 stand.
second_task
run_page
assert_eq "AC-64-1: added" "Added 1" "$(shown count-added)"
assert_eq "AC-64-1: changed" "Changed 1" "$(shown count-changed)"
assert_eq "AC-64-1: removed" "Removed 0" "$(shown count-removed)"
assert_eq "AC-64-1: unchanged" "Unchanged 3" "$(shown count-unchanged)"
in_order "AC-64-1: the counts stand in the folded part" "$(shown full)" "Added 1" "Changed 1" "Removed 0" "Unchanged 3"
assert_eq "AC-64-1: the counts are folded" "yes" "$(folded counts)"
assert_not_contains "AC-64-1: no count at the top" "$(shown top)" "Added"
assert_eq "AC-64-11: no list while nothing is removed" "0" "$(count_of removed)"

# The task also removes AC-4 and BC-1.
python3 - "$spec" <<'PY'
import re, sys
with open(sys.argv[1], encoding="utf-8") as f:
    s = f.read()
for heading in ("### AC-4\n", "### BC-1 "):
    s = re.sub(r"\n" + re.escape(heading) + r".*?(?=\n### |\Z)", "", s, flags=re.S)
with open(sys.argv[1], "w", encoding="utf-8") as f:
    f.write(s)
PY
run_page
assert_eq "AC-64-1: exit code with removed ones" "0" "$page_code"
assert_eq "AC-64-1: added, with removed ones" "Added 1" "$(shown count-added)"
assert_eq "AC-64-1: changed, with removed ones" "Changed 1" "$(shown count-changed)"
assert_eq "AC-64-1: removed, with removed ones" "Removed 2" "$(shown count-removed)"
assert_eq "AC-64-1: unchanged, with removed ones" "Unchanged 1" "$(shown count-unchanged)"
removed="$(shown removed)"
assert_contains "AC-64-11: the label" "$removed" "Removed"
assert_contains "AC-64-11: a removed AC" "$removed" "AC-4"
assert_contains "AC-64-11: a removed BC" "$removed" "BC-1"
assert_not_contains "AC-64-11: an AC that stands" "$removed" "AC-2"
assert_not_contains "AC-64-11: an AC of the task" "$removed" "AC-3"
assert_eq "AC-64-11: in the folded part" "yes" "$(folded removed)"

finish
