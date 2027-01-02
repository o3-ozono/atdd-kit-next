#!/usr/bin/env bash
# AC-118-3 of specs/failures-before/spec.md: a command that fails in the
# working tree and passes in the copy of the last commit is not recorded: the
# change of the task causes the failure. record.sh before makes no copy of the
# remote default commit then, so the command runs two times.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/testcmd.sh"
. "$root/tests/helpers/before.sh"

new_cart caused
old_test
: > fixed-old
commit_all "the default branch of origin"
origin_at "$(git rev-parse HEAD)"
printf 'a later commit\n' > notes.txt
commit_all "before the task"
rm fixed-old
add_ac 1
reset_records
forget_runs
record_old
assert_eq "AC-118-3: exit code" 1 "$code"
assert_contains "AC-118-3: the message" "$out" "passes against the last commit"
assert_eq "AC-118-3: the before records" 0 "$(before_records)"
assert_eq "AC-118-3: the runs of the command" 2 "$(old_runs)"

finish
