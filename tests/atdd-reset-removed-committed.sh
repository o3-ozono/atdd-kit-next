#!/usr/bin/env bash
# AC-69-1 of specs/completion-check/spec.md: an AC that an earlier task removed, and whose removal is in the last commit, is not counted as removed on the page of the next task.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/page.sh"

# remove_item <heading>: remove one AC or BC from the spec file.
remove_item() {
  python3 - "$spec" "$1" <<'PY'
import re, sys
path, heading = sys.argv[1:]
with open(path, encoding="utf-8") as f:
    s = f.read()
s = re.sub(r"\n" + re.escape(heading) + r".*?(?=\n### |\n## |\Z)", "", s, flags=re.S)
with open(path, "w", encoding="utf-8") as f:
    f.write(s)
PY
}

# The first commit holds AC-1, AC-2, AC-4, and BC-1.
new_page removed-committed
add_ac 4
commit_all "before the tasks"

# One task removes AC-4 and BC-1 and is committed.
remove_item "### AC-4"
remove_item "### BC-1 "
reset_records
commit_all "a task that removes AC-4 and BC-1"

# The next task adds AC-3 and removes nothing.
add_ac 3
reset_records
run_page
assert_eq "AC-69-1: exit code" "0" "$page_code"
assert_eq "AC-69-1: added" "Added 1" "$(shown count-added)"
assert_eq "AC-69-1: removed" "Removed 0" "$(shown count-removed)"
assert_eq "AC-69-1: unchanged" "Unchanged 2" "$(shown count-unchanged)"
assert_eq "AC-69-1: no list of removed IDs" "0" "$(count_of removed)"
assert_not_contains "AC-69-1: the removed AC is not on the page" "$(shown)" "AC-4"
assert_not_contains "AC-69-1: the removed BC is not on the page" "$(shown)" "BC-1"

# A task after that one is in the same state.
commit_all "a task that adds AC-3"
add_ac 5
reset_records
run_page
assert_eq "AC-69-1: removed, one task later" "Removed 0" "$(shown count-removed)"
assert_not_contains "AC-69-1: the removed AC is not on the page, one task later" "$(shown)" "AC-4"

finish
