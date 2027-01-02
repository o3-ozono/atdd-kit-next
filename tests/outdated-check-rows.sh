#!/usr/bin/env bash
# AC-119-11 of specs/outdated-tests/spec.md: check.sh prints one row for each
# outdated record, with its file, its note in the next line, and a state that
# says whether the task has rewritten or removed the file.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/approval.sh"
. "$root/tests/helpers/outdated.sh"

# four_tests <name>: a project whose last commit holds four tests, and a task
# that records two of them to rewrite and two to remove.
four_tests() {
  new_shop "$1"
  add_test 3 tests/three.test.sh
  add_test 4 tests/four.test.sh
  commit_all "more tests"
  outdated rewrite tests/one.test.sh 'the note of one'
  outdated rewrite tests/two.test.sh 'the note of two'
  outdated remove tests/three.test.sh 'the note of three'
  outdated remove tests/four.test.sh 'the note of four'
}

# assert_rows <name>: the task rewrote the first file and removed the third.
assert_rows() {
  rows
  assert_eq "AC-119-11: $1: the rows" "outdated-1 outdated-2 outdated-3 outdated-4" "$(outdated_rows)"
  assert_eq "AC-119-11: $1: a file that differs from the last commit" "rewritten" "$(state_of outdated-1)"
  assert_eq "AC-119-11: $1: a file that is as in the last commit" "not-rewritten" "$(state_of outdated-2)"
  assert_eq "AC-119-11: $1: a file that is gone" "removed" "$(state_of outdated-3)"
  assert_eq "AC-119-11: $1: a file that is still there" "not-removed" "$(state_of outdated-4)"
  n=0
  for name in one two three four; do
    n=$((n + 1))
    assert_contains "AC-119-11: $1: the file of row $n" "$(row_of "outdated-$n")" "tests/$name.test.sh"
    assert_contains "AC-119-11: $1: the note after row $n" "$(note_of "outdated-$n")" "the note of $name"
  done
}

# The project does not wait, so every record counts as approved.
four_tests rows
rewrite_one
rm tests/three.test.sh
assert_rows "no wait"

# A file to rewrite that the working tree no longer holds is not as in the last
# commit. A file to remove that changed is still there.
rm tests/two.test.sh
printf 'true\n' >> tests/four.test.sh
rows
assert_eq "AC-119-11: a file to rewrite that is gone" "rewritten" "$(state_of outdated-2)"
assert_eq "AC-119-11: a file to remove that changed" "not-removed" "$(state_of outdated-4)"

# A change that is staged counts as well.
four_tests staged
rewrite_one
git add tests/one.test.sh
git rm -q tests/three.test.sh
assert_rows "staged changes"

# The project waits, and the user approved the records.
four_tests approved
project_waits
approve
rewrite_one
rm tests/three.test.sh
assert_rows "approved records"

finish
