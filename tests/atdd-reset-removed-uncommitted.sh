#!/usr/bin/env bash
# AC-69-1 of specs/completion-check/spec.md, for an AC that was never committed: a task records it, the next task removes it, and the task after that one does not count it as removed.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/page.sh"

# The last commit holds AC-1, AC-2, and BC-1. No task after it is committed.
new_page removed-uncommitted
commit_all "before the tasks"

# One task adds AC-4 and sees its test red.
add_ac 4
reset_records
add_test 4 tests/four.test.sh
red 4 tests/four.test.sh
touch impl-4

# The next task removes AC-4 and adds AC-3. Its page counts AC-4 as removed.
python3 - "$spec" <<'PY'
import re, sys
with open(sys.argv[1], encoding="utf-8") as f:
    s = f.read()
s = re.sub(r"\n### AC-4\n.*?(?=\n### |\n## |\Z)", "", s, flags=re.S)
with open(sys.argv[1], "w", encoding="utf-8") as f:
    f.write(s)
PY
rm tests/four.test.sh impl-4
add_ac 3
reset_records
run_page
assert_eq "the task that removes it: removed" "Removed 1" "$(shown count-removed)"
assert_contains "the task that removes it: the ID" "$(shown removed)" "AC-4"

# The task after that one removes nothing.
add_ac 5
reset_records
run_page
assert_eq "AC-69-1: exit code" "0" "$page_code"
assert_eq "AC-69-1: removed, one task later" "Removed 0" "$(shown count-removed)"
assert_eq "AC-69-1: no list of removed IDs" "0" "$(count_of removed)"
assert_not_contains "AC-69-1: the removed AC is not on the page" "$(shown)" "AC-4"

finish
