#!/usr/bin/env bash
# AC-119-1 of specs/outdated-tests/spec.md: record.sh outdated writes an outdated
# record for a file of the last commit, prints its number, and exits with 0,
# also while the user has not approved an AC of the spec file.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/approval.sh"
. "$root/tests/helpers/outdated.sh"

# starts <name> <n>: a line of the output starts with the number of the record.
starts() {
  if printf '%s\n' "$outdated_out" | grep -Eq "^Recorded outdated-$2([^0-9]|\$)"; then
    pass
  else
    fail "$1: no line starts with 'Recorded outdated-$2'"
    printf '%s\n' "$outdated_out" | sed 's/^/    | /' >&2
  fi
}

new_shop record
outdated rewrite tests/one.test.sh 'expects 1, and the task shows 1 with tax'
assert_eq "AC-119-1: rewrite: exit code" 0 "$outdated_code"
starts "AC-119-1: rewrite" 1
rows
assert_eq "AC-119-1: rewrite: the rows" "outdated-1" "$(outdated_rows)"
assert_contains "AC-119-1: rewrite: the file" "$(row_of outdated-1)" "tests/one.test.sh"
assert_eq "AC-119-1: rewrite: the state shows the action" "not-rewritten" "$(state_of outdated-1)"
assert_contains "AC-119-1: rewrite: the note" "$(note_of outdated-1)" "expects 1, and the task shows 1 with tax"

outdated remove tests/two.test.sh 'checks step 2, which the task drops'
assert_eq "AC-119-1: remove: exit code" 0 "$outdated_code"
starts "AC-119-1: remove" 2
rows
assert_eq "AC-119-1: remove: the rows" "outdated-1 outdated-2" "$(outdated_rows)"
assert_contains "AC-119-1: remove: the file" "$(row_of outdated-2)" "tests/two.test.sh"
assert_eq "AC-119-1: remove: the state shows the action" "not-removed" "$(state_of outdated-2)"
assert_contains "AC-119-1: remove: the note" "$(note_of outdated-2)" "checks step 2, which the task drops"

# A file of the last commit that the task has changed, or that the working tree
# no longer holds, is still a file of the last commit.
rewrite_one
rm tests/total.test.sh
outdated rewrite tests/one.test.sh 'a changed file'
assert_eq "AC-119-1: a file that the task changed: exit code" 0 "$outdated_code"
outdated remove tests/total.test.sh 'a file that is gone'
assert_eq "AC-119-1: a file that the working tree no longer holds: exit code" 0 "$outdated_code"
starts "AC-119-1: a file that the working tree no longer holds" 3

# A note keeps its characters as they are.
new_shop characters
outdated rewrite tests/one.test.sh 'expects "1" \n at $HOME & <b>, 100% of `it`'
assert_eq "AC-119-1: a note with special characters: exit code" 0 "$outdated_code"
rows
assert_contains "AC-119-1: a note with special characters: the note" "$(note_of outdated-1)" 'expects "1" \n at $HOME & <b>, 100% of `it`'

# The project waits for the approval, and the user has not approved the text
# that the task gave to AC-1.
new_shop waits
project_waits
reword 1
rows
assert_contains "AC-119-1: waiting: AC-1 is not approved" "$(unapproved_rows)" "AC-1"
outdated rewrite tests/one.test.sh 'expects 1, and the task shows 1 with tax'
assert_eq "AC-119-1: waiting: exit code" 0 "$outdated_code"
starts "AC-119-1: waiting" 1
rows
assert_eq "AC-119-1: waiting: the rows" "outdated-1" "$(outdated_rows)"
assert_contains "AC-119-1: waiting: the file" "$(row_of outdated-1)" "tests/one.test.sh"
assert_contains "AC-119-1: waiting: the note" "$(note_of outdated-1)" "expects 1, and the task shows 1 with tax"

finish
