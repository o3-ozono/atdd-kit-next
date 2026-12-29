#!/usr/bin/env bash
# AC-69-2 of specs/completion-check/spec.md: an AC whose text goes back to a text from before the last commit needs red again.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"

# reword <from> <to>: change the text of AC-1 in the spec file.
reword() { sed "s/SHALL show $1\\./SHALL show $2./" "$spec" > spec.new && mv spec.new "$spec"; }

# The first commit holds AC-1 with the text "... SHALL show 1."
new_cart old-text
add_ac 1
add_test 1 tests/one.test.sh
touch impl-1
commit_all "the first text"

# One task changes the text, sees its test red, and is committed.
reword 1 "1 with tax"
reset_records
printf '# AC-1 shows 1 with tax\n[ -f impl-tax ] || exit 1\n' > tests/tax.test.sh
bash "$record" red "$spec" AC-1 tests/tax.test.sh -- 'sh tests/tax.test.sh' >/dev/null 2>&1
touch impl-tax
commit_all "the second text"
run_check "$spec" --all 'sh all.sh'
assert_eq "AC-69-2: state after the change, in its own task" "verified" "$(state_of AC-1)"

# The next task changes the text back to the first one.
reword "1 with tax" 1
reset_records
run_check "$spec" --all 'sh all.sh'
assert_eq "AC-69-2: state" "FAIL" "$(state_of AC-1)"
assert_contains "AC-69-2: the row says why" "$(printf '%s\n' "$out" | grep '^AC-1 ')" "text changed"
assert_eq "AC-69-2: exit code" 1 "$code"

# The text of the last commit is still the text of an earlier task.
reword 1 "1 with tax"
reset_records
run_check "$spec" --all 'sh all.sh'
assert_eq "AC-69-2: state with the text of the last commit" "earlier" "$(state_of AC-1)"

finish
