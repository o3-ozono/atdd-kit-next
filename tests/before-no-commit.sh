#!/usr/bin/env bash
# AC-118-5 of specs/failures-before/spec.md: without a last commit,
# record.sh before records nothing and does not run the command.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/testcmd.sh"
. "$root/tests/helpers/before.sh"

# refused <name>: the last call recorded nothing and ran no command.
refused() {
  assert_eq "AC-118-5: $1: exit code" 2 "$code"
  assert_contains "AC-118-5: $1: the message" "$out" "Git repository"
  assert_eq "AC-118-5: $1: the before records" 0 "$(before_records)"
  assert_eq "AC-118-5: $1: the runs of the command" 0 "$(old_runs)"
}

# The project root is in no Git repository.
new_cart no-repository
old_test
add_ac 1
forget_runs
record_old
refused "no repository"

# The repository has no commit.
new_cart no-commit
old_test
git init -q .
add_ac 1
forget_runs
record_old
refused "a repository without a commit"

finish
