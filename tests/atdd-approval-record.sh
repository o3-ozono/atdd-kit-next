#!/usr/bin/env bash
# AC-114-9 and AC-114-11 of specs/spec-approval/spec.md: record.sh approve writes
# down the terms of the spec file and prints the IDs that were unapproved.
# record.sh reset removes the approval.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/approval.sh"

# printed: the IDs in the output of the last approval, in one line.
printed() { printf '%s\n' "$approve_out" | grep -oE '(AC|BC)-[0-9]+(-[0-9]+)?' | sort -u | paste -sd ' ' -; }

# assert_red <name> <code>: record.sh red for AC-2 exits with the code.
assert_red() {
  try red "$spec" AC-2 tests/two.test.sh -- 'sh tests/two.test.sh'
  assert_eq "$1" "$2" "$try_code"
}

new_cart record
add_ac 1
add_ac 2
add_test 2 tests/two.test.sh
touch impl-1
commit_all "first task"
project_waits
reword 2
add_ac 3
add_id BC-1 3
reset_records

approve
assert_eq "AC-114-9: exit code" 0 "$approve_code"
assert_eq "AC-114-9: a changed AC, a new AC, and a new BC are printed, and the earlier AC is not" "AC-2 AC-3 BC-1" "$(printed)"
assert_red "AC-114-9: a test is recorded after the approval" 0

# Only what is new since the last approval is printed.
add_ac 4
assert_red "AC-114-9: a new AC opens the spec file" 1
approve
assert_eq "AC-114-9: the second approval prints the new AC" "AC-4" "$(printed)"
assert_red "AC-114-9: a test is recorded after the second approval" 0
drop_ac 4
approve
assert_eq "AC-114-9: an AC that was removed is printed" "AC-4" "$(printed)"
approve
assert_eq "AC-114-9: an approval of the same text, exit code" 0 "$approve_code"
assert_eq "AC-114-9: an approval of the same text prints no ID" "" "$(printed)"

# With a page that is current, the approval is recorded too.
project_waits 'spec_page: local'
reword 3
build_page
approve
assert_eq "AC-114-9: a current page, exit code" 0 "$approve_code"
assert_eq "AC-114-9: a current page, the printed ID" "AC-3" "$(printed)"

# record.sh reset removes the approval.
project_waits
assert_red "AC-114-11: before the reset, a test is recorded" 0
reset_records
assert_red "AC-114-11: after the reset, no test is recorded" 1
assert_contains "AC-114-11: after the reset, the message" "$try_out" "not approved"

# A spec file without an AC and a BC holds nothing to approve.
new_cart empty
project_waits
approve
assert_eq "a spec file without an AC and a BC: exit code" 2 "$approve_code"

finish
