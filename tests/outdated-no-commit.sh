#!/usr/bin/env bash
# AC-119-5 of specs/outdated-tests/spec.md: without a last commit, record.sh
# outdated writes no record.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/outdated.sh"

# refused <name>: the last call wrote no record.
refused() {
  assert_eq "AC-119-5: $1: exit code" 2 "$outdated_code"
  assert_contains "AC-119-5: $1: the message" "$outdated_out" "Git repository"
  rows
  assert_eq "AC-119-5: $1: the rows of outdated records" "" "$(outdated_rows)"
}

# The project root is in no Git repository.
new_cart no-repository
add_ac 1
add_test 1 tests/one.test.sh
outdated rewrite tests/one.test.sh 'a note'
refused "no repository"

# The repository has no commit.
new_cart no-commit
add_ac 1
add_test 1 tests/one.test.sh
git init -q .
git add -A
outdated rewrite tests/one.test.sh 'a note'
refused "a repository without a commit"

finish
