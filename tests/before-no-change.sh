#!/usr/bin/env bash
# AC-118-6 of specs/failures-before/spec.md: when the working tree holds no
# change since the last commit, record.sh before records nothing and does not
# run the command. The records of the skill, which Git ignores, are no change.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/testcmd.sh"
. "$root/tests/helpers/before.sh"

new_cart clean
old_test
add_ac 1
commit_all "the task is in the last commit"
reset_records
forget_runs
record_old
assert_eq "AC-118-6: exit code" 2 "$code"
assert_contains "AC-118-6: the message" "$out" "no change since the last commit"
assert_eq "AC-118-6: the before records" 0 "$(before_records)"
assert_eq "AC-118-6: the runs of the command" 0 "$(old_runs)"

finish
