#!/usr/bin/env bash
# AC-118-2 of specs/failures-before/spec.md: a command that passes in the
# working tree is not recorded, and record.sh before makes no copy of a commit,
# so the command runs one time.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/testcmd.sh"
. "$root/tests/helpers/before.sh"

before_cart passes
: > fixed-old
record_old
assert_eq "AC-118-2: exit code" 1 "$code"
assert_contains "AC-118-2: the message" "$out" "passes in the working tree"
assert_eq "AC-118-2: the before records" 0 "$(before_records)"
assert_eq "AC-118-2: the runs of the command" 1 "$(old_runs)"

finish
