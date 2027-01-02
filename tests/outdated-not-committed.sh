#!/usr/bin/env bash
# AC-119-3 of specs/outdated-tests/spec.md: record.sh outdated writes no record
# for a file that the last commit does not hold.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/outdated.sh"

# refused <name>: the last call wrote no record.
refused() {
  assert_eq "AC-119-3: $1: exit code" 2 "$outdated_code"
  assert_contains "AC-119-3: $1: the message" "$outdated_out" "is not a file of the last commit"
  rows
  assert_eq "AC-119-3: $1: the rows of outdated records" "" "$(outdated_rows)"
}

new_shop not-committed
add_test 3 tests/three.test.sh
outdated rewrite tests/three.test.sh 'a test that the task added'
refused "a file that the task added"

git add tests/three.test.sh
outdated remove tests/three.test.sh 'a test that the task added and staged'
refused "a file that is staged and not committed"

outdated rewrite tests/none.test.sh 'a path without a file'
refused "a path without a file"

outdated remove tests 'a folder of the last commit'
refused "a folder of the last commit"

# A record that stands stays as it is when a later call is refused.
outdated rewrite tests/one.test.sh 'the note that stays'
outdated remove tests/three.test.sh 'a test that the task added'
assert_eq "AC-119-3: after a record: exit code" 2 "$outdated_code"
assert_eq "AC-119-3: after a record: the records" "outdated-1|not-rewritten|tests/one.test.sh:|note: the note that stays" "$(seen)"

finish
