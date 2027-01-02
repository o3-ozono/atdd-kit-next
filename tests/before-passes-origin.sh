#!/usr/bin/env bash
# AC-118-4 of specs/failures-before/spec.md: a command that fails in the
# working tree and in the copy of the last commit, and passes in the copy of
# the remote default commit, is not recorded.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/testcmd.sh"
. "$root/tests/helpers/before.sh"

new_cart fixed-there
old_test
: > fixed-old
commit_all "the default branch of origin"
origin_at "$(git rev-parse HEAD)"
rm fixed-old
commit_all "a commit that the default branch of origin does not hold"
add_ac 1
reset_records
forget_runs
record_old
assert_eq "AC-118-4: exit code" 1 "$code"
assert_contains "AC-118-4: the message" "$out" "passes against the default branch of origin"
assert_eq "AC-118-4: the before records" 0 "$(before_records)"
assert_eq "AC-118-4: the runs of the command" 3 "$(old_runs)"

finish
