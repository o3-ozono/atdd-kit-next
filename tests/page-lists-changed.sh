#!/usr/bin/env bash
# AC-28 of spec-page: a change to the lists of ACs does not change the BC.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/page.sh"

new_page same
commit_all "first task"
reset_records
list_acs "ACs in range: AC-1" "- ACs out of range: AC-2"
run_page
assert_eq "AC-28: exit code" "0" "$page_code"
assert_eq "AC-28: the BC is counted as unchanged" "Unchanged 3" "$(shown count-unchanged)"
assert_eq "AC-28: nothing is counted as changed" "Changed 0" "$(shown count-changed)"
assert_eq "AC-28: the page has no full text of the BC" "0" "$(count_of full-bc-1)"
run_check "$spec" --all 'true'
assert_eq "AC-28: check.sh" "earlier" "$(state_of BC-1)"

# A changed term is a change of the BC.
sed 's/1 or more/2 or more/' "$spec" > spec.new && mv spec.new "$spec"
run_page
assert_eq "AC-28: a changed term is counted" "Changed 1" "$(shown count-changed)"
assert_eq "AC-28: a changed term on the page" "1" "$(count_of full-bc-1)"
run_check "$spec" --all 'true'
assert_eq "AC-28: check.sh with a changed term" "no-record" "$(state_of BC-1)"

finish
